using HelpDesk.Model.SearchObjects;
using HelpDesk.Services.Database;
using MapsterMapper;
using Microsoft.EntityFrameworkCore;
using System.Linq.Dynamic.Core;
using static HelpDesk.Services.BaseService.Interface.IService;

namespace HelpDesk.Services.BaseService.Implementation
{
    public abstract class BaseService<TModel, TSearch, TDbEntity>
        : IService<TModel, TSearch>
        where TSearch : BaseSearchObject
        where TDbEntity : class
        where TModel : class
    {
        protected readonly HelpDeskContext Context;
        protected readonly IMapper Mapper;

        public BaseService(
            HelpDeskContext context,
            IMapper mapper)
        {
            Context = context;
            Mapper = mapper;
        }

        public virtual async Task<Model.PagedResult<TModel>> GetAsync(
            TSearch search)
        {
            IQueryable<TDbEntity> query =
                Context.Set<TDbEntity>();

            query =
                ApplyFilter(query, search);

            query =
                await IncludeRelatedEntitiesAsync(
                    search,
                    query);

            int? totalCount = null;

            if (search.IncludeTotalCount ?? false)
            {
                totalCount =
                    await query.CountAsync();
            }

            if (!string.IsNullOrWhiteSpace(search.SortBy))
            {
                query =
                    query.OrderBy(search.SortBy);
            }

            var page =
                search.Page.GetValueOrDefault(1);

            var pageSize =
                search.PageSize.GetValueOrDefault(10);

            if (page < 1)
                page = 1;

            if (pageSize < 1)
                pageSize = 10;

            query =
                query.Skip((page - 1) * pageSize);

            query =
                query.Take(pageSize);

            var entities =
                await query.ToListAsync();

            var list =
                entities
                    .Select(MapToResponse)
                    .ToList();

            return new Model.PagedResult<TModel>
            {
                Items = list,
                TotalCount = totalCount
            };
        }

        protected virtual IQueryable<TDbEntity> ApplyFilter(
            IQueryable<TDbEntity> query,
            TSearch? search)
        {
            return query;
        }

        public virtual async Task<TModel?> GetByIdAsync(int id)
        {
            var entity =
                await Context.Set<TDbEntity>()
                    .FindAsync(id);

            if (entity == null)
                return null;

            return MapToResponse(entity);
        }

        protected virtual TModel MapToResponse(
            TDbEntity entity)
        {
            return Mapper.Map<TModel>(entity);
        }

        public virtual async Task<Model.PagedResult<TModel>> GetAllAsync(
            TSearch? search = null)
        {
            IQueryable<TDbEntity> query =
                Context.Set<TDbEntity>();

            query =
                ApplyFilter(query, search);

            query =
                await IncludeRelatedEntitiesAsync(
                    search,
                    query);

            int? totalCount = null;

            if (search?.IncludeTotalCount ?? false)
            {
                totalCount =
                    await query.CountAsync();
            }

            if (!string.IsNullOrWhiteSpace(search?.SortBy))
            {
                query =
                    query.OrderBy(search.SortBy);
            }

            if (search != null)
            {
                var page =
                    search.Page.GetValueOrDefault(1);

                var pageSize =
                    search.PageSize.GetValueOrDefault(10);

                if (page < 1)
                    page = 1;

                if (pageSize < 1)
                    pageSize = 10;

                query =
                    query.Skip((page - 1) * pageSize);

                query =
                    query.Take(pageSize);
            }

            var entities =
                await query.ToListAsync();

            var list =
                entities
                    .Select(MapToResponse)
                    .ToList();

            return new Model.PagedResult<TModel>
            {
                Items = list,
                TotalCount = totalCount
            };
        }

        protected virtual async Task<IQueryable<TDbEntity>>
            IncludeRelatedEntitiesAsync(
                TSearch? search,
                IQueryable<TDbEntity> query)
        {
            return await Task.FromResult(query);
        }
    }
}