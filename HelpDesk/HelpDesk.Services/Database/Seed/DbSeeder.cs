using HelpDesk.Common.Services.CryptoService;
using HelpDesk.Model.Constants;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace HelpDesk.Services.Database.Seed;

/// <summary>
/// Ubacuje testne podatke (role, kategorije, korisnike, tikete sa komentarima i historijom).
/// Idempotentan je: role/kategorije/korisnici se dodaju samo ako ne postoje (po imenu/username-u),
/// a tiketi samo ako je tabela Tickets prazna. Moze se bezbjedno pokretati pri svakom startu.
/// </summary>
public class DbSeeder
{
    private readonly HelpDeskContext _context;
    private readonly ICryptoService _crypto;
    private readonly ILogger<DbSeeder> _logger;

    public DbSeeder(HelpDeskContext context, ICryptoService crypto, ILogger<DbSeeder> logger)
    {
        _context = context;
        _crypto = crypto;
        _logger = logger;
    }

    // ---------------------------------------------------------------- podaci

    private static readonly (string Name, string Description)[] RoleSeeds =
    {
        // redoslijed je bitan: prazna tabela daje Id 1 = User, 2 = Admin, 3 = Agent
        (RoleNames.User, "Korisnik koji prijavljuje tikete."),
        (RoleNames.Admin, "Administrator sistema."),
        (RoleNames.Agent, "Agent podrške koji rješava tikete.")
    };

    private static readonly (string Name, string Description)[] CategorySeeds =
    {
        ("Hardver", "Problemi sa računarima, monitorima i periferijama."),
        ("Softver", "Instalacija, licence i greške u aplikacijama."),
        ("Mreža", "Internet, VPN, Wi-Fi i mrežni resursi."),
        ("Nalog i pristup", "Korisnički nalozi, lozinke i prava pristupa."),
        ("Email", "Problemi sa email sandučetom i kalendarom."),
        ("Štampači", "Štampanje i skeniranje."),
        ("Ostalo", "Sve što ne spada u ostale kategorije.")
    };

    private sealed record SeedUser(
        string Username, string FirstName, string LastName, string Email,
        string Phone, DateTime BirthDate, string[] Roles);

    private static readonly SeedUser[] UserSeeds =
    {
        new("admin",  "Admir",  "Hadžić",  "admin@helpdesk.local",  "+387 61 100 100", new DateTime(1985, 3, 14), new[] { RoleNames.Admin }),
        new("agent1", "Emir",   "Kovač",   "agent1@helpdesk.local", "+387 61 200 201", new DateTime(1991, 7, 2),  new[] { RoleNames.Agent }),
        new("agent2", "Lejla",  "Begić",   "agent2@helpdesk.local", "+387 61 200 202", new DateTime(1993, 11, 23), new[] { RoleNames.Agent }),
        new("user1",  "Marko",  "Ivić",    "user1@helpdesk.local",  "+387 62 300 301", new DateTime(1995, 1, 9),  new[] { RoleNames.User }),
        new("user2",  "Sara",   "Delić",   "user2@helpdesk.local",  "+387 62 300 302", new DateTime(1998, 5, 30), new[] { RoleNames.User }),
        new("user3",  "Tarik",  "Mujić",   "user3@helpdesk.local",  "+387 62 300 303", new DateTime(1989, 9, 17), new[] { RoleNames.User })
    };

    // Status: 1 Open, 2 InProgress, 3 Resolved, 4 Closed | Priority: 1 Low, 2 Normal, 3 High, 4 Urgent
    // Age = koliko je tiket star; svi dogadjaji (dodjela, statusi) rasporedjuju se unutar tog perioda.
    private sealed record SeedTicket(
        string Title, string Description, string Category, byte Priority, byte Status,
        string CreatedBy, string? AssignedTo, TimeSpan Age,
        (string Author, string Text, double Fraction)[] Comments);

    private static readonly SeedTicket[] TicketSeeds =
    {
        new("Laptop se ne uključuje",
            "Službeni laptop se jutros nije htio upaliti. Dioda svijetli par sekundi pa se ugasi.",
            "Hardver", 3, 2, "user1", "agent1", TimeSpan.FromDays(9),
            new[]
            {
                ("agent1", "Preuzeo sam tiket. Probajte drugi punjač i javite mi rezultat.", 0.2),
                ("user1", "Sa drugim punjačem je isto, dioda samo kratko zasvijetli.", 0.4),
                ("agent1", "Ok, laptop treba donijeti u IT sobu na dijagnostiku.", 0.6)
            }),

        new("Ne mogu se spojiti na VPN",
            "Od jutros mi VPN klijent javlja grešku pri autentifikaciji, a lozinka je ispravna.",
            "Mreža", 3, 1, "user2", null, TimeSpan.FromDays(1),
            Array.Empty<(string, string, double)>()),

        new("Zahtjev za instalaciju Visual Studio Code",
            "Potrebna mi je instalacija VS Code-a za rad na internim skriptama.",
            "Softver", 1, 4, "user3", "agent2", TimeSpan.FromDays(25),
            new[]
            {
                ("agent2", "Instalirano na vašem računaru, molim provjerite da sve radi.", 0.4),
                ("user3", "Radi, hvala!", 0.6)
            }),

        new("Štampač na drugom spratu ne štampa",
            "Poslani dokumenti ostaju u redu čekanja, a štampač pokazuje grešku o papiru iako je pun.",
            "Štampači", 2, 3, "user1", "agent1", TimeSpan.FromDays(6),
            new[]
            {
                ("agent1", "Očišćen je senzor papira i restartovan red za štampu. Probajte ponovo.", 0.5)
            }),

        new("Resetovanje lozinke za email",
            "Zaboravio sam lozinku za službeni email i ne mogu se prijaviti.",
            "Email", 2, 4, "user2", "agent1", TimeSpan.FromDays(18),
            new[]
            {
                ("agent1", "Lozinka je resetovana, privremenu ste dobili telefonom.", 0.3),
                ("user2", "Prijava radi, hvala.", 0.5)
            }),

        new("Server aplikacije je nedostupan",
            "Interna aplikacija za narudžbe vraća grešku 503 već sat vremena. Cijeli tim ne može raditi.",
            "Mreža", 4, 2, "user3", "agent2", TimeSpan.FromDays(2),
            new[]
            {
                ("agent2", "Provjeravam servis na serveru, javljam čim saznam uzrok.", 0.1),
                ("agent2", "Servis je pao zbog punog diska, čistim logove.", 0.3),
                ("user3", "Hvala, javite kad bude gotovo.", 0.35)
            }),

        new("Monitor treperi",
            "Drugi monitor na radnom mjestu treperi svakih par minuta, ponekad i potpuno ugasi sliku.",
            "Hardver", 2, 1, "user1", null, TimeSpan.FromDays(3),
            Array.Empty<(string, string, double)>()),

        new("Pristup dijeljenom folderu Finansije",
            "Preuzeo sam novi projekat i potreban mi je pristup folderu Finansije na mrežnom disku.",
            "Nalog i pristup", 2, 2, "user2", "agent2", TimeSpan.FromDays(5),
            new[]
            {
                ("agent2", "Čekam odobrenje voditelja odjela, pa postavljam prava.", 0.3)
            }),

        new("Spor internet u kancelariji",
            "Internet je kroz cijelo prijepodne vrlo spor, stranice se otvaraju po minut.",
            "Mreža", 2, 3, "user3", "agent1", TimeSpan.FromDays(12),
            new[]
            {
                ("agent1", "Pronađen je neispravan switch na spratu, zamijenjen je novim.", 0.5),
                ("user3", "Sada je sve normalno.", 0.6)
            }),

        new("Outlook ne sinhronizuje kalendar",
            "Pozivi na sastanke se ne pojavljuju u kalendaru na telefonu, na računaru su vidljivi.",
            "Email", 2, 1, "user1", null, TimeSpan.FromHours(5),
            Array.Empty<(string, string, double)>()),

        new("Instalacija Office paketa",
            "Na novom računaru nije instaliran Office paket.",
            "Softver", 1, 4, "user2", "agent1", TimeSpan.FromDays(30),
            new[]
            {
                ("agent1", "Office je instaliran i aktiviran.", 0.4)
            }),

        new("Miš i tastatura ne rade",
            "Bežični miš i tastatura su prestali reagovati nakon ažuriranja sistema.",
            "Hardver", 1, 3, "user3", "agent2", TimeSpan.FromDays(4),
            new[]
            {
                ("agent2", "Reinstaliran je drajver za USB prijemnik, sada rade.", 0.5)
            }),

        new("Sumnjiv email, moguć phishing",
            "Dobio sam email koji izgleda kao poruka banke sa linkom za potvrdu naloga. Nisam kliknuo.",
            "Ostalo", 4, 2, "user2", "agent1", TimeSpan.FromDays(1),
            new[]
            {
                ("agent1", "Hvala što ste prijavili. Poruka je blokirana za sve primaoce, provjeravam da li je neko kliknuo link.", 0.2)
            }),

        new("Novi zaposleni treba nalog i opremu",
            "Od ponedjeljka dolazi novi kolega. Potrebni su mu korisnički nalog, email i radna stanica.",
            "Nalog i pristup", 3, 1, "user1", null, TimeSpan.FromDays(2),
            Array.Empty<(string, string, double)>())
    };

    // ---------------------------------------------------------------- seed

    public async Task SeedAsync(string defaultPassword, CancellationToken ct = default)
    {
        var roles = await SeedRolesAsync(ct);
        await SeedCategoriesAsync(ct);
        var users = await SeedUsersAsync(roles, defaultPassword, ct);
        await SeedTicketsAsync(users, ct);
    }

    private async Task<Dictionary<string, int>> SeedRolesAsync(CancellationToken ct)
    {
        foreach (var (name, description) in RoleSeeds)
        {
            if (await _context.Roles.AnyAsync(r => r.Name == name, ct))
                continue;

            // jedan po jedan, da identity daje Id-jeve po redoslijedu iz RoleSeeds
            _context.Roles.Add(new Role { Name = name, Description = description });
            await _context.SaveChangesAsync(ct);
            _logger.LogInformation("Seed: dodana rola {Role}", name);
        }

        return await _context.Roles.ToDictionaryAsync(r => r.Name, r => r.Id, ct);
    }

    private async Task SeedCategoriesAsync(CancellationToken ct)
    {
        var added = 0;

        foreach (var (name, description) in CategorySeeds)
        {
            if (await _context.Categories.AnyAsync(c => c.Name == name, ct))
                continue;

            _context.Categories.Add(new Category { Name = name, Description = description });
            added++;
        }

        if (added > 0)
        {
            await _context.SaveChangesAsync(ct);
            _logger.LogInformation("Seed: dodano {Count} kategorija", added);
        }
    }

    private async Task<Dictionary<string, User>> SeedUsersAsync(
        Dictionary<string, int> roles, string defaultPassword, CancellationToken ct)
    {
        var added = 0;
        var now = DateTime.UtcNow;

        foreach (var seed in UserSeeds)
        {
            if (await _context.Users.AnyAsync(u => u.Username == seed.Username, ct))
                continue;

            var salt = _crypto.GenerateSalt();

            var user = new User
            {
                FirstName = seed.FirstName,
                LastName = seed.LastName,
                Email = seed.Email,
                Username = seed.Username,
                PasswordSalt = salt,
                PasswordHash = _crypto.GenerateHash(defaultPassword, salt),
                PhoneNumber = seed.Phone,
                BirthDate = seed.BirthDate,
                IsActive = true,
                CreatedAt = now.AddDays(-60)
            };

            foreach (var roleName in seed.Roles)
            {
                user.UserRoles.Add(new UserRole { RoleId = roles[roleName] });
            }

            _context.Users.Add(user);
            added++;
        }

        if (added > 0)
        {
            await _context.SaveChangesAsync(ct);
            _logger.LogInformation("Seed: dodano {Count} korisnika", added);
        }

        var usernames = UserSeeds.Select(u => u.Username).ToList();

        return await _context.Users
            .Where(u => usernames.Contains(u.Username))
            .ToDictionaryAsync(u => u.Username, ct);
    }

    private async Task SeedTicketsAsync(Dictionary<string, User> users, CancellationToken ct)
    {
        if (await _context.Tickets.AnyAsync(ct))
        {
            _logger.LogInformation("Seed: tiketi već postoje, preskačem.");
            return;
        }

        var categories = await _context.Categories.ToDictionaryAsync(c => c.Name, c => c.Id, ct);
        var admin = users["admin"];
        var now = DateTime.UtcNow;
        var perYear = new Dictionary<int, int>();

        foreach (var seed in TicketSeeds)
        {
            var creator = users[seed.CreatedBy];
            var agent = seed.AssignedTo == null ? null : users[seed.AssignedTo];
            var created = now - seed.Age;

            perYear.TryGetValue(created.Year, out var counter);
            perYear[created.Year] = ++counter;

            var ticket = new Ticket
            {
                TicketNumber = $"HD-{created.Year}-{counter:D6}",
                Title = seed.Title,
                Description = seed.Description,
                Status = seed.Status,
                Priority = seed.Priority,
                CategoryId = categories[seed.Category],
                CreatedById = creator.Id,
                AssignedToId = agent?.Id,
                CreatedAt = created,
                UpdatedAt = seed.Status > 1 ? At(created, seed.Age, 0.5) : null,
                ResolvedAt = seed.Status >= 3 ? At(created, seed.Age, 0.5) : null,
                ClosedAt = seed.Status == 4 ? At(created, seed.Age, 0.8) : null,
                IsDeleted = false
            };

            _context.Tickets.Add(ticket);

            // Historija isto kao u TicketService: Created (NewValue = broj tiketa),
            // Assigned (NewValue = puno ime agenta), StatusChanged (stari/novi status kao "1".."4")
            AddHistory(ticket, creator.Id, "Created", null, ticket.TicketNumber, created);

            if (agent != null)
            {
                AddHistory(ticket, admin.Id, "Assigned", null,
                    $"{agent.FirstName} {agent.LastName}", At(created, seed.Age, 0.05));
            }

            for (var step = 2; step <= seed.Status; step++)
            {
                var fraction = step switch { 2 => 0.15, 3 => 0.5, _ => 0.8 };

                AddHistory(ticket, agent!.Id, "StatusChanged",
                    (step - 1).ToString(), step.ToString(), At(created, seed.Age, fraction));
            }

            foreach (var (author, text, fraction) in seed.Comments)
            {
                _context.TicketComments.Add(new TicketComment
                {
                    Ticket = ticket,
                    UserId = users[author].Id,
                    Content = text,
                    CreatedAt = At(created, seed.Age, fraction)
                });
            }
        }

        await _context.SaveChangesAsync(ct);
        _logger.LogInformation("Seed: dodano {Count} tiketa", TicketSeeds.Length);
    }

    private void AddHistory(Ticket ticket, int changedById, string action,
        string? oldValue, string? newValue, DateTime at)
    {
        _context.TicketHistories.Add(new TicketHistory
        {
            Ticket = ticket,
            ChangedById = changedById,
            Action = action,
            OldValue = oldValue,
            NewValue = newValue,
            CreatedAt = at
        });
    }

    private static DateTime At(DateTime start, TimeSpan age, double fraction) =>
        start + TimeSpan.FromTicks((long)(age.Ticks * fraction));
}
