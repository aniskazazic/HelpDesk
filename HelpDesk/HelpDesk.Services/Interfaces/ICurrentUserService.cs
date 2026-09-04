namespace HelpDesk.Services.Interfaces
{
    /// <summary>
    /// Daje servisima pristup podacima o trenutno ulogovanom korisniku
    /// (izvučeno iz JWT claim-ova). Implementacija živi u HelpDesk.API
    /// jer zavisi od HttpContext-a.
    /// </summary>
    public interface ICurrentUserService
    {
        bool IsAuthenticated { get; }

        /// <summary>Id ulogovanog korisnika, ili null ako nije autentifikovan.</summary>
        int? UserId { get; }

        IReadOnlyList<string> Roles { get; }

        bool IsInRole(string role);

        /// <summary>Vraća UserId ili baca UnauthorizedAccessException ako korisnik nije autentifikovan.</summary>
        int RequireUserId();
    }
}
