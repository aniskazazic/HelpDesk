using FluentValidation;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.BaseService.Implementation;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using MapsterMapper;
using Microsoft.EntityFrameworkCore;

namespace HelpDesk.Services.Services
{
    public class TicketService
        : BaseCRUDService<
            Tickets,
            TicketSearchObject,
            Ticket,
            TicketInsertRequest,
            TicketUpdateRequest>,
          ITicketService
    {
        private readonly ITicketHistoryService _historyService;
        private readonly ICurrentUserService _currentUser;
        private readonly IValidator<TicketAssignRequest> _assignValidator;
        private readonly IValidator<TicketStatusChangeRequest> _statusValidator;

        public TicketService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<TicketInsertRequest> insertValidator,
            IValidator<TicketUpdateRequest> updateValidator,
            IValidator<TicketAssignRequest> assignValidator,
            IValidator<TicketStatusChangeRequest> statusValidator,
            ITicketHistoryService historyService,
            ICurrentUserService currentUser)
            : base(
                context,
                mapper,
                insertValidator,
                updateValidator)
        {
            _assignValidator = assignValidator;
            _statusValidator = statusValidator;
            _historyService = historyService;
            _currentUser = currentUser;
        }

        protected override IQueryable<Ticket> ApplyFilter(
            IQueryable<Ticket> query,
            TicketSearchObject? searchObject)
        {
            query = query
                .Include(x => x.Category)
                .Include(x => x.CreatedBy)
                .Include(x => x.AssignedTo);

            query = query.Where(x => !x.IsDeleted);

            if (!string.IsNullOrWhiteSpace(searchObject?.TicketNumber))
            {
                query = query.Where(x =>
                    x.TicketNumber == searchObject.TicketNumber);
            }

            if (!string.IsNullOrWhiteSpace(searchObject?.Title))
            {
                query = query.Where(x =>
                    x.Title.Contains(searchObject.Title));
            }

            if (searchObject?.Status.HasValue == true)
            {
                query = query.Where(x =>
                    x.Status == searchObject.Status.Value);
            }

            if (searchObject?.Priority.HasValue == true)
            {
                query = query.Where(x =>
                    x.Priority == searchObject.Priority.Value);
            }

            if (searchObject?.CategoryId.HasValue == true)
            {
                query = query.Where(x =>
                    x.CategoryId == searchObject.CategoryId.Value);
            }

            if (searchObject?.CreatedById.HasValue == true)
            {
                query = query.Where(x =>
                    x.CreatedById == searchObject.CreatedById.Value);
            }

            if (searchObject?.AssignedToId.HasValue == true)
            {
                query = query.Where(x =>
                    x.AssignedToId == searchObject.AssignedToId.Value);
            }

            if (searchObject?.UnassignedOnly == true)
            {
                query = query.Where(x =>
                    x.AssignedToId == null);
            }

            if (searchObject?.CreatedFrom.HasValue == true)
            {
                query = query.Where(x =>
                    x.CreatedAt >= searchObject.CreatedFrom.Value);
            }

            if (searchObject?.CreatedTo.HasValue == true)
            {
                query = query.Where(x =>
                    x.CreatedAt <= searchObject.CreatedTo.Value);
            }

            if (!string.IsNullOrWhiteSpace(searchObject?.FTS))
            {
                query = query.Where(x =>
                    x.TicketNumber.Contains(searchObject.FTS) ||
                    x.Title.Contains(searchObject.FTS) ||
                    x.Description.Contains(searchObject.FTS));
            }

            return query;
        }

        public async override Task<Tickets> CreateAsync(TicketInsertRequest request)
        {
              var result = await base.CreateAsync(request);

                await _historyService.AddAsync(
                    result.Id,
                    _currentUser.RequireUserId(),
                    "Created",
                    null,
                    result.TicketNumber);

                return result;
        }

        public override async Task<Tickets?> GetByIdAsync(int id)
        {
            var entity = await Context.Tickets
                .AsNoTracking()
                .Include(x => x.Category)
                .Include(x => x.CreatedBy)
                .Include(x => x.AssignedTo)
                .FirstOrDefaultAsync(x =>
                    x.Id == id &&
                    !x.IsDeleted);

            if (entity == null)
                return null;

            return MapToResponse(entity);
        }

        protected override Tickets MapToResponse(Ticket entity)
        {
            return new Tickets
            {
                Id = entity.Id,
                TicketNumber = entity.TicketNumber,
                Title = entity.Title,
                Description = entity.Description,
                Status = entity.Status,
                Priority = entity.Priority,

                CategoryId = entity.CategoryId,
                CategoryName = entity.Category?.Name,

                CreatedById = entity.CreatedById,
                CreatedByName = entity.CreatedBy == null
                    ? null
                    : $"{entity.CreatedBy.FirstName} {entity.CreatedBy.LastName}",

                AssignedToId = entity.AssignedToId,
                AssignedToName = entity.AssignedTo == null
                    ? null
                    : $"{entity.AssignedTo.FirstName} {entity.AssignedTo.LastName}",

                CreatedAt = entity.CreatedAt,
                UpdatedAt = entity.UpdatedAt,
                ResolvedAt = entity.ResolvedAt,
                ClosedAt = entity.ClosedAt
            };
        }

        protected override async Task BeforeInsert(
            Ticket entity,
            TicketInsertRequest request)
        {
            entity.CreatedById = _currentUser.RequireUserId();
            entity.Status = 1;
            entity.IsDeleted = false;

            entity.TicketNumber =
                await GenerateTicketNumberAsync();

            if (!await Context.Categories.AnyAsync(
                    x => x.Id == request.CategoryId))
            {
                throw new KeyNotFoundException(
                    "Kategorija nije pronađena.");
            }
        }

        private async Task<string> GenerateTicketNumberAsync()
        {
            var year = DateTime.UtcNow.Year;

            var count = await Context.Tickets
                .CountAsync(x =>
                    x.CreatedAt.Year == year);

            string ticketNumber;

            do
            {
                count++;

                ticketNumber =
                    $"HD-{year}-{count:D6}";
            }
            while (await Context.Tickets.AnyAsync(
                       x => x.TicketNumber == ticketNumber));

            return ticketNumber;
        }

        protected override async Task BeforeUpdate(
            Ticket entity,
            TicketUpdateRequest request)
        {
            if (request.CategoryId.HasValue &&
                !await Context.Categories.AnyAsync(
                    x => x.Id == request.CategoryId.Value))
            {
                throw new KeyNotFoundException(
                    "Kategorija nije pronađena.");
            }
        }

        public async Task<Tickets?> AssignAsync(
            int id,
            TicketAssignRequest request)
        {
            var validation =
                await _assignValidator.ValidateAsync(request);

            if (!validation.IsValid)
            {
                throw new ValidationException(
                    validation.Errors);
            }

            var ticket = await Context.Tickets
                .FirstOrDefaultAsync(x =>
                    x.Id == id &&
                    !x.IsDeleted);

            if (ticket == null)
                return null;

            if (request.AssignedToId.HasValue)
            {
                var userExists =
                    await Context.Users.AnyAsync(x =>
                        x.Id == request.AssignedToId.Value &&
                        x.IsActive);

                if (!userExists)
                {
                    throw new KeyNotFoundException(
                        "Agent nije pronađen ili nije aktivan.");
                }
            }

            var oldAssignedToId = ticket.AssignedToId;

            ticket.AssignedToId = request.AssignedToId;
            ticket.UpdatedAt = DateTime.UtcNow;

            await Context.SaveChangesAsync();

            if (oldAssignedToId != request.AssignedToId)
            {
                await _historyService.AddAsync(
                    ticket.Id,
                    _currentUser.RequireUserId(),
                    "Assigned",
                    await GetUserFullNameAsync(oldAssignedToId),
                    await GetUserFullNameAsync(request.AssignedToId));
            }

            return await GetByIdAsync(id);
        }

        private async Task<string?> GetUserFullNameAsync(int? userId)
        {
            if (!userId.HasValue) return null;

            return await Context.Users
                .Where(x => x.Id == userId.Value)
                .Select(x => x.FirstName + " " + x.LastName)
                .FirstOrDefaultAsync();
        }

        public async Task<Tickets?> ChangeStatusAsync(
            int id,
            TicketStatusChangeRequest request)
        {
            var validation =
                await _statusValidator.ValidateAsync(request);

            if (!validation.IsValid)
            {
                throw new ValidationException(
                    validation.Errors);
            }

            var ticket = await Context.Tickets
                .FirstOrDefaultAsync(x =>
                    x.Id == id &&
                    !x.IsDeleted);

            if (ticket == null)
                return null;

            if (ticket.Status == 4 &&
                request.Status != 4)
            {
                throw new InvalidOperationException(
                    "Closed ticket se ne može direktno vratiti u drugi status.");
            }

            var oldStatus =
                ticket.Status;

            ticket.Status =
                request.Status;

            ticket.UpdatedAt =
                DateTime.UtcNow;

            if (request.Status == 3)
            {
                ticket.ResolvedAt =
                    DateTime.UtcNow;
            }

            if (request.Status == 4)
            {
                ticket.ClosedAt =
                    DateTime.UtcNow;
            }

            await Context.SaveChangesAsync();

            if (oldStatus != request.Status)
            {
                await _historyService.AddAsync(
                    ticket.Id,
                    _currentUser.RequireUserId(),
                    "StatusChanged",
                    oldStatus.ToString(),
                    request.Status.ToString());
            }

            return await GetByIdAsync(id);
        }

        public async Task<TicketStatistics> GetStatisticsAsync()
        {
            var tickets = Context.Tickets
                .AsNoTracking()
                .Where(x => !x.IsDeleted);

            var totalTickets =
                await tickets.CountAsync();

            var byStatus =
                await tickets
                    .GroupBy(x => x.Status)
                    .Select(g => new
                    {
                        Status = g.Key,
                        Count = g.Count()
                    })
                    .ToDictionaryAsync(
                        x => x.Status,
                        x => x.Count);

            var byPriority =
                await tickets
                    .GroupBy(x => x.Priority)
                    .Select(g => new
                    {
                        Priority = g.Key,
                        Count = g.Count()
                    })
                    .ToDictionaryAsync(
                        x => x.Priority,
                        x => x.Count);

            return new TicketStatistics
            {
                TotalTickets = totalTickets,
                TicketsByStatus = byStatus,
                TicketsByPriority = byPriority
            };
        }

        public override async Task<bool> DeleteAsync(int id)
        {
            var ticket = await Context.Tickets
                .FirstOrDefaultAsync(x =>
                    x.Id == id &&
                    !x.IsDeleted);

            if (ticket == null)
            {
                throw new KeyNotFoundException(
                    $"Ticket sa ID {id} nije pronađen.");
            }

            ticket.IsDeleted = true;
            ticket.UpdatedAt = DateTime.UtcNow;

            await Context.SaveChangesAsync();

            return true;
        }
    }
}