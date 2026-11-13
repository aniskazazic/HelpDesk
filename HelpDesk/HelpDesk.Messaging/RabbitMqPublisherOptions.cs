namespace HelpDesk.Messaging;

/// <summary>Veza ka RabbitMQ-u za API (sekcija "RabbitMq" u konfiguraciji / RabbitMq__* u .env).</summary>
public class RabbitMqPublisherOptions
{
    public string Host { get; set; } = "localhost";
    public int Port { get; set; } = 5672;

    // namjerno bez defaulta - dolaze iz .env / konfiguracije
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
}
