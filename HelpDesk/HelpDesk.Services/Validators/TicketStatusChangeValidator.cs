using FluentValidation;
using HelpDesk.Model.Requests;

namespace HelpDesk.Services.Validators;

public class TicketStatusChangeValidator
    : AbstractValidator<TicketStatusChangeRequest>
{
    public TicketStatusChangeValidator()
    {
        RuleFor(x => x.Status)
            .InclusiveBetween((byte)1, (byte)4);
    }
}