using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class TicketCommentController
        : BaseCRUDController<
            TicketComments,
            TicketCommentSearchObject,
            TicketCommentInsertRequest,
            TicketCommentUpdateRequest>
    {
        private readonly ITicketService _ticketService;
        private readonly ICurrentUserService _currentUser;

        public TicketCommentController(
            ITicketCommentService service,
            ITicketService ticketService,
            ICurrentUserService currentUser)
            : base(service)
        {
            _ticketService = ticketService;
            _currentUser = currentUser;
        }

        // Autor komentara dolazi UVIJEK iz tokena, nikad od klijenta.
        // Korisnik smije komentarisati samo SVOJ tiket; Agent/Admin bilo koji.
        [HttpPost]
        public override async Task<TicketComments> Create([FromBody] TicketCommentInsertRequest request)
        {
            await EnsureTicketAccessAsync(request.TicketId);

            request.UserId = _currentUser.RequireUserId();

            return await _service.CreateAsync(request);
        }

        [HttpGet]
        public override async Task<PagedResult<TicketComments>> Get([FromQuery] TicketCommentSearchObject? search = null)
        {
            search ??= new TicketCommentSearchObject();

            if (search.TicketId.HasValue)
            {
                await EnsureTicketAccessAsync(search.TicketId.Value);
            }
            else if (!IsPrivileged())
            {
                throw new UnauthorizedAccessException("Morate navesti TicketId za pregled komentara.");
            }

            return await _service.GetAsync(search);
        }

        [HttpGet("{id}")]
        public override async Task<TicketComments?> GetById(int id)
        {
            var comment = await _service.GetByIdAsync(id);

            if (comment == null)
                return null;

            await EnsureTicketAccessAsync(comment.TicketId);

            return comment;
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
                throw new UnauthorizedAccessException("Nemate pristup komentarima ovog tiketa.");
        }

        [HttpPut("{id}")]
        public override async Task<TicketComments?> Update(int id, [FromBody] TicketCommentUpdateRequest request)
        {
            await EnsureCommentOwnerOrAdminAsync(id);
            return await _service.UpdateAsync(id, request);
        }

        [HttpDelete("{id}")]
        public override async Task<bool> Delete(int id)
        {
            await EnsureCommentOwnerOrAdminAsync(id);
            return await base.Delete(id);
        }

        private async Task EnsureCommentOwnerOrAdminAsync(int commentId)
        {
            if (_currentUser.IsInRole("Admin"))
                return;

            var comment = await _service.GetByIdAsync(commentId);

            if (comment == null)
                throw new KeyNotFoundException("Komentar ne postoji.");

            if (comment.UserId != _currentUser.UserId)
                throw new UnauthorizedAccessException("Možete izmijeniti ili obrisati samo svoj komentar.");
        }
    }
}