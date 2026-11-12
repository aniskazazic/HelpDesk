using RabbitMQ.Client;

namespace HelpDesk.Messaging;

public static class MailQueue
{
    /// <summary>Glavni red iz kojeg mail servis cita.</summary>
    public const string Name = "helpdesk.mail";

    /// <summary>Red u koji zavrse poruke koje se nisu mogle obraditi (losa poruka, SMTP greska...).</summary>
    public const string DeadLetterName = "helpdesk.mail.dead";

    /// <summary>
    /// Deklarise oba reda (durable). Poziva se i u mail servisu i u API-ju, sa ISTIM argumentima,
    /// jer RabbitMQ odbija ponovnu deklaraciju reda sa drugacijim argumentima.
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
    }
}
