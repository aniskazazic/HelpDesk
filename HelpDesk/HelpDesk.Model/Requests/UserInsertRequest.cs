using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Requests
{
    public class UserInsertRequest
    {
        public string FirstName { get; set; } = null!;

        public string LastName { get; set; } = null!;

        public string Email { get; set; } = null!;

        public string Username { get; set; } = null!;

        public string Password { get; set; } = null!;

        public string PasswordConfirmation { get; set; } = null!;

        public string? PhoneNumber { get; set; }

        public DateTime? BirthDate { get; set; }

        public string? ProfilePicture { get; set; }

        public List<int>? RoleIds { get; set; }
    }
}
