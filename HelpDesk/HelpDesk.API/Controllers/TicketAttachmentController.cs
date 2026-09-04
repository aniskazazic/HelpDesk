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

        public TicketAttachmentController(ITicketAttachmentService service, ICurrentUserService currentUser)
        {
            _service = service;
            _currentUser = currentUser;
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
            var result = await _service.DownloadAsync(id);

            if (result == null)
                return NotFound();

            return File(result.Value.Stream, result.Value.ContentType, result.Value.FileName);
        }


        [HttpDelete("{id:int}")]
        public async Task<IActionResult> Delete(int id)
        {
            var result = await _service.DeleteAsync(id);

            if (!result)
                return NotFound();

            return NoContent();
        }

    }
}