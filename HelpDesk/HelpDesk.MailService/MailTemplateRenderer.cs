using System.Net;
using System.Text;
using HelpDesk.Messaging;

namespace HelpDesk.MailService;

public record RenderedMail(string Subject, string HtmlBody, string TextBody);

public interface IMailTemplateRenderer
{
    RenderedMail Render(MailRequest request);
}

/// <summary>
/// Pravi subject + HTML + tekstualnu verziju maila. Sve vrijednosti iz Data se HTML-enkodiraju.
/// </summary>
public class MailTemplateRenderer : IMailTemplateRenderer
{
    private const string AccentColor = "#1F4E8C";

    public RenderedMail Render(MailRequest request)
    {
        // kljucevi bez obzira na velika/mala slova
        var data = new Dictionary<string, string>(request.Data, StringComparer.OrdinalIgnoreCase);

        return request.Template switch
        {
            MailTemplate.Welcome => RenderWelcome(data),
            MailTemplate.TicketAssigned => RenderTicketAssigned(data),
            MailTemplate.TicketStatusChanged => RenderTicketStatusChanged(data),
            MailTemplate.PasswordResetCode => RenderPasswordResetCode(data),
            MailTemplate.PasswordChanged => RenderPasswordChanged(data),
            _ => throw new NotSupportedException($"Nepoznat sablon: {request.Template}")
        };
    }

    // ------------------------------------------------------------ sabloni

    private static RenderedMail RenderWelcome(Dictionary<string, string> d)
    {
        var name = Get(d, "FirstName");

        var html = Layout(
            "Dobrodošli u HelpDesk",
            $"""
            <p>Zdravo {E(name)},</p>
            <p>Vaš HelpDesk račun je uspješno kreiran. Sada možete prijavljivati tikete i pratiti njihovo rješavanje.</p>
            <p>Ako imate bilo kakvo pitanje, samo kreirajte novi tiket.</p>
            """);

        var text = $"""
            Zdravo {name},

            Vaš HelpDesk račun je uspješno kreiran. Sada možete prijavljivati tikete i pratiti njihovo rješavanje.
            """;

        return new RenderedMail("Dobrodošli u HelpDesk", html, text);
    }

    private static RenderedMail RenderTicketAssigned(Dictionary<string, string> d)
    {
        var name = Get(d, "FirstName");
        var number = Get(d, "TicketNumber");
        var title = Get(d, "Title");
        var priority = Get(d, "Priority");
        var createdBy = Get(d, "CreatedByName");

        var html = Layout(
            "Dodijeljen vam je tiket",
            $"""
            <p>Zdravo {E(name)},</p>
            <p>Dodijeljen vam je novi tiket:</p>
            {DetailsTable(("Broj tiketa", number), ("Naslov", title), ("Prioritet", priority), ("Prijavio", createdBy))}
            """);

        var text = $"""
            Zdravo {name},

            Dodijeljen vam je novi tiket:
            Broj tiketa: {number}
            Naslov: {title}
            Prioritet: {priority}
            Prijavio: {createdBy}
            """;

        return new RenderedMail($"Dodijeljen vam je tiket {number}", html, text);
    }

    private static RenderedMail RenderTicketStatusChanged(Dictionary<string, string> d)
    {
        var name = Get(d, "FirstName");
        var number = Get(d, "TicketNumber");
        var title = Get(d, "Title");
        var oldStatus = Get(d, "OldStatus");
        var newStatus = Get(d, "NewStatus");

        var html = Layout(
            "Status tiketa je promijenjen",
            $"""
            <p>Zdravo {E(name)},</p>
            <p>Status Vašeg tiketa je promijenjen:</p>
            {DetailsTable(("Broj tiketa", number), ("Naslov", title), ("Raniji status", oldStatus), ("Novi status", newStatus))}
            """);

        var text = $"""
            Zdravo {name},

            Status Vašeg tiketa je promijenjen:
            Broj tiketa: {number}
            Naslov: {title}
            Raniji status: {oldStatus}
            Novi status: {newStatus}
            """;

        return new RenderedMail($"Tiket {number}: status je promijenjen", html, text);
    }

    private static RenderedMail RenderPasswordResetCode(Dictionary<string, string> d)
    {
        var name = Get(d, "FirstName");
        var code = Get(d, "Code");
        var minutes = Get(d, "ValidMinutes");

        var html = Layout(
            "Reset lozinke",
            $"""
            <p>Zdravo {E(name)},</p>
            <p>Primili smo zahtjev za reset Vaše lozinke. Unesite sljedeći kod u aplikaciji:</p>
            <p style="text-align:center;margin:28px 0;">
              <span style="display:inline-block;padding:14px 28px;font-size:32px;font-weight:700;letter-spacing:8px;
                           font-family:Consolas,'Courier New',monospace;color:{AccentColor};
                           background:#EEF3FA;border:1px solid #C9D8EE;border-radius:8px;">{E(code)}</span>
            </p>
            <p>Kod vrijedi <strong>{E(minutes)} minuta</strong>.</p>
            <p style="color:#666666;font-size:13px;">Ako niste Vi tražili reset lozinke, slobodno zanemarite ovaj mail. Vaša lozinka ostaje nepromijenjena.</p>
            """);

        var text = $"""
            Zdravo {name},

            Primili smo zahtjev za reset Vaše lozinke. Kod za reset: {code}
            Kod vrijedi {minutes} minuta.

            Ako niste Vi tražili reset lozinke, zanemarite ovaj mail.
            """;

        return new RenderedMail("Kod za reset lozinke", html, text);
    }

    private static RenderedMail RenderPasswordChanged(Dictionary<string, string> d)
    {
        var name = Get(d, "FirstName");
        var changedAt = Get(d, "ChangedAt");

        var html = Layout(
            "Vaša lozinka je promijenjena",
            $"""
            <p>Zdravo {E(name)},</p>
            <p>Obavještavamo Vas da je lozinka za Vaš HelpDesk račun upravo promijenjena.</p>
            {DetailsTable(("Vrijeme promjene", changedAt))}
            <p><strong>Ako promjenu niste izvršili Vi, odmah se javite administratoru.</strong></p>
            <p style="color:#666666;font-size:13px;">Ako ste lozinku promijenili Vi, ovaj mail možete zanemariti.</p>
            """);

        var text = $"""
            Zdravo {name},

            Obavještavamo Vas da je lozinka za Vaš HelpDesk račun upravo promijenjena.
            Vrijeme promjene: {changedAt}

            Ako promjenu niste izvršili Vi, odmah se javite administratoru.
            """;

        return new RenderedMail("Vaša lozinka je promijenjena", html, text);
    }

    // ------------------------------------------------------------ pomocne metode

    private static string Get(Dictionary<string, string> data, string key)
        => data.TryGetValue(key, out var value) ? value : string.Empty;

    private static string E(string? value) => WebUtility.HtmlEncode(value ?? string.Empty);

    private static string DetailsTable(params (string Label, string Value)[] rows)
    {
        var sb = new StringBuilder();
        sb.Append("""<table role="presentation" cellpadding="0" cellspacing="0" style="width:100%;border-collapse:collapse;margin:16px 0;">""");

        foreach (var (label, value) in rows)
        {
            sb.Append($"""
                <tr>
                  <td style="padding:10px 12px;border-bottom:1px solid #E5E9F0;color:#666666;width:38%;">{E(label)}</td>
                  <td style="padding:10px 12px;border-bottom:1px solid #E5E9F0;font-weight:600;">{E(value)}</td>
                </tr>
                """);
        }

        sb.Append("</table>");
        return sb.ToString();
    }

    private static string Layout(string title, string bodyHtml) => $$"""
        <!DOCTYPE html>
        <html lang="bs">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>{{E(title)}}</title>
        </head>
        <body style="margin:0;padding:0;background:#F3F5F8;font-family:Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#222222;">
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F3F5F8;padding:24px 12px;">
            <tr>
              <td align="center">
                <table role="presentation" width="560" cellpadding="0" cellspacing="0"
                       style="max-width:560px;width:100%;background:#FFFFFF;border-radius:10px;overflow:hidden;border:1px solid #E5E9F0;">
                  <tr>
                    <td style="background:{{AccentColor}};padding:20px 28px;color:#FFFFFF;font-size:20px;font-weight:700;">HelpDesk</td>
                  </tr>
                  <tr>
                    <td style="padding:28px;font-size:15px;line-height:1.55;">
                      <h2 style="margin:0 0 16px 0;font-size:20px;color:{{AccentColor}};">{{E(title)}}</h2>
                      {{bodyHtml}}
                    </td>
                  </tr>
                  <tr>
                    <td style="padding:16px 28px;background:#FAFBFC;border-top:1px solid #E5E9F0;color:#888888;font-size:12px;">
                      Ovo je automatska poruka. Molimo ne odgovarajte na ovaj mail.
                    </td>
                  </tr>
                </table>
              </td>
            </tr>
          </table>
        </body>
        </html>
        """;
}
