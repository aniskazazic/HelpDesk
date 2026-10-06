using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.API.Security;
using HelpDesk.Model.Models;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

[ApiController]
[Route("[controller]")]
[Authorize]
public class TicketHistoryController : ControllerBase
{
    private readonly ITicketHistoryService _service;
    private readonly ITicketService _ticketService;
    private readonly ICurrentUserService _currentUser;

    public TicketHistoryController(
        ITicketHistoryService service,
        ITicketService ticketService,
        ICurrentUserService currentUser)
    {
        _service = service;
        _ticketService = ticketService;
        _currentUser = currentUser;
    }

    [HttpGet("ticket/{ticketId:int}")]
    public async Task<ActionResult<List<TicketHistory>>> GetByTicketId(int ticketId)
    {
        await EnsureTicketAccessAsync(ticketId);
        return Ok(await _service.GetByTicketIdAsync(ticketId));
    }

    private async Task EnsureTicketAccessAsync(int ticketId)
    {
        var ticket = await _ticketService.GetByIdAsync(ticketId);

        if (ticket == null)
            throw new UnauthorizedAccessException("Tiket ne postoji.");

        if (!_currentUser.CanAccess(ticket))
            throw new UnauthorizedAccessException("Nemate pristup ovom tiketu.");
    }
}