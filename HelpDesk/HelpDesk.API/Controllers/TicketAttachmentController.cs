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

        public TicketAttachmentController(ITicketAttachmentService service)
        {
            _service = service;
        }

        [HttpPost("upload")]
        [RequestSizeLimit(10_000_000)]
        public async Task<ActionResult<TicketAttachments>> Upload(
            [FromForm] int ticketId,
            [FromForm] int uploadedById,
            IFormFile file)
        {
            if (file == null || file.Length == 0)
                return BadRequest("File je obavezan.");

            await using var stream = file.OpenReadStream();

            var result = await _service.UploadAsync(
                ticketId,
                uploadedById,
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