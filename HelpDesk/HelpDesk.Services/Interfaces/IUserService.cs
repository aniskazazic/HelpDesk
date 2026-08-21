using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using static HelpDesk.Services.BaseService.Interface.ICRUDService;

namespace HelpDesk.Services.Interfaces;

public interface IUserService
    : ICRUDService<
        Users,
        UserSearchObject,
        UserInsertRequest,
        UserUpdateRequest>
{
    Task<UsersSensitiveResponse?> GetByUsernameAsync(
        string username);

    Task<Users?> GetWithRoleByIdAsync(int id);

    Task ChangePasswordAsync(
        UserPasswordChangeRequest request);

    Task AssignRolesAsync(
        int userId,
        List<int> roleIds);
}
