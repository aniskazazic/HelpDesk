using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Models;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers
{

    [ApiController]
    [Route("[controller]")]
    [Authorize]
    public class TicketHistoryController : ControllerBase
    {
        private readonly ITicketHistoryService _service;

        public TicketHistoryController(ITicketHistoryService service)
        {
            _service = service;
        }

        [HttpGet("ticket/{ticketId:int}")]
        public async Task<ActionResult<List<TicketHistory>>> GetByTicketId(int ticketId)
        {
            return Ok(await _service.GetByTicketIdAsync(ticketId));
        }
    }
}
