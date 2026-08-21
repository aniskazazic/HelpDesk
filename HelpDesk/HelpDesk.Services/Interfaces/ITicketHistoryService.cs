using HelpDesk.Model.Models;

namespace HelpDesk.Services.Interfaces;

public interface ITicketHistoryService
{
    Task<List<TicketHistory>> GetByTicketIdAsync(
        int ticketId);

    Task AddAsync(
        int ticketId,
        int changedById,
        string action,
        string? oldValue,
        string? newValue);
}