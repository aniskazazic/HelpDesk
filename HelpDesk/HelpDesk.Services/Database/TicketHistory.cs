using System;
using System.Collections.Generic;

namespace HelpDesk.Services.Database;

public partial class TicketHistory
{
    public int Id { get; set; }

    public int TicketId { get; set; }

    public int ChangedById { get; set; }

    public string Action { get; set; } = null!;

    public string? OldValue { get; set; }

    public string? NewValue { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual User ChangedBy { get; set; } = null!;

    public virtual Ticket Ticket { get; set; } = null!;
}
