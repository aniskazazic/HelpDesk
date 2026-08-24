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
    public class CategoryService
    : BaseCRUDService<
        Categories,
        CategorySearchObject,
        Category,
        CategoryInsertRequest,
        CategoryUpdateRequest>,
      ICategoryService
    {
        public CategoryService(
            HelpDeskContext context,
            IMapper mapper,
            IValidator<CategoryInsertRequest> insertValidator,
            IValidator<CategoryUpdateRequest> updateValidator)
            : base(
                context,
                mapper,
                insertValidator,
                updateValidator)
        {

        }

        protected override IQueryable<Category> ApplyFilter(IQueryable<Category> query,CategorySearchObject? searchObject)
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

        protected override async Task BeforeInsert(Category entity,CategoryInsertRequest request)
        {
            if (await Context.Categories.AnyAsync(
                    x => x.Name == request.Name))
            {
                throw new InvalidOperationException(
                    $"Kategorija '{request.Name}' već postoji.");
            }
        }

        protected override async Task BeforeUpdate( Category entity,CategoryUpdateRequest request)
        {
            if (!string.IsNullOrWhiteSpace(request.Name) &&
                await Context.Categories.AnyAsync(
                    x => x.Name == request.Name &&
                         x.Id != entity.Id))
            {
                throw new InvalidOperationException(
                    $"Kategorija '{request.Name}' već postoji.");
            }
        }

        protected override async Task BeforeDelete(Category entity)
        {
            var used =
                await Context.Tickets
                    .AnyAsync(x =>
                        x.CategoryId == entity.Id);

            if (used)
            {
                throw new InvalidOperationException(
                    "Kategorija se ne može obrisati jer se koristi na ticketima.");
            }
        }
    }
}
