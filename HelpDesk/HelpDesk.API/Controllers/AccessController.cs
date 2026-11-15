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
        private readonly IPasswordResetService _passwordResetService;

        public AccessController(
            IAccessManager accessManager,
            IUserService userService,
            IPasswordResetService passwordResetService)
        {
            _accessManager = accessManager;
            _userService = userService;
            _passwordResetService = passwordResetService;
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

        [HttpPost("ForgotPassword")]
        [AllowAnonymous]
        public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest request)
        {
            await _passwordResetService.RequestResetAsync(request);

            // Isti odgovor bez obzira da li racun postoji (ne otkrivamo koji emailovi su registrovani).
            return Ok(new
            {
                message = "Ako račun s tom email adresom postoji, poslali smo kod za reset lozinke."
            });
        }

        [HttpPost("ResetPassword")]
        [AllowAnonymous]
        public async Task<IActionResult> ResetPassword([FromBody] ResetPasswordRequest request)
        {
            await _passwordResetService.ResetPasswordAsync(request);

            return Ok(new
            {
                message = "Lozinka je uspješno promijenjena. Sada se možete prijaviti."
            });
        }
    }
}

