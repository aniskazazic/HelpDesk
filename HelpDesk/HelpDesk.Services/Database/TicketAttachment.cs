using System;
using System.Collections.Generic;

namespace HelpDesk.Services.Database;

public partial class TicketAttachment
{
    public int Id { get; set; }

    public int TicketId { get; set; }

    public int UploadedById { get; set; }

    public string FileName { get; set; } = null!;

    public string StoredFileName { get; set; } = null!;

    public string FilePath { get; set; } = null!;

    public string ContentType { get; set; } = null!;

    public long FileSize { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Ticket Ticket { get; set; } = null!;

    public virtual User UploadedBy { get; set; } = null!;
}
