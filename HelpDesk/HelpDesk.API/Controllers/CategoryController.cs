using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model;
using HelpDesk.Model.Constants;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers
{
    [ApiController]
    [Route("[controller]")]
    [Authorize]
    public class CategoryController
        : BaseCRUDController<
            Categories,
            CategorySearchObject,
            CategoryInsertRequest,
            CategoryUpdateRequest>
    {
        public CategoryController(ICategoryService service)
            : base(service)
        {
        }

        [HttpPost]
        [Authorize(Roles = RoleNames.Admin)]
        public override async Task<Categories> Create(
            [FromBody] CategoryInsertRequest request)
        {
            return await base.Create(request);
        }

        [HttpPut("{id:int}")]
        [Authorize(Roles = RoleNames.Admin)]
        public override async Task<Categories?> Update(
            int id, [FromBody] CategoryUpdateRequest request)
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