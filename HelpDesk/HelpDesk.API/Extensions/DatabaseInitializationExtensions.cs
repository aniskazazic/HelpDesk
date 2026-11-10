using HelpDesk.Services.Database;
using HelpDesk.Services.Database.Seed;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace HelpDesk.API.Extensions;

public static class DatabaseInitializationExtensions
{
    /// <summary>
    /// Pri startu (po konfiguraciji) primijeni migracije i ubaci seed podatke.
    ///   Database:AutoMigrate = true  -> db.Database.MigrateAsync()
    ///   Seed:Enabled         = true  -> DbSeeder (zahtijeva Seed:DefaultPassword)
    /// Kada se SQL Server tek podiže, pokušaj se ponavlja (max 10 puta, svakih 5 s).
    /// </summary>
    public static async Task InitializeDatabaseAsync(this WebApplication app)
    {
        var autoMigrate = app.Configuration.GetValue<bool>("Database:AutoMigrate");
        var seedEnabled = app.Configuration.GetValue<bool>("Seed:Enabled");

        if (!autoMigrate && !seedEnabled)
            return;

        using var scope = app.Services.CreateScope();
        var logger = scope.ServiceProvider
            .GetRequiredService<ILoggerFactory>()
            .CreateLogger("DatabaseInitializer");

        var db = scope.ServiceProvider.GetRequiredService<HelpDeskContext>();

        const int maxAttempts = 10;

        for (var attempt = 1; ; attempt++)
        {
            try
            {
                if (autoMigrate)
                {
                    logger.LogInformation("Primjena migracija...");
                    await db.Database.MigrateAsync();
                }

                if (seedEnabled)
                {
                    var password = app.Configuration["Seed:DefaultPassword"];

                    if (string.IsNullOrWhiteSpace(password))
                    {
                        logger.LogWarning(
                            "Seed:Enabled je true, ali Seed:DefaultPassword nije postavljen. Seed je preskočen.");
                    }
                    else
                    {
                        await scope.ServiceProvider.GetRequiredService<DbSeeder>().SeedAsync(password);
                    }
                }

                logger.LogInformation("Inicijalizacija baze završena.");
                return;
            }
            catch (SqlException ex) when (attempt < maxAttempts)
            {
                logger.LogWarning(
                    "Baza još nije spremna (pokušaj {Attempt}/{Max}): {Message}",
                    attempt, maxAttempts, ex.Message);

                await Task.Delay(TimeSpan.FromSeconds(5));
            }
        }
    }
}
