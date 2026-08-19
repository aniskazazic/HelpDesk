using HelpDesk.Model;
using HelpDesk.Model.SearchObjects;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.BaseService.Interface
{
    public interface IService
    {
        public interface IService<TModel, TSearch> where TModel : class where TSearch : BaseSearchObject
        {
            Task<PagedResult<TModel>> GetAsync(TSearch search);
            Task<TModel?> GetByIdAsync(int id);
        }
    }
}
