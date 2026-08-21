using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.SearchObjects
{
    public class TicketSearchObject : BaseSearchObject
    {
        public string? TicketNumber { get; set; }

        public string? Title { get; set; }

        public byte? Status { get; set; }

        public byte? Priority { get; set; }

        public int? CategoryId { get; set; }

        public int? CreatedById { get; set; }

        public int? AssignedToId { get; set; }

        public bool? UnassignedOnly { get; set; }

        public DateTime? CreatedFrom { get; set; }

        public DateTime? CreatedTo { get; set; }
    }
}
