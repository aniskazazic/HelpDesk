using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Requests
{
    public class RoleInsertRequest
    {
        public string Name { get; set; } = null!;

        public string? Description { get; set; }
    }
}
