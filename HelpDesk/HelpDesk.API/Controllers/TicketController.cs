using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model;
using HelpDesk.Model.Constants;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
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
    private readonly ICurrentUserService _currentUser;

    public TicketController(
        ITicketService service,
        ICurrentUserService currentUser)
        : base(service)
    {
        _ticketService = service;
        _currentUser = currentUser;
    }

    [HttpGet]
    public override async Task<PagedResult<Tickets>> Get(
        [FromQuery] TicketSearchObject? search = null)
    {
        search ??= new TicketSearchObject();

        if (!_currentUser.IsInRole(RoleNames.Admin) &&
            !_currentUser.IsInRole(RoleNames.Agent))
        {
            search.CreatedById =
                _currentUser.RequireUserId();
        }

        return await _service.GetAsync(search);
    }

    [HttpGet("{id:int}")]
    public override async Task<Tickets?> GetById(int id)
    {
        var ticket =
            await _service.GetByIdAsync(id);

        if (ticket == null)
            return null;

        var isPrivileged =
            _currentUser.IsInRole(RoleNames.Admin) ||
            _currentUser.IsInRole(RoleNames.Agent);

        if (!isPrivileged &&
            ticket.CreatedById != _currentUser.UserId)
        {
            throw new UnauthorizedAccessException(
                "Nemate pristup ovom tiketu.");
        }

        return ticket;
    }

    [HttpPost]
    public override async Task<Tickets> Create(
        [FromBody] TicketInsertRequest request)
    {
        return await _service.CreateAsync(request);
    }

    [HttpPut("{id:int}/assign")]
    [Authorize(Roles = RoleNames.Admin + "," + RoleNames.Agent)]
    public async Task<ActionResult<Tickets>> Assign(
        int id,
        [FromBody] TicketAssignRequest request)
    {
        var result =
            await _ticketService.AssignAsync(
                id,
                request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    [HttpPut("{id:int}/status")]
    [Authorize(Roles = RoleNames.Admin + "," + RoleNames.Agent)]
    public async Task<ActionResult<Tickets>> ChangeStatus(
        int id,
        [FromBody] TicketStatusChangeRequest request)
    {
        var result =
            await _ticketService.ChangeStatusAsync(
                id,
                request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    [HttpGet("statistics")]
    [Authorize(Roles = RoleNames.Admin)]
    public async Task<ActionResult<TicketStatistics>> GetStatistics()
    {
        var result =
            await _ticketService.GetStatisticsAsync();

        return Ok(result);
    }
}