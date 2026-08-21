using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Requests
{
    public class TicketCommentUpdateRequest
    {
        public string Content { get; set; } = null!;
    }
}
