using FluentValidation;
using HelpDesk.Model.Requests;

public class CategoryInsertValidator
    : AbstractValidator<CategoryInsertRequest>
{
    public CategoryInsertValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .MaximumLength(100);

        RuleFor(x => x.Description)
            .MaximumLength(500);
    }
}