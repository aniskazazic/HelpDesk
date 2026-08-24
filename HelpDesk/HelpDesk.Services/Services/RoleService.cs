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
    public class RoleService
     : BaseCRUDService<
         Roles,
         RoleSearchObject,
         Role,
         RoleInsertRequest,
         RoleUpdateRequest>, IRoleService
    {
        public RoleService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<RoleInsertRequest> insertValidator,
            IValidator<RoleUpdateRequest> updateValidator)
            : base(
                context,
                mapper,
                insertValidator,
                updateValidator)
        {
        }

        protected override IQueryable<Role> ApplyFilter(IQueryable<Role> query,RoleSearchObject? searchObject)
        {
            if (!string.IsNullOrWhiteSpace(
                    searchObject?.Name))
            {
                query = query.Where(x =>
                    x.Name.Contains(searchObject.Name));
            }

            if (!string.IsNullOrWhiteSpace(
                    searchObject?.FTS))
            {
                query = query.Where(x =>
                    x.Name.Contains(searchObject.FTS) ||
                    (x.Description != null &&
                     x.Description.Contains(searchObject.FTS)));
            }

            return query;
        }

        protected override async Task BeforeInsert( Role entity,RoleInsertRequest request)
        {
            if (await Context.Roles.AnyAsync(
                    x => x.Name == request.Name))
            {
                throw new InvalidOperationException(
                    $"Rola '{request.Name}' već postoji.");
            }
        }

        protected override async Task BeforeUpdate(Role entity,RoleUpdateRequest request)
        {
            if (!string.IsNullOrWhiteSpace(request.Name) &&
                await Context.Roles.AnyAsync(
                    x => x.Name == request.Name &&
                         x.Id != entity.Id))
            {
                throw new InvalidOperationException(
                    $"Rola '{request.Name}' već postoji.");
            }
        }

        protected override async Task BeforeDelete(Role entity)
        {
            var hasUsers =
                await Context.UserRoles
                    .AnyAsync(x =>
                        x.RoleId == entity.Id);

            if (hasUsers)
            {
                throw new InvalidOperationException(
                    "Rola se ne može obrisati jer je dodijeljena korisnicima.");
            }
        }
    }
}
