using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers;

[ApiController]
[Route("[controller]")]
public class UserController
    : BaseCRUDController<
        Users,
        UserSearchObject,
        UserInsertRequest,
        UserUpdateRequest>
{
    private readonly IUserService _userService;

    public UserController(IUserService service)
        : base(service)
    {
        _userService = service;
    }

    [HttpGet("by-username/{username}")]
    public async Task<ActionResult<UsersSensitiveResponse>> GetByUsername(
        string username)
    {
        var result = await _userService.GetByUsernameAsync(username);

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword(
        [FromBody] UserPasswordChangeRequest request)
    {
        await _userService.ChangePasswordAsync(request);
        return NoContent();
    }
}
