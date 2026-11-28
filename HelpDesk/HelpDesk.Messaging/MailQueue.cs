using RabbitMQ.Client;

namespace HelpDesk.Messaging;

/// <summary>Jedan stepen ponovnog pokusaja: red u kojem poruka ceka zadato vrijeme prije povratka u glavni red.</summary>
public sealed record RetryStage(string QueueName, TimeSpan Delay);

public static class MailQueue
{
    /// <summary>Glavni red iz kojeg mail servis cita.</summary>
    public const string Name = "helpdesk.mail";

    /// <summary>Red u koji zavrse poruke koje se nisu mogle obraditi (losa poruka, SMTP greska nakon svih pokusaja...).</summary>
    public const string DeadLetterName = "helpdesk.mail.dead";

    /// <summary>Header poruke u kojem mail servis cuva koliko je puta slanje vec ponovljeno.</summary>
    public const string RetryCountHeader = "x-retry-count";

    /// <summary>
    /// Redovi za ponovni pokusaj, redom: prvi ponovni pokusaj nakon 30 s, drugi nakon 2 min, treci nakon 10 min.
    /// Poruka koja pada i nakon zadnjeg stepena ide u dead-letter red.
    /// </summary>
    public static readonly IReadOnlyList<RetryStage> RetryStages =
    [
        new("helpdesk.mail.retry.30s", TimeSpan.FromSeconds(30)),
        new("helpdesk.mail.retry.2m", TimeSpan.FromMinutes(2)),
        new("helpdesk.mail.retry.10m", TimeSpan.FromMinutes(10))
    ];

    /// <summary>
    /// Deklarise sve redove (durable). Poziva se i u mail servisu i u API-ju, sa ISTIM argumentima,
    /// jer RabbitMQ odbija ponovnu deklaraciju reda sa drugacijim argumentima.
    /// Argumenti glavnog reda (helpdesk.mail) se NE smiju mijenjati.
    /// </summary>
    public static async Task DeclareAsync(IChannel channel, CancellationToken cancellationToken = default)
    {
        await channel.QueueDeclareAsync(
            queue: DeadLetterName,
            durable: true,
            exclusive: false,
            autoDelete: false,
            arguments: null,
            cancellationToken: cancellationToken);

        var arguments = new Dictionary<string, object?>
        {
            // odbijena poruka (nack bez requeue) ide direktno u dead-letter red
            ["x-dead-letter-exchange"] = string.Empty,
            ["x-dead-letter-routing-key"] = DeadLetterName
        };

        await channel.QueueDeclareAsync(
            queue: Name,
            durable: true,
            exclusive: false,
            autoDelete: false,
            arguments: arguments,
            cancellationToken: cancellationToken);

        // Redovi za ponovni pokusaj: niko ih ne cita. Poruka tu ceka x-message-ttl, a kad TTL istekne,
        // RabbitMQ je sam prebaci (dead-letter) nazad u glavni red.
        foreach (var stage in RetryStages)
        {
            var retryArguments = new Dictionary<string, object?>
            {
                ["x-message-ttl"] = (int)stage.Delay.TotalMilliseconds,
                ["x-dead-letter-exchange"] = string.Empty,
                ["x-dead-letter-routing-key"] = Name
            };

            await channel.QueueDeclareAsync(
                queue: stage.QueueName,
                durable: true,
                exclusive: false,
                autoDelete: false,
                arguments: retryArguments,
                cancellationToken: cancellationToken);
        }
    }
}
