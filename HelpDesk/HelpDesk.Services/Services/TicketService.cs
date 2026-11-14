using FluentValidation;
using HelpDesk.Messaging;
using HelpDesk.Model.Models;
using HelpDesk.Model.Requests;
using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.BaseService.Implementation;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using MapsterMapper;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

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
        private readonly IMailPublisher _mailPublisher;
        private readonly ILogger<TicketService> _logger;

        public TicketService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<TicketInsertRequest> insertValidator,
            IValidator<TicketUpdateRequest> updateValidator,
            IValidator<TicketAssignRequest> assignValidator,
            IValidator<TicketStatusChangeRequest> statusValidator,
            ITicketHistoryService historyService,
            ICurrentUserService currentUser,
            IMailPublisher mailPublisher,
            ILogger<TicketService> logger)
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
            _mailPublisher = mailPublisher;
            _logger = logger;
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

                if (request.AssignedToId.HasValue)
                {
                    await SendTicketAssignedMailAsync(
                        ticket,
                        request.AssignedToId.Value);
                }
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

                await SendStatusChangedMailAsync(ticket, oldStatus);
            }

            return await GetByIdAsync(id);
        }

        // ------------------------------------------------------------------
        // Mailovi (idu u RabbitMQ red, mail servis ih salje). Greska pri slanju
        // nikad ne smije srusiti dodjelu tiketa ili promjenu statusa.
        // ------------------------------------------------------------------

        private sealed record UserContact(string Email, string FirstName, string FullName);

        private async Task<UserContact?> GetUserContactAsync(int userId)
        {
            return await Context.Users
                .AsNoTracking()
                .Where(x => x.Id == userId)
                .Select(x => new UserContact(
                    x.Email,
                    x.FirstName,
                    x.FirstName + " " + x.LastName))
                .FirstOrDefaultAsync();
        }

        private static string StatusLabel(byte status) => status switch
        {
            1 => "Otvoren",
            2 => "U obradi",
            3 => "Riješen",
            4 => "Zatvoren",
            _ => status.ToString()
        };

        private static string PriorityLabel(byte priority) => priority switch
        {
            1 => "Nizak",
            2 => "Normalan",
            3 => "Visok",
            4 => "Hitan",
            _ => priority.ToString()
        };

        // Agent dobija mail kad mu se dodijeli tiket (osim ako je tiket dodijelio sam sebi).
        private async Task SendTicketAssignedMailAsync(Ticket ticket, int agentId)
        {
            try
            {
                if (agentId == _currentUser.RequireUserId())
                    return;

                var agent = await GetUserContactAsync(agentId);
                if (agent == null || string.IsNullOrWhiteSpace(agent.Email))
                    return;

                var creator = await GetUserContactAsync(ticket.CreatedById);

                await _mailPublisher.TryPublishAsync(new MailRequest
                {
                    Template = MailTemplate.TicketAssigned,
                    To = agent.Email,
                    ToName = agent.FullName,
                    Data = new Dictionary<string, string>
                    {
                        ["FirstName"] = agent.FirstName,
                        ["TicketNumber"] = ticket.TicketNumber,
                        ["Title"] = ticket.Title,
                        ["Priority"] = PriorityLabel(ticket.Priority),
                        ["CreatedByName"] = creator?.FullName ?? string.Empty
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex,
                    "Priprema maila o dodjeli tiketa {TicketNumber} nije uspjela.",
                    ticket.TicketNumber);
            }
        }

        // Kreator tiketa dobija mail kad se promijeni status (osim ako je status promijenio sam).
        private async Task SendStatusChangedMailAsync(Ticket ticket, byte oldStatus)
        {
            try
            {
                if (ticket.CreatedById == _currentUser.RequireUserId())
                    return;

                var creator = await GetUserContactAsync(ticket.CreatedById);
                if (creator == null || string.IsNullOrWhiteSpace(creator.Email))
                    return;

                await _mailPublisher.TryPublishAsync(new MailRequest
                {
                    Template = MailTemplate.TicketStatusChanged,
                    To = creator.Email,
                    ToName = creator.FullName,
                    Data = new Dictionary<string, string>
                    {
                        ["FirstName"] = creator.FirstName,
                        ["TicketNumber"] = ticket.TicketNumber,
                        ["Title"] = ticket.Title,
                        ["OldStatus"] = StatusLabel(oldStatus),
                        ["NewStatus"] = StatusLabel(ticket.Status)
                    }
                });
            }
            catch (Exception ex)
            {
                _logger.LogError(ex,
                    "Priprema maila o promjeni statusa tiketa {TicketNumber} nije uspjela.",
                    ticket.TicketNumber);
            }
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