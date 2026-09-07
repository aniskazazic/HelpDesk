using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Constants
{
    public static class RoleNames
    {
        public const string Admin = "Admin";
        public const string Agent = "Agent";
        public const string User = "User";

        public const string AdminOrAgent = $"{Admin},{Agent}";
    }
}
