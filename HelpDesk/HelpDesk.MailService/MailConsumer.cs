using System.Text.Json;
using HelpDesk.Messaging;
using Microsoft.Extensions.Options;
using RabbitMQ.Client;
using RabbitMQ.Client.Events;

namespace HelpDesk.MailService;

/// <summary>
/// Slusa red "helpdesk.mail", za svaku poruku pravi mail i salje ga preko SMTP-a.
/// Poruka se potvrdjuje (ack) tek NAKON uspjesnog slanja.
/// - Losa poruka (neispravan JSON, nema primaoca, nepoznat sablon) ide odmah u dead-letter red "helpdesk.mail.dead".
/// - SMTP greska: poruka ide u retry red (30 s, 2 min, 10 min, vidi MailQueue.RetryStages) i vraca se u glavni red;
///   broj pokusaja je u headeru "x-retry-count". Kad se potrose svi pokusaji, ide u dead-letter red.
/// </summary>
public class MailConsumer : BackgroundService
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    private readonly RabbitMqOptions _options;
    private readonly IMailTemplateRenderer _renderer;
    private readonly IMailSender _sender;
    private readonly ILogger<MailConsumer> _logger;

    public MailConsumer(
        IOptions<RabbitMqOptions> options,
        IMailTemplateRenderer renderer,
        IMailSender sender,
        ILogger<MailConsumer> logger)
    {
        _options = options.Value;
        _renderer = renderer;
        _sender = sender;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // Ako RabbitMQ nije dostupan ili pukne veza, pokusavamo ponovo svakih 5 sekundi.
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await ConsumeAsync(stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Greska u vezi sa RabbitMQ-om. Ponovni pokusaj za 5 sekundi.");
            }

            try
            {
                await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }
        }
    }

    private async Task ConsumeAsync(CancellationToken stoppingToken)
    {
        var factory = new ConnectionFactory
        {
            HostName = _options.Host,
            Port = _options.Port,
            UserName = _options.Username,
            Password = _options.Password,
            // sami vodimo racuna o ponovnom spajanju (petlja u ExecuteAsync)
            AutomaticRecoveryEnabled = false
        };

        await using var connection = await factory.CreateConnectionAsync(stoppingToken);
        await using var channel = await connection.CreateChannelAsync(cancellationToken: stoppingToken);

        await MailQueue.DeclareAsync(channel, stoppingToken);

        // jedna poruka po jedna, nema gomilanja neobradjenih poruka u memoriji
        await channel.BasicQosAsync(prefetchSize: 0, prefetchCount: 1, global: false, cancellationToken: stoppingToken);

        var connectionLost = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        connection.ConnectionShutdownAsync += (_, _) =>
        {
            connectionLost.TrySetResult();
            return Task.CompletedTask;
        };

        var consumer = new AsyncEventingBasicConsumer(channel);
        consumer.ReceivedAsync += (_, ea) => HandleMessageAsync(channel, ea, stoppingToken);

        await channel.BasicConsumeAsync(
            queue: MailQueue.Name,
            autoAck: false,
            consumer: consumer,
            cancellationToken: stoppingToken);

        _logger.LogInformation("Mail servis slusa red '{Queue}' ({Host}:{Port}).", MailQueue.Name, _options.Host, _options.Port);

        using var stopRegistration = stoppingToken.Register(() => connectionLost.TrySetResult());
        await connectionLost.Task;

        if (!stoppingToken.IsCancellationRequested)
        {
            _logger.LogWarning("Veza sa RabbitMQ-om je izgubljena.");
        }
    }

    private async Task HandleMessageAsync(IChannel channel, BasicDeliverEventArgs ea, CancellationToken ct)
    {
        MailRequest? request = null;
        RenderedMail mail;

        // 1) Priprema poruke: neispravan JSON, nema primaoca, nepoznat sablon...
        //    Ovo je trajna greska, ponavljanje ne bi pomoglo -> odmah u dead-letter.
        try
        {
            request = JsonSerializer.Deserialize<MailRequest>(ea.Body.Span, JsonOptions);

            if (request is null || string.IsNullOrWhiteSpace(request.To))
            {
                throw new InvalidDataException("Poruka nema primaoca (To).");
            }

            mail = _renderer.Render(request);
        }
        catch (Exception ex) when (ex is JsonException or InvalidDataException or NotSupportedException or FormatException)
        {
            _logger.LogError(ex,
                "Losa poruka (sablon: {Template}), nema ponavljanja. Poruka ide u '{DeadLetter}'.",
                request?.Template, MailQueue.DeadLetterName);

            await channel.BasicNackAsync(ea.DeliveryTag, multiple: false, requeue: false, cancellationToken: ct);
            return;
        }

        // 2) Slanje preko SMTP-a: greska moze biti privremena -> retry sa rastucom pauzom.
        try
        {
            await _sender.SendAsync(request.To, request.ToName, mail, ct);
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested)
        {
            // servis se gasi usred slanja: poruka ostaje nepotvrdjena, RabbitMQ je vraca u red
            return;
        }
        catch (Exception ex)
        {
            await RetryOrDeadLetterAsync(channel, ea, request, ex, ct);
            return;
        }

        await channel.BasicAckAsync(ea.DeliveryTag, multiple: false, cancellationToken: ct);

        _logger.LogInformation("Mail '{Template}' poslan na {To}.", request.Template, request.To);
    }

    /// <summary>
    /// Salje kopiju poruke u sljedeci red za ponovni pokusaj (broj pokusaja je u headeru) i tek onda potvrdjuje original.
    /// Ako su svi pokusaji potroseni (ili retry red ne radi), poruka ide u dead-letter red.
    /// </summary>
    private async Task RetryOrDeadLetterAsync(
        IChannel channel, BasicDeliverEventArgs ea, MailRequest request, Exception error, CancellationToken ct)
    {
        var attempt = GetRetryCount(ea.BasicProperties);   // koliko je ponovnih pokusaja vec bilo

        if (attempt < MailQueue.RetryStages.Count)
        {
            var stage = MailQueue.RetryStages[attempt];

            try
            {
                var properties = new BasicProperties
                {
                    Persistent = true,
                    ContentType = ea.BasicProperties.ContentType ?? "application/json",
                    Headers = new Dictionary<string, object?> { [MailQueue.RetryCountHeader] = attempt + 1 }
                };

                // default exchange: routing key = ime reda
                await channel.BasicPublishAsync(
                    exchange: string.Empty,
                    routingKey: stage.QueueName,
                    mandatory: false,
                    basicProperties: properties,
                    body: ea.Body,
                    cancellationToken: ct);

                await channel.BasicAckAsync(ea.DeliveryTag, multiple: false, cancellationToken: ct);

                _logger.LogWarning(error,
                    "Slanje maila '{Template}' na {To} nije uspjelo. Ponovni pokusaj {Attempt}/{Max} za {Delay} (red '{Queue}').",
                    request.Template, request.To, attempt + 1, MailQueue.RetryStages.Count, stage.Delay, stage.QueueName);

                return;
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                // gasenje servisa: original ostaje nepotvrdjen, RabbitMQ ga vraca u red
                return;
            }
            catch (Exception publishError)
            {
                _logger.LogError(publishError,
                    "Slanje u retry red '{Queue}' nije uspjelo. Poruka ide u '{DeadLetter}'.",
                    stage.QueueName, MailQueue.DeadLetterName);
            }
        }
        else
        {
            _logger.LogError(error,
                "Slanje maila '{Template}' na {To} nije uspjelo ni nakon {Max} ponovnih pokusaja. Poruka ide u '{DeadLetter}'.",
                request.Template, request.To, MailQueue.RetryStages.Count, MailQueue.DeadLetterName);
        }

        // requeue: false -> poruka ide u dead-letter red umjesto u beskonacnu petlju
        await channel.BasicNackAsync(ea.DeliveryTag, multiple: false, requeue: false, cancellationToken: ct);
    }

    private static int GetRetryCount(IReadOnlyBasicProperties properties)
    {
        if (properties.Headers is null
            || !properties.Headers.TryGetValue(MailQueue.RetryCountHeader, out var value)
            || value is null)
        {
            return 0;
        }

        var count = value switch
        {
            int i => i,
            long l => (int)l,
            short s => s,
            byte b => b,
            _ => 0
        };

        return Math.Max(0, count);
    }
}
