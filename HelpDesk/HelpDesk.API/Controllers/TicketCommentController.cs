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
        public TicketCommentController(ITicketCommentService service)
            : base(service)
        {
        }
    }
}