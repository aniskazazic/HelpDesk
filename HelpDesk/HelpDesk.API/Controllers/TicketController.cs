using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers;

[ApiController]
[Route("[controller]")]
public class TicketController
    : BaseCRUDController<
        Tickets,
        TicketSearchObject,
        TicketInsertRequest,
        TicketUpdateRequest>
{
    private readonly ITicketService _ticketService;

    public TicketController(ITicketService service)
        : base(service)
    {
        _ticketService = service;
    }

    [HttpPut("{id:int}/assign")]
    public async Task<ActionResult<Tickets>> Assign(
        int id,
        [FromBody] TicketAssignRequest request)
    {
        var result = await _ticketService.AssignAsync(id, request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    [HttpPut("{id:int}/status")]
    public async Task<ActionResult<Tickets>> ChangeStatus(
        int id,
        [FromBody] TicketStatusChangeRequest request)
    {
        var result = await _ticketService.ChangeStatusAsync(id, request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }
}
