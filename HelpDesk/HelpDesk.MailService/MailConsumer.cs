using System.Text.Json;
using HelpDesk.Messaging;
using Microsoft.Extensions.Options;
using RabbitMQ.Client;
using RabbitMQ.Client.Events;

namespace HelpDesk.MailService;

/// <summary>
/// Slusa red "helpdesk.mail", za svaku poruku pravi mail i salje ga preko SMTP-a.
/// Poruka se potvrdjuje (ack) tek NAKON uspjesnog slanja. Ako obrada ne uspije
/// (losa poruka, nepoznat sablon, SMTP greska), poruka ide u dead-letter red "helpdesk.mail.dead".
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

        try
        {
            request = JsonSerializer.Deserialize<MailRequest>(ea.Body.Span, JsonOptions);

            if (request is null || string.IsNullOrWhiteSpace(request.To))
            {
                throw new InvalidDataException("Poruka nema primaoca (To).");
            }

            var mail = _renderer.Render(request);

            await _sender.SendAsync(request.To, request.ToName, mail, ct);

            await channel.BasicAckAsync(ea.DeliveryTag, multiple: false, cancellationToken: ct);

            _logger.LogInformation("Mail '{Template}' poslan na {To}.", request.Template, request.To);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex,
                "Slanje maila nije uspjelo (sablon: {Template}). Poruka ide u '{DeadLetter}'.",
                request?.Template, MailQueue.DeadLetterName);

            // requeue: false -> poruka ide u dead-letter red umjesto u beskonacnu petlju
            await channel.BasicNackAsync(ea.DeliveryTag, multiple: false, requeue: false, cancellationToken: ct);
        }
    }
}
