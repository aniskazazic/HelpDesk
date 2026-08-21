using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class UserPasswordChangeValidator
    : AbstractValidator<UserPasswordChangeRequest>
{
    public UserPasswordChangeValidator()
    {
        RuleFor(x => x.Password)
            .NotEmpty()
            .WithMessage("Trenutna lozinka je obavezna.");

        RuleFor(x => x.NewPassword)
            .NotEmpty()
            .WithMessage("Nova lozinka je obavezna.")
            .MinimumLength(6)
            .WithMessage(
                "Nova lozinka mora imati najmanje 6 karaktera.");

        RuleFor(x => x.ConfirmNewPassword)
            .NotEmpty()
            .WithMessage(
                "Potvrda nove lozinke je obavezna.")
            .Equal(x => x.NewPassword)
            .WithMessage(
                "Nova lozinka i potvrda moraju biti iste.");
    }
}