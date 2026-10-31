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
        public class RoleController
            : BaseCRUDController<
                Roles,
                RoleSearchObject,
                RoleInsertRequest,
                RoleUpdateRequest>
        {
            public RoleController(IRoleService service)
                : base(service)
            {
            }
        }
    }

