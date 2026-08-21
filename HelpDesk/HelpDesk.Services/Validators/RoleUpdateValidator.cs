using FluentValidation;
using HelpDesk.Model.Requests;

public class RoleUpdateValidator
    : AbstractValidator<RoleUpdateRequest>
{
    public RoleUpdateValidator()
    {
        RuleFor(x => x.Name)
            .MaximumLength(50)
            .When(x => !string.IsNullOrWhiteSpace(x.Name));

        RuleFor(x => x.Description)
            .MaximumLength(255);
    }
}