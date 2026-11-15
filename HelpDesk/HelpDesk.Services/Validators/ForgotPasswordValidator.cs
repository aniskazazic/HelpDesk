using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class ForgotPasswordValidator
    : AbstractValidator<ForgotPasswordRequest>
{
    public ForgotPasswordValidator()
    {
        RuleFor(x => x.Email)
            .NotEmpty()
            .WithMessage("Email je obavezan.")
            .EmailAddress()
            .WithMessage("Email adresa nije ispravnog formata.")
            .MaximumLength(255)
            .WithMessage("Email ne može imati više od 255 karaktera.");
    }
}
