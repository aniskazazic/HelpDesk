using HelpDesk.API.Services.AccessManager;
using HelpDesk.Model.Access;
using HelpDesk.Model.Requests;
using HelpDesk.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;

namespace HelpDesk.API.Controllers
{
    [ApiController]
    [Route("[controller]")]
    public class AccessController : ControllerBase
    {
        private readonly IAccessManager _accessManager;
        private readonly IUserService _userService;
        public AccessController(IAccessManager accessManager, IUserService userService)
        {
            _accessManager = accessManager;
            _userService = userService;
        }

        [HttpPost("Login")]
        [AllowAnonymous]
        public async Task<ActionResult> Login([FromBody] UserLoginRequest request)
        {
            var result = await _accessManager.LoginAsync(request);
            return Ok(result);
        }

        [HttpPost("LoginWithRefreshToken")]
        [AllowAnonymous]
        public async Task<ActionResult> LoginWithRefreshToken([FromBody] RefreshAccessTokenRequest request)
        {
            var result = await _accessManager.LoginWithRefreshTokenAsync(request);
            return Ok(result);
        }

        [HttpPost("Register")]
        [AllowAnonymous]
        public async Task<IActionResult> Register([FromBody] UserInsertRequest request)
        {
            // Sigurnosno: RoleIds se NIKAD ne uzima od anonimnog pozivaoca,
            // inače bi svako mogao da se registruje direktno kao Admin.
            // UserService.CreateAsync automatski dodjeljuje default "User" rolu kad je RoleIds null.
            request.RoleIds = null;
            request.ProfilePicture = null;

            await _userService.CreateAsync(request);
            return Ok("Registracija uspješno izvršena !");
        }
    }
}

