namespace HelpDesk.Messaging;

/// <summary>
/// Poruka koja ide kroz RabbitMQ od API-ja ka mail servisu.
/// Sadrzi sve sto je potrebno za slanje maila, tako da mail servis NE treba pristup bazi.
/// </summary>
public class MailRequest
{
    public MailTemplate Template { get; set; }

    /// <summary>Email adresa primaoca.</summary>
    public string To { get; set; } = string.Empty;

    /// <summary>Ime primaoca (opcionalno, samo za prikaz u mail klijentu).</summary>
    public string? ToName { get; set; }

    /// <summary>Podaci za sablon (vidi komentar na MailTemplate).</summary>
    public Dictionary<string, string> Data { get; set; } = new();
}
