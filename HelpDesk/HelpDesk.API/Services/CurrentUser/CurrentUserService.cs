using System.Security.Claims;
using HelpDesk.API.Services.AccessManager;
using HelpDesk.Services.Interfaces;

namespace HelpDesk.API.Services.CurrentUser
{
    public class CurrentUserService : ICurrentUserService
    {
        private readonly IHttpContextAccessor _httpContextAccessor;

        public CurrentUserService(IHttpContextAccessor httpContextAccessor)
        {
            _httpContextAccessor = httpContextAccessor;
        }

        private ClaimsPrincipal? User => _httpContextAccessor.HttpContext?.User;

        public bool IsAuthenticated =>
            User?.Identity?.IsAuthenticated == true;

        public int? UserId
        {
            get
            {
                var value = User?.FindFirst(ClaimNames.Id)?.Value;
                return int.TryParse(value, out var id) ? id : null;
            }
        }

        public IReadOnlyList<string> Roles =>
            User?.FindAll(ClaimTypes.Role).Select(x => x.Value).ToList()
            ?? new List<string>();

        public bool IsInRole(string role) =>
            User?.IsInRole(role) == true;

        public int RequireUserId() =>
            UserId ?? throw new UnauthorizedAccessException("Korisnik nije autentifikovan.");
    }
}
