using System.Text.Json;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using RabbitMQ.Client;

namespace HelpDesk.Messaging;

/// <summary>
/// Singleton: drzi jednu vezu i jedan kanal prema RabbitMQ-u. Kanal nije thread-safe,
/// pa se objave serijalizuju preko SemaphoreSlim.
/// </summary>
public sealed class RabbitMqMailPublisher : IMailPublisher, IAsyncDisposable
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    // Ako RabbitMQ ne radi, ne cekamo na svaki zahtjev iznova: nakon greske pauza prije sljedeceg pokusaja.
    private static readonly TimeSpan RetryPause = TimeSpan.FromSeconds(30);
    private static readonly TimeSpan PublishTimeout = TimeSpan.FromSeconds(5);

    private readonly RabbitMqPublisherOptions _options;
    private readonly ILogger<RabbitMqMailPublisher> _logger;
    private readonly SemaphoreSlim _lock = new(1, 1);

    private IConnection? _connection;
    private IChannel? _channel;
    private DateTimeOffset _retryAfter = DateTimeOffset.MinValue;

    public RabbitMqMailPublisher(
        IOptions<RabbitMqPublisherOptions> options,
        ILogger<RabbitMqMailPublisher> logger)
    {
        _options = options.Value;
        _logger = logger;
    }

    public async Task<bool> TryPublishAsync(MailRequest request, CancellationToken cancellationToken = default)
    {
        if (DateTimeOffset.UtcNow < _retryAfter)
        {
            _logger.LogWarning(
                "RabbitMQ trenutno nije dostupan, mail '{Template}' nije poslan u red.", request.Template);
            return false;
        }

        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
        timeout.CancelAfter(PublishTimeout);

        try
        {
            var body = JsonSerializer.SerializeToUtf8Bytes(request, JsonOptions);

            await _lock.WaitAsync(timeout.Token);
            try
            {
                var channel = await GetChannelAsync(timeout.Token);

                var properties = new BasicProperties
                {
                    Persistent = true,              // poruka prezivljava restart RabbitMQ-a
                    ContentType = "application/json"
                };

                await channel.BasicPublishAsync(
                    exchange: string.Empty,
                    routingKey: MailQueue.Name,
                    mandatory: false,
                    basicProperties: properties,
                    body: body,
                    cancellationToken: timeout.Token);

                return true;
            }
            finally
            {
                _lock.Release();
            }
        }
        catch (Exception ex)
        {
            _retryAfter = DateTimeOffset.UtcNow + RetryPause;

            _logger.LogError(ex,
                "Slanje maila '{Template}' u RabbitMQ nije uspjelo. Sljedeci pokusaj za {Seconds}s.",
                request.Template, (int)RetryPause.TotalSeconds);

            await ResetConnectionAsync();
            return false;
        }
    }

    private async Task<IChannel> GetChannelAsync(CancellationToken cancellationToken)
    {
        if (_channel is { IsOpen: true } && _connection is { IsOpen: true })
        {
            return _channel;
        }

        await ResetConnectionAsync();

        var factory = new ConnectionFactory
        {
            HostName = _options.Host,
            Port = _options.Port,
            UserName = _options.Username,
            Password = _options.Password,
            RequestedConnectionTimeout = TimeSpan.FromSeconds(3)
        };

        _connection = await factory.CreateConnectionAsync(cancellationToken);
        _channel = await _connection.CreateChannelAsync(cancellationToken: cancellationToken);

        // red se deklarise i ovdje, pa API radi i kad mail servis jos nije pokrenut
        await MailQueue.DeclareAsync(_channel, cancellationToken);

        return _channel;
    }

    private async Task ResetConnectionAsync()
    {
        try
        {
            if (_channel is not null) await _channel.DisposeAsync();
            if (_connection is not null) await _connection.DisposeAsync();
        }
        catch
        {
            // veza je ionako pokvarena, nema sta dalje
        }
        finally
        {
            _channel = null;
            _connection = null;
        }
    }

    public async ValueTask DisposeAsync()
    {
        await ResetConnectionAsync();
        _lock.Dispose();
    }
}
