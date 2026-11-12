namespace HelpDesk.MailService;

public interface IMailSender
{
    Task SendAsync(string to, string? toName, RenderedMail mail, CancellationToken cancellationToken);
}
