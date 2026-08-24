using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Model.Models
{
    public class Users
    {
        public int Id { get; set; }

        public string FirstName { get; set; } = null!;

        public string LastName { get; set; } = null!;

        public string Email { get; set; } = null!;

        public string Username { get; set; } = null!;

        public string? PhoneNumber { get; set; }

        public DateTime? BirthDate { get; set; }

        public string? ProfilePicture { get; set; }
        public string Role { get; set; } = string.Empty;

        public bool IsActive { get; set; }

        public DateTime CreatedAt { get; set; }

        public List<string> Roles { get; set; } = new List<string>();
    }
}
