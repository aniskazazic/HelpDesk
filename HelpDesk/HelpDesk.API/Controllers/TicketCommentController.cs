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

        // Lista komentara mora biti filtrirana na tiket koji pozivalac zaista smije vidjeti.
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
                // Bez TicketId filtera, obican korisnik ne smije vidjeti tudje komentare - prisili filter na svoje tikete
                // nije direktno moguce (search nema CreatedById na tiketu), zato zahtijevamo TicketId.
                throw new UnauthorizedAccessException("Morate navesti TicketId za pregled komentara.");
            }

            return await _service.GetAsync(search);
        }

        // Pristup pojedinačnom komentaru - samo ako pripada tiketu koji korisnik smije vidjeti.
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
    }
}