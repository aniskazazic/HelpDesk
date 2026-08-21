using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class TicketInsertValidator
    : AbstractValidator<TicketInsertRequest>
{
    public TicketInsertValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty()
            .MaximumLength(200);

        RuleFor(x => x.Description)
            .NotEmpty();

        RuleFor(x => x.CategoryId)
            .GreaterThan(0);

        RuleFor(x => x.Priority)
            .InclusiveBetween((byte)1, (byte)4);
    }
}