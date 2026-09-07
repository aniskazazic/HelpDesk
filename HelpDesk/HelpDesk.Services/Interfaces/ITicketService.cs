using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using static HelpDesk.Services.BaseService.Interface.ICRUDService;

namespace HelpDesk.Services.Interfaces;

public interface ITicketService
    : ICRUDService<
        Tickets,
        TicketSearchObject,
        TicketInsertRequest,
        TicketUpdateRequest>
{
    Task<Tickets?> AssignAsync(
        int id,
        TicketAssignRequest request);

    Task<Tickets?> ChangeStatusAsync(
        int id,
        TicketStatusChangeRequest request);

    Task<TicketStatistics> GetStatisticsAsync();
}