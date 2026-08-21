using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.SearchObjects
{
    public class TicketCommentSearchObject : BaseSearchObject
    {
        public int? TicketId { get; set; }

        public int? UserId { get; set; }
    }
}
