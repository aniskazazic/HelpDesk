using FluentValidation;
using HelpDesk.Common.Services.CryptoService;
using HelpDesk.Messaging;
using HelpDesk.Model.Exceptions;
using HelpDesk.Model.Requests;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using System.Globalization;
using System.Security.Cryptography;

namespace HelpDesk.Services.Services;

public class PasswordResetService : IPasswordResetService
{
    // Pravila (sve na jednom mjestu)
    private const int CodeValidMinutes = 15;      // koliko kod vrijedi
    private const int MaxFailedAttempts = 5;      // najvise pokusaja unosa po kodu
    private const int CooldownSeconds = 60;       // minimalna pauza izmedju dva zahtjeva za isti racun
    private const int MaxRequestsPerHour = 5;     // najvise kodova na sat za isti racun

    private const string InvalidCodeMessage = "Kod nije ispravan ili je istekao.";

    private readonly HelpDeskContext _context;
    private readonly ICryptoService _cryptoService;
    private readonly IMailPublisher _mailPublisher;
    private readonly IValidator<ForgotPasswordRequest> _forgotValidator;
    private readonly IValidator<ResetPasswordRequest> _resetValidator;

    public PasswordResetService(
        HelpDeskContext context,
        ICryptoService cryptoService,
        IMailPublisher mailPublisher,
        IValidator<ForgotPasswordRequest> forgotValidator,
        IValidator<ResetPasswordRequest> resetValidator)
    {
        _context = context;
        _cryptoService = cryptoService;
        _mailPublisher = mailPublisher;
        _forgotValidator = forgotValidator;
        _resetValidator = resetValidator;
    }

    public async Task RequestResetAsync(ForgotPasswordRequest request)
    {
        var validation = await _forgotValidator.ValidateAsync(request);

        if (!validation.IsValid)
            throw new ValidationException(validation.Errors);

        var email = request.Email.Trim();

        var user = await _context.Users
            .FirstOrDefaultAsync(x => x.Email == email && x.IsActive);

        // Nepoznat ili neaktivan racun: tiho zavrsavamo, odgovor je isti kao za postojeci racun.
        if (user == null)
            return;

        var now = DateTime.UtcNow;

        // Cistimo stare kodove ovog korisnika (starije od 1 dana)
        var oldCutoff = now.AddDays(-1);
        await _context.PasswordResetCodes
            .Where(x => x.UserId == user.Id && x.ExpiresAt < oldCutoff)
            .ExecuteDeleteAsync();

        // Zastita od zasipanja mailovima: pauza izmedju zahtjeva + limit na sat
        var recentRequests = await _context.PasswordResetCodes
            .Where(x => x.UserId == user.Id && x.CreatedAt > now.AddHours(-1))
            .OrderByDescending(x => x.CreatedAt)
            .Select(x => x.CreatedAt)
            .ToListAsync();

        if (recentRequests.Count >= MaxRequestsPerHour)
            return;

        if (recentRequests.Count > 0 &&
            recentRequests[0] > now.AddSeconds(-CooldownSeconds))
            return;

        // Novi zahtjev ponistava sve ranije kodove koji su jos vazili
        await _context.PasswordResetCodes
            .Where(x => x.UserId == user.Id && x.UsedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.UsedAt, (DateTime?)now));

        // 6 nasumicnih cifara (kriptografski siguran generator, vodeće nule su dozvoljene)
        var code = RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6");
        var salt = _cryptoService.GenerateSalt();

        _context.PasswordResetCodes.Add(new PasswordResetCode
        {
            UserId = user.Id,
            CodeSalt = salt,
            CodeHash = _cryptoService.GenerateHash(code, salt),
            CreatedAt = now,
            ExpiresAt = now.AddMinutes(CodeValidMinutes),
            FailedAttempts = 0
        });

        await _context.SaveChangesAsync();

        // Mail ide u RabbitMQ; ako RabbitMQ ne radi, zahtjev ipak prolazi (korisnik moze pokusati ponovo)
        await _mailPublisher.TryPublishAsync(new MailRequest
        {
            Template = MailTemplate.PasswordResetCode,
            To = user.Email,
            ToName = $"{user.FirstName} {user.LastName}",
            Data = new Dictionary<string, string>
            {
                ["FirstName"] = user.FirstName,
                ["Code"] = code,
                ["ValidMinutes"] = CodeValidMinutes.ToString()
            }
        });
    }

    public async Task ResetPasswordAsync(ResetPasswordRequest request)
    {
        var validation = await _resetValidator.ValidateAsync(request);

        if (!validation.IsValid)
            throw new ValidationException(validation.Errors);

        var email = request.Email.Trim();
        var now = DateTime.UtcNow;

        var user = await _context.Users
            .FirstOrDefaultAsync(x => x.Email == email && x.IsActive);

        if (user == null)
            throw new UserException(InvalidCodeMessage);

        // Samo najnoviji kod koji jos vazi
        var resetCode = await _context.PasswordResetCodes
            .AsNoTracking()
            .Where(x => x.UserId == user.Id && x.UsedAt == null && x.ExpiresAt > now)
            .OrderByDescending(x => x.CreatedAt)
            .FirstOrDefaultAsync();

        if (resetCode == null)
            throw new UserException(InvalidCodeMessage);

        // Pokusaj se trosi PRIJE provjere koda i to atomarno u bazi (jedan UPDATE ... WHERE).
        // Tako ni paralelni zahtjevi ne mogu premasiti limit od MaxFailedAttempts pokusaja.
        var attemptTaken = await _context.PasswordResetCodes
            .Where(x => x.Id == resetCode.Id
                        && x.UsedAt == null
                        && x.FailedAttempts < MaxFailedAttempts)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.FailedAttempts, x => x.FailedAttempts + 1));

        if (attemptTaken == 0)
            throw new UserException(InvalidCodeMessage);

        if (!_cryptoService.Verify(resetCode.CodeHash, resetCode.CodeSalt, request.Code.Trim()))
            throw new UserException(InvalidCodeMessage);

        // Kod je tacan: oznacavamo ga iskoristenim (atomarno, da se ne moze upotrijebiti dvaput)
        var marked = await _context.PasswordResetCodes
            .Where(x => x.Id == resetCode.Id && x.UsedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.UsedAt, (DateTime?)now));

        if (marked == 0)
            throw new UserException(InvalidCodeMessage);

        user.PasswordSalt = _cryptoService.GenerateSalt();
        user.PasswordHash = _cryptoService.GenerateHash(request.NewPassword, user.PasswordSalt);

        // Odjava sa svih uredjaja: stari refresh tokeni vise ne vrijede
        _context.RefreshTokens.RemoveRange(
            _context.RefreshTokens.Where(x => x.UserId == user.Id));

        await _context.SaveChangesAsync();

        // Sigurnosno obavjestenje: lozinka je vec promijenjena, a TryPublishAsync nikad ne baca izuzetak,
        // pa slanje maila ne moze srusiti reset.
        await _mailPublisher.TryPublishAsync(new MailRequest
        {
            Template = MailTemplate.PasswordChanged,
            To = user.Email,
            ToName = $"{user.FirstName} {user.LastName}",
            Data = new Dictionary<string, string>
            {
                ["FirstName"] = user.FirstName,
                ["ChangedAt"] = now.ToString("dd.MM.yyyy HH:mm", CultureInfo.InvariantCulture) + " (UTC)"
            }
        });
    }
}
