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
       
    }
}