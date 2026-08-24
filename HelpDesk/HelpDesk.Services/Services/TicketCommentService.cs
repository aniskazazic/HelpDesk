using FluentValidation;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.BaseService.Implementation;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using MapsterMapper;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Services
{
    public class TicketCommentService
    : BaseCRUDService<
        TicketComments,
        TicketCommentSearchObject,
        TicketComment,
        TicketCommentInsertRequest,
        TicketCommentUpdateRequest>,
      ITicketCommentService
    {
        public TicketCommentService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<TicketCommentInsertRequest> insertValidator,
            IValidator<TicketCommentUpdateRequest> updateValidator)
            : base(
                context,
                mapper,
                insertValidator,
                updateValidator)
        {
        }

        protected override IQueryable<TicketComment> ApplyFilter(IQueryable<TicketComment> query,TicketCommentSearchObject? searchObject)
        {
            query = query
                .Include(x => x.User);

            if (searchObject?.TicketId.HasValue == true)
            {
                query = query.Where(x =>
                    x.TicketId ==
                    searchObject.TicketId.Value);
            }

            if (searchObject?.UserId.HasValue == true)
            {
                query = query.Where(x =>
                    x.UserId ==
                    searchObject.UserId.Value);
            }

            return query;
        }

        public override async Task<TicketComments?> GetByIdAsync(int id)
        {
            var entity = await Context.TicketComments
                .AsNoTracking()
                .Include(x => x.User)
                .FirstOrDefaultAsync(x =>
                    x.Id == id);

            return entity == null
                ? null
                : MapToResponse(entity);
        }

        protected override TicketComments MapToResponse( TicketComment entity)
        {
            return new TicketComments
            {
                Id = entity.Id,
                TicketId = entity.TicketId,
                UserId = entity.UserId,
                UserName = entity.User == null
                    ? null
                    : $"{entity.User.FirstName} {entity.User.LastName}",
                Content = entity.Content,
                CreatedAt = entity.CreatedAt,
                UpdatedAt = entity.UpdatedAt
            };
        }

        protected override async Task BeforeInsert(TicketComment entity,TicketCommentInsertRequest request)
        {
            var exists =
                await Context.Tickets.AnyAsync(x =>
                    x.Id == request.TicketId &&
                    !x.IsDeleted);

            if (!exists)
                throw new KeyNotFoundException(
                    "Ticket nije pronađen.");

            entity.CreatedAt = DateTime.UtcNow;
        }
    }
}
