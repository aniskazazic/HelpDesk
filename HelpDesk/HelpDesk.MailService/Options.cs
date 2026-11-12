namespace HelpDesk.MailService;

public class RabbitMqOptions
{
    public string Host { get; set; } = "localhost";
    public int Port { get; set; } = 5672;

    // namjerno bez defaulta - dolaze iz .env / konfiguracije
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
}

public enum SmtpSecurity
{
    /// <summary>Bez enkripcije (Mailpit).</summary>
    None,
    /// <summary>STARTTLS (obicno port 587).</summary>
    StartTls,
    /// <summary>Implicitni SSL/TLS (obicno port 465).</summary>
    Ssl
}

public class SmtpOptions
{
    public string Host { get; set; } = "localhost";
    public int Port { get; set; } = 1025;
    public SmtpSecurity Security { get; set; } = SmtpSecurity.None;

    /// <summary>Prazno = bez autentifikacije (Mailpit).</summary>
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;

    public string FromAddress { get; set; } = "no-reply@helpdesk.local";
    public string FromName { get; set; } = "HelpDesk";
}
