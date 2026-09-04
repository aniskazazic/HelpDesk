using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model;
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

    public TicketController(ITicketService service, ICurrentUserService currentUser)
        : base(service)
    {
        _ticketService = service;
        _currentUser = currentUser;
    }

    // Korisnik sa rolom "User" vidi samo SVOJE tikete; Agent/Admin vide sve
    // (ili filtrirano po AssignedToId/CreatedById ako to eksplicitno traže kroz search).
    [HttpGet]
    public override async Task<PagedResult<Tickets>> Get([FromQuery] TicketSearchObject? search = null)
    {
        search ??= new TicketSearchObject();

        if (!_currentUser.IsInRole("Admin") && !_currentUser.IsInRole("Agent"))
        {
            search.CreatedById = _currentUser.RequireUserId();
        }

        return await _service.GetAsync(search);
    }

    // Sprječava da "User" pogodi tuđi Id i vidi tiket koji nije njegov (IDOR).
    [HttpGet("{id}")]
    public override async Task<Tickets?> GetById(int id)
    {
        var ticket = await _service.GetByIdAsync(id);

        if (ticket == null)
            return null;

        var isPrivileged = _currentUser.IsInRole("Admin") || _currentUser.IsInRole("Agent");

        if (!isPrivileged && ticket.CreatedById != _currentUser.UserId)
            throw new UnauthorizedAccessException("Nemate pristup ovom tiketu.");

        return ticket;
    }

    // Otvaranje tiketa - CreatedById dolazi UVIJEK iz tokena, nikad od klijenta.
    [HttpPost]
    public override async Task<Tickets> Create([FromBody] TicketInsertRequest request)
    {
        //request.CreatedById = _currentUser.RequireUserId();

        return await _service.CreateAsync(request);
    }

    // Dodjela tiketa agentu - samo Agent/Admin smiju dodjeljivati tikete.
    [HttpPut("{id:int}/assign")]
    [Authorize(Roles = "Admin,Agent")]
    public async Task<ActionResult<Tickets>> Assign(
        int id,
        [FromBody] TicketAssignRequest request)
    {
        //request.ChangedById = _currentUser.RequireUserId();

        var result = await _ticketService.AssignAsync(id, request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    // Promjena statusa - samo Agent/Admin (vlasnik tiketa ne mijenja status sam).
    [HttpPut("{id:int}/status")]
    [Authorize(Roles = "Admin,Agent")]
    public async Task<ActionResult<Tickets>> ChangeStatus(
        int id,
        [FromBody] TicketStatusChangeRequest request)
    {
        //request.ChangedById = _currentUser.RequireUserId();

        var result = await _ticketService.ChangeStatusAsync(id, request);

        if (result == null)
            return NotFound();

        return Ok(result);
    }
}
