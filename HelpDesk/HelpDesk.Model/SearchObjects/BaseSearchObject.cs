using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.SearchObjects
{
    public class BaseSearchObject
    {
            public string? FTS { get; set; }
            public int? Page { get; set; } = 1;

            public int? PageSize { get; set; } = 10;

            public bool? IncludeTotalCount { get; set; } = true;
            public string? SortBy { get; set; }
        }
}
