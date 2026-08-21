using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class UserUpdateValidator
    : AbstractValidator<UserUpdateRequest>
{
    public UserUpdateValidator()
    {
        RuleFor(x => x.FirstName)
            .MaximumLength(100)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.FirstName));

        RuleFor(x => x.LastName)
            .MaximumLength(100)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.LastName));

        RuleFor(x => x.Username)
            .MaximumLength(50)
            .Matches(@"^[a-zA-Z0-9_]+$")
            .When(x =>
                !string.IsNullOrWhiteSpace(x.Username));

        RuleFor(x => x.Email)
            .EmailAddress()
            .MaximumLength(255)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.Email));

        RuleFor(x => x.Password)
            .MinimumLength(6)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.Password));

        RuleFor(x => x.PasswordConfirmation)
            .Equal(x => x.Password)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.Password));

        RuleFor(x => x.PhoneNumber)
            .MaximumLength(20)
            .Matches(@"^\+?[0-9\s\-]+$")
            .When(x =>
                !string.IsNullOrWhiteSpace(x.PhoneNumber));

        RuleFor(x => x.BirthDate)
            .LessThan(DateTime.Today)
            .GreaterThan(new DateTime(1900, 1, 1))
            .When(x => x.BirthDate.HasValue);

        RuleForEach(x => x.RoleIds)
            .GreaterThan(0);
    }
}