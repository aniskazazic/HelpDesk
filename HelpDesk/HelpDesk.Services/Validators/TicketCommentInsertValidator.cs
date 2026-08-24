using FluentValidation;
using HelpDesk.Model.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Validators
{
    public class TicketCommentInsertValidator
    : AbstractValidator<TicketCommentInsertRequest>
    {
        public TicketCommentInsertValidator()
        {
            RuleFor(x => x.TicketId)
                .GreaterThan(0);

            RuleFor(x => x.UserId)
                .GreaterThan(0);

            RuleFor(x => x.Content)
                .NotEmpty()
                .MaximumLength(5000);
        }
    }
}
