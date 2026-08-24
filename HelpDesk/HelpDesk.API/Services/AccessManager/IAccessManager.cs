using HelpDesk.Model.Access;

namespace HelpDesk.API.Services.AccessManager
{
    
    public interface IAccessManager
    {
        Task<UserLoginResponse> LoginAsync(UserLoginRequest request);
        Task<UserLoginResponse> LoginWithRefreshTokenAsync(RefreshAccessTokenRequest request);
    }
    
}
