using FluentValidation;
using HelpDesk.Common.Services.CryptoService;
using HelpDesk.Messaging;
using HelpDesk.Model.Exceptions;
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
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Services
{
    public class UserService : 
        BaseCRUDService<
        Users,
        UserSearchObject,
        User,
        UserInsertRequest,UserUpdateRequest>,IUserService
    {
        private readonly ICryptoService _cryptoService;
        private readonly IValidator<UserPasswordChangeRequest> _passwordValidator;
        private readonly IMailPublisher _mailPublisher;

        public UserService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<UserInsertRequest> insertValidator,
            IValidator<UserUpdateRequest> updateValidator,
            IValidator<UserPasswordChangeRequest> passwordValidator,
            ICryptoService cryptoService,
            IMailPublisher mailPublisher
            )
            : base(
                context,
                mapper,
                insertValidator,
                updateValidator)
        {
            _passwordValidator = passwordValidator;
            _cryptoService = cryptoService;
            _mailPublisher = mailPublisher;
        }

        protected override async Task<IQueryable<User>> IncludeRelatedEntitiesAsync(
            UserSearchObject? search,
            IQueryable<User> query)
        {
            query = query
                .Include(x => x.UserRoles)
                .ThenInclude(x => x.Role);

            return await Task.FromResult(query);
        }

        protected override IQueryable<User> ApplyFilter(IQueryable<User> query,UserSearchObject? searchObject)
        {
            if (!string.IsNullOrWhiteSpace(
                    searchObject?.FirstName))
            {
                query = query.Where(x =>
                    x.FirstName.StartsWith(
                        searchObject.FirstName));
            }

            if (!string.IsNullOrWhiteSpace(
                    searchObject?.LastName))
            {
                query = query.Where(x =>
                    x.LastName.StartsWith(
                        searchObject.LastName));
            }

            if (!string.IsNullOrWhiteSpace(
                    searchObject?.Email))
            {
                query = query.Where(x =>
                    x.Email == searchObject.Email);
            }

            if (!string.IsNullOrWhiteSpace(
                    searchObject?.Username))
            {
                query = query.Where(x =>
                    x.Username == searchObject.Username);
            }

            if (searchObject?.RoleId.HasValue == true)
            {
                query = query.Where(x =>
                    x.UserRoles.Any(r =>
                        r.RoleId ==
                        searchObject.RoleId.Value));
            }

            if (searchObject?.IsActive.HasValue == true)
            {
                query = query.Where(x =>
                    x.IsActive ==
                    searchObject.IsActive.Value);
            }

            if (searchObject?.IsUserRoleIncluded == true)
            {
                query = query
                    .Include(x => x.UserRoles)
                    .ThenInclude(x => x.Role);
            }

            if (!string.IsNullOrWhiteSpace(
                    searchObject?.FTS))
            {
                query = query.Where(x =>
                    x.FirstName.Contains(searchObject.FTS) ||
                    x.LastName.Contains(searchObject.FTS) ||
                    x.Email.Contains(searchObject.FTS) ||
                    x.Username.Contains(searchObject.FTS));
            }

            return query;
        }

        protected override Users MapToResponse(User entity)
        {
            var model = Mapper.Map<Users>(entity);

            model.Roles = entity.UserRoles?
                .Where(x => x.Role != null)
                .Select(x => x.Role.Name)
                .ToList()
                ?? new List<string>();

            return model;
        }

        protected override async Task BeforeInsert(User entity,UserInsertRequest request)
        {
            if (await Context.Users.AnyAsync(
                    x => x.Email == request.Email))
            {
                throw new UserException(
                    $"Email '{request.Email}' je već u upotrebi.");
            }

            if (await Context.Users.AnyAsync(
                    x => x.Username == request.Username))
            {
                throw new UserException(
                    $"Korisničko ime '{request.Username}' je već u upotrebi.");
            }

            entity.PasswordSalt =
                _cryptoService.GenerateSalt();

            entity.PasswordHash =
                _cryptoService.GenerateHash(
                    request.Password,
                    entity.PasswordSalt);

            entity.IsActive = true;
        }

        protected override async Task BeforeUpdate(User entity, UserUpdateRequest request)
        {
            if (!string.IsNullOrWhiteSpace(request.Email) &&
                await Context.Users.AnyAsync(x =>
                    x.Email == request.Email && x.Id != entity.Id))
            {
                throw new UserException(
                    $"Email '{request.Email}' je već u upotrebi.");
            }

            if (!string.IsNullOrWhiteSpace(request.Username) &&
                await Context.Users.AnyAsync(x =>
                    x.Username == request.Username && x.Id != entity.Id))
            {
                throw new UserException(
                    $"Korisničko ime '{request.Username}' je već u upotrebi.");
            }

            // Prazan string = "obriši vrijednost".
            if (entity.ProfilePicture?.Length == 0)
                entity.ProfilePicture = null;

            if (entity.PhoneNumber?.Length == 0)
                entity.PhoneNumber = null;

            if (request.ClearBirthDate)
                entity.BirthDate = null;

            // Nova lozinka - novi salt i hash.
            if (!string.IsNullOrWhiteSpace(request.Password))
            {
                entity.PasswordSalt = _cryptoService.GenerateSalt();

                entity.PasswordHash = _cryptoService.GenerateHash(
                    request.Password,
                    entity.PasswordSalt);
            }
        }

        public override async Task<Users> CreateAsync(UserInsertRequest request)
        {
            var result =
                await base.CreateAsync(request);

            var user = await Context.Users
                .FirstOrDefaultAsync(
                    x => x.Username == request.Username);

            if (user == null)
                return result;

            var roleIds = request.RoleIds;

            if (roleIds == null || roleIds.Count == 0)
            {
                var defaultRole =
                    await Context.Roles
                        .FirstOrDefaultAsync(
                            x => x.Name == "User");

                if (defaultRole != null)
                {
                    roleIds = new List<int>
                {
                    defaultRole.Id
                };
                }
            }

            if (roleIds != null)
            {
                foreach (var roleId in roleIds.Distinct())
                {
                    if (!await Context.Roles.AnyAsync(
                            x => x.Id == roleId))
                        continue;

                    Context.UserRoles.Add(
                        new UserRole
                        {
                            UserId = user.Id,
                            RoleId = roleId
                        });
                }

                await Context.SaveChangesAsync();
            }

            await SendWelcomeMailAsync(user);

            return await GetWithRoleByIdAsync(user.Id)
                ?? result;
        }

        // Mail dobrodoslice ide u RabbitMQ red; ako RabbitMQ ne radi, registracija ipak uspjeva.
        private async Task SendWelcomeMailAsync(User user)
        {
            await _mailPublisher.TryPublishAsync(new MailRequest
            {
                Template = MailTemplate.Welcome,
                To = user.Email,
                ToName = $"{user.FirstName} {user.LastName}",
                Data = new Dictionary<string, string>
                {
                    ["FirstName"] = user.FirstName
                }
            });
        }

        public override async Task<Users?> UpdateAsync(int id,UserUpdateRequest request)
        {
            var result =
                await base.UpdateAsync(id, request);

            if (request.RoleIds != null)
            {
                await AssignRolesAsync(
                    id,
                    request.RoleIds);

                result =
                    await GetWithRoleByIdAsync(id);
            }

            return result;
        }

        public override async Task<bool> DeleteAsync(int id)
        {
            var user = await Context.Users
                .FirstOrDefaultAsync(x => x.Id == id);

            if (user == null)
                throw new KeyNotFoundException(
                    $"User with id {id} not found.");

            // Za Users koristimo deaktivaciju,
            // ne fizičko brisanje.
            user.IsActive = false;

            await Context.SaveChangesAsync();

            return true;
        }

        public async Task<UsersSensitiveResponse?> GetByUsernameAsync(string username)
        {
            var user = await Context.Users
                .AsNoTracking()
                .Include(x => x.UserRoles)
                .ThenInclude(x => x.Role)
                .FirstOrDefaultAsync(x =>
                    x.Username == username &&
                    x.IsActive);

            if (user == null)
                return null;

            return new UsersSensitiveResponse
            {
                Id = user.Id,
                FirstName = user.FirstName,
                LastName = user.LastName,
                Email = user.Email,
                Username = user.Username,
                PhoneNumber = user.PhoneNumber,
                BirthDate = user.BirthDate,
                ProfilePicture = user.ProfilePicture,
                IsActive = user.IsActive,
                CreatedAt = user.CreatedAt,

                Roles = user.UserRoles
                    .Where(x => x.Role != null)
                    .Select(x => x.Role.Name)
                    .ToList(),

                PasswordHash = user.PasswordHash,
                PasswordSalt = user.PasswordSalt
            };
        }

        public async Task<Users?> GetWithRoleByIdAsync(int id)
        {
            var user = await Context.Users
                .AsNoTracking()
                .Include(x => x.UserRoles)
                .ThenInclude(x => x.Role)
                .FirstOrDefaultAsync(x =>
                    x.Id == id);

            return user == null
                ? null
                : MapToResponse(user);
        }

        public async Task ChangePasswordAsync(UserPasswordChangeRequest request)
        {
            var validation =
                await _passwordValidator
                    .ValidateAsync(request);

            if (!validation.IsValid)
                throw new ValidationException(
                    validation.Errors);

            var user =
                await Context.Users
                    .FirstOrDefaultAsync(
                        x => x.Id == request.Id);

            if (user == null)
                throw new KeyNotFoundException(
                    "Korisnik nije pronađen.");

            if (!_cryptoService.Verify(
                    user.PasswordHash,
                    user.PasswordSalt,
                    request.Password))
            {
                throw new UserException(
                    "Pogrešna trenutna lozinka.");
            }

            user.PasswordSalt =
                _cryptoService.GenerateSalt();

            user.PasswordHash =
                _cryptoService.GenerateHash(
                    request.NewPassword,
                    user.PasswordSalt);

            await Context.SaveChangesAsync();

            await SendPasswordChangedMailAsync(user);
        }

        // Sigurnosno obavjestenje o promjeni lozinke; TryPublishAsync nikad ne baca izuzetak,
        // pa slanje maila ne moze srusiti promjenu lozinke.
        private async Task SendPasswordChangedMailAsync(User user)
        {
            await _mailPublisher.TryPublishAsync(new MailRequest
            {
                Template = MailTemplate.PasswordChanged,
                To = user.Email,
                ToName = $"{user.FirstName} {user.LastName}",
                Data = new Dictionary<string, string>
                {
                    ["FirstName"] = user.FirstName,
                    ["ChangedAt"] = DateTime.UtcNow.ToString("dd.MM.yyyy HH:mm", CultureInfo.InvariantCulture) + " (UTC)"
                }
            });
        }

        public async Task AssignRolesAsync(int userId, List<int> roleIds)
        {
            var user = await Context.Users
                .Include(x => x.UserRoles)
                .FirstOrDefaultAsync(
                    x => x.Id == userId);

            if (user == null)
                throw new KeyNotFoundException(
                    "Korisnik nije pronađen.");

            var validRoleIds =
                await Context.Roles
                    .Where(x => roleIds.Contains(x.Id))
                    .Select(x => x.Id)
                    .ToListAsync();

            Context.UserRoles.RemoveRange(
                user.UserRoles);

            foreach (var roleId in validRoleIds.Distinct())
            {
                Context.UserRoles.Add(
                    new UserRole
                    {
                        UserId = userId,
                        RoleId = roleId
                    });
            }

            await Context.SaveChangesAsync();
        }

        public override async Task<Users?> GetByIdAsync(int id)
        {
            return await GetWithRoleByIdAsync(id);
        }
    }
}
