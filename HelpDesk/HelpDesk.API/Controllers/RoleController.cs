using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Constants;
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

            [HttpPost]
            [Authorize(Roles = RoleNames.Admin)]
            public override async Task<Roles> Create(
                [FromBody] RoleInsertRequest request)
            {
                return await base.Create(request);
            }

            [HttpPut("{id:int}")]
            [Authorize(Roles = RoleNames.Admin)]
            public override async Task<Roles?> Update(
                int id, [FromBody] RoleUpdateRequest request)
            {
                return await base.Update(id, request);
            }

            [HttpDelete("{id:int}")]
            [Authorize(Roles = RoleNames.Admin)]
            public override async Task<bool> Delete(int id)
            {
                return await base.Delete(id);
            }
        }
    }

