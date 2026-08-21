using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Models
{
    public class Tickets
    {
        public int Id { get; set; }

        public string TicketNumber { get; set; } = null!;

        public string Title { get; set; } = null!;

        public string Description { get; set; } = null!;

        public byte Status { get; set; }

        public byte Priority { get; set; }

        public int CategoryId { get; set; }

        public string? CategoryName { get; set; }

        public int CreatedById { get; set; }

        public string? CreatedByName { get; set; }

        public int? AssignedToId { get; set; }

        public string? AssignedToName { get; set; }

        public DateTime CreatedAt { get; set; }

        public DateTime? UpdatedAt { get; set; }

        public DateTime? ResolvedAt { get; set; }

        public DateTime? ClosedAt { get; set; }
    }
}
