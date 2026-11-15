using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class ResetPasswordValidator
    : AbstractValidator<ResetPasswordRequest>
{
    public ResetPasswordValidator()
    {
        RuleFor(x => x.Email)
            .NotEmpty()
            .WithMessage("Email je obavezan.")
            .EmailAddress()
            .WithMessage("Email adresa nije ispravnog formata.")
            .MaximumLength(255)
            .WithMessage("Email ne može imati više od 255 karaktera.");

        RuleFor(x => x.Code)
            .NotEmpty()
            .WithMessage("Kod je obavezan.")
            .Matches(@"^\d{6}$")
            .WithMessage("Kod mora imati tačno 6 cifara.");

        RuleFor(x => x.NewPassword)
            .NotEmpty()
            .WithMessage("Nova lozinka je obavezna.")
            .MinimumLength(6)
            .WithMessage("Nova lozinka mora imati najmanje 6 karaktera.");

        RuleFor(x => x.ConfirmNewPassword)
            .NotEmpty()
            .WithMessage("Potvrda nove lozinke je obavezna.")
            .Equal(x => x.NewPassword)
            .WithMessage("Nova lozinka i potvrda moraju biti iste.");
    }
}
