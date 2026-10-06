using HelpDesk.Model.Constants;
using HelpDesk.Model.Models;
using HelpDesk.Services.Interfaces;

namespace HelpDesk.API.Security
{
    public static class TicketAccess
    {
        public static bool CanAccess(this ICurrentUserService user, Tickets ticket)
        {
            if (user.IsInRole(RoleNames.Admin)) return true;

            var me = user.UserId;
            if (me == null) return false;

            if (ticket.CreatedById == me) return true;

            return user.IsInRole(RoleNames.Agent) && ticket.AssignedToId == me;
        }
    }
}