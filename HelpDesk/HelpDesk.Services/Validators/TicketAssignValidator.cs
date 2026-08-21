using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class TicketAssignValidator
    : AbstractValidator<TicketAssignRequest>
{
    public TicketAssignValidator()
    {
        RuleFor(x => x.AssignedToId)
            .GreaterThan(0)
            .When(x => x.AssignedToId.HasValue);
    }
}