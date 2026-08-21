using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class TicketUpdateValidator
    : AbstractValidator<TicketUpdateRequest>
{
    public TicketUpdateValidator()
    {
        RuleFor(x => x.Title)
            .MaximumLength(200)
            .When(x =>
                !string.IsNullOrWhiteSpace(x.Title));

        RuleFor(x => x.CategoryId)
            .GreaterThan(0)
            .When(x => x.CategoryId.HasValue);

        RuleFor(x => x.Priority)
            .InclusiveBetween((byte)1, (byte)4)
            .When(x => x.Priority.HasValue);
    }
}