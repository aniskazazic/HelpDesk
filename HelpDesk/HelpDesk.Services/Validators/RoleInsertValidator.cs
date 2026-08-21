using FluentValidation;
using HelpDesk.Model.Requests;

public class RoleInsertValidator
    : AbstractValidator<RoleInsertRequest>
{
    public RoleInsertValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .MaximumLength(50);

        RuleFor(x => x.Description)
            .MaximumLength(255);
    }
}