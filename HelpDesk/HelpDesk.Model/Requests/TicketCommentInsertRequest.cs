using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Requests
{
    public class TicketCommentInsertRequest
    {
        public int TicketId { get; set; }

        public int? UserId { get; set; }

        public string Content { get; set; } = null!;
    }
}
