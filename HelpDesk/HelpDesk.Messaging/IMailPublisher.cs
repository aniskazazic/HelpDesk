namespace HelpDesk.Messaging;

public interface IMailPublisher
{
    /// <summary>
    /// Ubacuje zahtjev za mail u RabbitMQ red. NIKAD ne baca izuzetak: ako RabbitMQ nije dostupan,
    /// greska se samo zapise u log i vraca se false. Tako slanje maila nikad ne ruši glavnu akciju
    /// (registraciju, dodjelu tiketa...).
    /// </summary>
    Task<bool> TryPublishAsync(MailRequest request, CancellationToken cancellationToken = default);
}
