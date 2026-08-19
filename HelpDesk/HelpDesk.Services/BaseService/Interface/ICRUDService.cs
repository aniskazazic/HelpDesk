using HelpDesk.Model.SearchObjects;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using static HelpDesk.Services.BaseService.Interface.IService;

namespace HelpDesk.Services.BaseService.Interface
{
    public interface ICRUDService
    {
        public interface ICRUDService<TModel, TSearch, TInsert, TUpdate> : IService<TModel, TSearch> where TModel : class where TSearch : BaseSearchObject where TInsert : class where TUpdate : class
        {
            Task<TModel> CreateAsync(TInsert request);
            Task<TModel?> UpdateAsync(int id, TUpdate request);
            Task<bool> DeleteAsync(int id);
        }
    }
}
