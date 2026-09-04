using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Database;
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
        private readonly ICurrentUserService _currentUser;

        public TicketCommentController(ITicketCommentService service, ICurrentUserService currentUser)
            : base(service)
        {
            _currentUser = currentUser;
        }

        // Autor komentara dolazi UVIJEK iz tokena, nikad od klijenta.
        [HttpPost]
        public override async Task<TicketComments> Create([FromBody] TicketCommentInsertRequest request)
        {
            request.UserId = _currentUser.RequireUserId();

            return await _service.CreateAsync(request);
        }
    }
}