using FluentValidation;
using HelpDesk.Model.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Validators
{
    public class TicketCommentUpdateValidator
    : AbstractValidator<TicketCommentUpdateRequest>
    {
        public TicketCommentUpdateValidator()
        {
            RuleFor(x => x.Content)
                .NotEmpty()
                .MaximumLength(5000);
        }
    }
}
