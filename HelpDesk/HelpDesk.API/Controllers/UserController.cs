using HelpDesk.API.Controllers.BaseControllers;
using HelpDesk.Model;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers;

[ApiController]
[Route("[controller]")]
[Authorize]
public class UserController
    : BaseCRUDController<
        Users,
        UserSearchObject,
        UserInsertRequest,
        UserUpdateRequest>
{
    private readonly IUserService _userService;
    private readonly ICurrentUserService _currentUser;

    public UserController(IUserService service, ICurrentUserService currentUser)
        : base(service)
    {
        _userService = service;
        _currentUser = currentUser;
    }

    // Lista svih korisnika - samo Admin.
    [HttpGet]
    [Authorize(Roles = "Admin")]
    public override async Task<PagedResult<Users>> Get([FromQuery] UserSearchObject? search = null)
    {
        return await base.Get(search);
    }

    // Svaki ulogovani korisnik može vidjeti SVOJE podatke; Admin može vidjeti bilo koga.
    [HttpGet("{id}")]
    public override async Task<Users?> GetById(int id)
    {
        EnsureSelfOrAdmin(id);

        return await _service.GetByIdAsync(id);
    }

    // Kraća prečica do sopstvenog profila, bez potrebe da frontend zna svoj Id.
    [HttpGet("me")]
    public async Task<ActionResult<Users>> GetMe()
    {
        var result = await _service.GetByIdAsync(_currentUser.RequireUserId());

        if (result == null)
            return NotFound();

        return Ok(result);
    }

    // Traži korisnika po username-u - administrativna/support funkcija, zato samo Admin.
    // Vraća Users (bez PasswordHash/PasswordSalt), NIKAD UsersSensitiveResponse.
    [HttpGet("by-username/{username}")]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<Users>> GetByUsername(string username)
    {
        var result = await _userService.GetByUsernameAsync(username);

        if (result == null)
            return NotFound();

        return Ok(new Users
        {
            Id = result.Id,
            FirstName = result.FirstName,
            LastName = result.LastName,
            Email = result.Email,
            Username = result.Username,
            PhoneNumber = result.PhoneNumber,
            BirthDate = result.BirthDate,
            ProfilePicture = result.ProfilePicture,
            IsActive = result.IsActive,
            CreatedAt = result.CreatedAt,
            Roles = result.Roles
        });
    }

    [HttpPost]
    [Authorize(Roles = "Admin")]
    public override async Task<Users> Create([FromBody] UserInsertRequest request)
    {
        return await base.Create(request);
    }

    // Korisnik može mijenjati SVOJE podatke, ali ne svoje role/IsActive - to samo Admin.
    [HttpPut("{id}")]
    public override async Task<Users?> Update(int id, [FromBody] UserUpdateRequest request)
    {
        EnsureSelfOrAdmin(id);

        if (!_currentUser.IsInRole("Admin"))
        {
            request.RoleIds = null;
            request.IsActive = null;

            request.Password = null;
            request.PasswordConfirmation = null;
        }

        return await _service.UpdateAsync(id, request);
    }

    // Brisanje korisnika - samo Admin.
    [HttpDelete("{id}")]
    [Authorize(Roles = "Admin")]
    public override async Task<bool> Delete(int id)
    {
        return await base.Delete(id);
    }

    // Promjena lozinke - uvijek za SEBE. Id se namjerno ignoriše ako stigne od klijenta.
    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword(
        [FromBody] UserPasswordChangeRequest request)
    {
        request.Id = _currentUser.RequireUserId();

        await _userService.ChangePasswordAsync(request);
        return NoContent();
    }

    private void EnsureSelfOrAdmin(int targetUserId)
    {
        if (_currentUser.IsInRole("Admin"))
            return;

        if (_currentUser.UserId != targetUserId)
            throw new UnauthorizedAccessException("Nemate pristup podacima drugog korisnika.");
    }
}
