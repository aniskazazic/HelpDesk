using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using static HelpDesk.Services.BaseService.Interface.ICRUDService;

namespace HelpDesk.Services.Interfaces;

public interface IRoleService
    : ICRUDService<
        Roles,
        RoleSearchObject,
        RoleInsertRequest,
        RoleUpdateRequest>
{
}