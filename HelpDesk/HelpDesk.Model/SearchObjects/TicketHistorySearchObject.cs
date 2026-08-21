using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.SearchObjects
{
    public class TicketHistorySearchObject : BaseSearchObject
    {
        public int? TicketId { get; set; }

        public int? ChangedById { get; set; }

        public string? Action { get; set; }
    }
}
