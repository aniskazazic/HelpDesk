using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Services
{
    public class TicketHistoryService
    : ITicketHistoryService
    {
        private readonly HelpDeskContext _context;

        public TicketHistoryService(
            HelpDeskContext context)
        {
            _context = context;
        }

        public async Task<List<Model.Models.TicketHistory>>
            GetByTicketIdAsync(int ticketId)
        {
            var items = await _context.TicketHistories
                .AsNoTracking()
                .Include(x => x.ChangedBy)
                .Where(x => x.TicketId == ticketId)
                .OrderByDescending(x => x.CreatedAt)
                .ToListAsync();

            return items
                .Select(x => new Model.Models.TicketHistory
                {
                    Id = x.Id,
                    TicketId = x.TicketId,
                    ChangedById = x.ChangedById,
                    ChangedByName = x.ChangedBy == null
                        ? null
                        : $"{x.ChangedBy.FirstName} {x.ChangedBy.LastName}",
                    Action = x.Action,
                    OldValue = x.OldValue,
                    NewValue = x.NewValue,
                    CreatedAt = x.CreatedAt
                })
                .ToList();
        }

        public async Task AddAsync(
            int ticketId,
            int changedById,
            string action,
            string? oldValue,
            string? newValue)
        {
            var entity = new TicketHistory
            {
                TicketId = ticketId,
                ChangedById = changedById,
                Action = action,
                OldValue = oldValue,
                NewValue = newValue,
                CreatedAt = DateTime.UtcNow
            };

            _context.TicketHistories.Add(entity);

            await _context.SaveChangesAsync();
        }
    }
}
