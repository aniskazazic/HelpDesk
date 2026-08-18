using System;
using System.Collections.Generic;

namespace HelpDesk.Services.Database;

public partial class Ticket
{
    public int Id { get; set; }

    public string TicketNumber { get; set; } = null!;

    public string Title { get; set; } = null!;

    public string Description { get; set; } = null!;

    public byte Status { get; set; }

    public byte Priority { get; set; }

    public int CategoryId { get; set; }

    public int CreatedById { get; set; }

    public int? AssignedToId { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public DateTime? ResolvedAt { get; set; }

    public DateTime? ClosedAt { get; set; }

    public bool IsDeleted { get; set; }

    public virtual User? AssignedTo { get; set; }

    public virtual Category Category { get; set; } = null!;

    public virtual User CreatedBy { get; set; } = null!;

    public virtual ICollection<TicketAttachment> TicketAttachments { get; set; } = new List<TicketAttachment>();

    public virtual ICollection<TicketComment> TicketComments { get; set; } = new List<TicketComment>();

    public virtual ICollection<TicketHistory> TicketHistories { get; set; } = new List<TicketHistory>();
}
