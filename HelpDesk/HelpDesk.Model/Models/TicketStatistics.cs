using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Models
{
    public class TicketStatistics
    {
        public int TotalTickets { get; set; }

        public Dictionary<byte, int> TicketsByStatus { get; set; } = new();

        public Dictionary<byte, int> TicketsByPriority { get; set; } = new();
    }
}
