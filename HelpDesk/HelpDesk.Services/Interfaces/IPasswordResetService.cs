using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Interfaces;

public interface IPasswordResetService
{

    Task RequestResetAsync(ForgotPasswordRequest request);

    Task ResetPasswordAsync(ResetPasswordRequest request);
}
