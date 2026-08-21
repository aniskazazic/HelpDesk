using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Requests
{
    public class TicketUpdateRequest
    {
        public string? Title { get; set; }

        public string? Description { get; set; }

        public int? CategoryId { get; set; }

        public byte? Priority { get; set; }
    }
}
