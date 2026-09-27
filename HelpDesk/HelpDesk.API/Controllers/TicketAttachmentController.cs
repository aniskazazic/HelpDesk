using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers
{
    [ApiController]
    [Route("[controller]")]
    [Authorize]
    public class TicketAttachmentController : ControllerBase
    {
        private readonly ITicketAttachmentService _service;
        private readonly ICurrentUserService _currentUser;
        private readonly ITicketService _ticketService;

        public TicketAttachmentController(ITicketAttachmentService service, ICurrentUserService currentUser, ITicketService ticketService)
        {
            _service = service;
            _currentUser = currentUser;
            _ticketService = ticketService;
        }

        [HttpPost("upload")]
        [RequestSizeLimit(10_000_000)]
        public async Task<ActionResult<TicketAttachments>> Upload(
            [FromForm] int ticketId,
            IFormFile file)
        {
            if (file == null || file.Length == 0)
                return BadRequest("File je obavezan.");

            await using var stream = file.OpenReadStream();

            // Ko je upload-ovao dolazi UVIJEK iz tokena, nikad od klijenta.
            var result = await _service.UploadAsync(
                ticketId,
                _currentUser.RequireUserId(),
                stream,
                file.FileName,
                file.ContentType,
                file.Length);

            return Ok(result);
        }

        [HttpGet("{id:int}/download")]
        public async Task<IActionResult> Download(int id)
        {
            var attachment = await _service.GetByIdAsync(id);
            if (attachment == null)
                return NotFound();

            await EnsureTicketAccessAsync(attachment.TicketId);

            var result = await _service.DownloadAsync(id);
            if (result == null)
                return NotFound();

            return File(result.Value.Stream, result.Value.ContentType, result.Value.FileName);
        }


        [HttpDelete("{id:int}")]
        public async Task<IActionResult> Delete(int id)
        {
            var attachment = await _service.GetByIdAsync(id);
            if (attachment == null)
                return NotFound();

            await EnsureTicketAccessAsync(attachment.TicketId);

            var result = await _service.DeleteAsync(id);
            return result ? NoContent() : NotFound();
        }


        [HttpGet("ticket/{ticketId:int}")]
        public async Task<ActionResult<List<TicketAttachments>>> GetByTicketId(int ticketId)
        {
            await EnsureTicketAccessAsync(ticketId);
            return Ok(await _service.GetByTicketIdAsync(ticketId));
        }

        private bool IsPrivileged()
            => _currentUser.IsInRole("Admin") || _currentUser.IsInRole("Agent");

        private async Task EnsureTicketAccessAsync(int ticketId)
        {
            if (IsPrivileged())
                return;

            var ticket = await _ticketService.GetByIdAsync(ticketId);

            if (ticket == null)
                throw new UnauthorizedAccessException("Tiket ne postoji.");

            if (ticket.CreatedById != _currentUser.UserId)
                throw new UnauthorizedAccessException("Nemate pristup prilozima ovog tiketa.");
        }
    }
}