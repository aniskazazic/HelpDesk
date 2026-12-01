using System.Text.Json.Serialization;

namespace HelpDesk.Messaging;

/// <summary>
/// Vrste mailova koje mail servis zna da napravi.
/// U JSON-u se salje kao tekst (npr. "Welcome").
///
/// Ocekivani kljucevi u MailRequest.Data po sablonu:
///   Welcome             : FirstName
///   TicketAssigned      : FirstName, TicketNumber, Title, Priority, CreatedByName
///   TicketStatusChanged : FirstName, TicketNumber, Title, OldStatus, NewStatus
///   PasswordResetCode   : FirstName, Code, ValidMinutes
///   PasswordChanged     : FirstName, ChangedAt (vec formatiran tekst, npr. "26.11.2026 14:05 (UTC)")
/// </summary>
[JsonConverter(typeof(JsonStringEnumConverter))]
public enum MailTemplate
{
    Welcome,
    TicketAssigned,
    TicketStatusChanged,
    PasswordResetCode,
    PasswordChanged
}
