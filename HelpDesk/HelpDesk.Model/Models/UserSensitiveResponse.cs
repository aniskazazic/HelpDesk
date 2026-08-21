using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Models
{
    public class UsersSensitiveResponse : Users
    {
        public string PasswordHash { get; set; } = null!;

        public string PasswordSalt { get; set; } = null!;
    }
}
