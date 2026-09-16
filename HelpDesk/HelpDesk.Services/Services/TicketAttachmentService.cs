using HelpDesk.Model.Models;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace HelpDesk.Services.Services
{
    public class TicketAttachmentService : ITicketAttachmentService
    {
        private readonly HelpDeskContext _context;
        public TicketAttachmentService(
            HelpDeskContext context)
        {
            _context = context;
        }

        public async Task<TicketAttachments> UploadAsync(
            int ticketId,
            int uploadedById,
            Stream fileStream,
            string fileName,
            string contentType,
            long fileSize)
        {
            var ticketExists = await _context.Tickets
                .AnyAsync(x => x.Id == ticketId && !x.IsDeleted);

            if (!ticketExists)
                throw new KeyNotFoundException("Ticket nije pronađen.");

            var userExists = await _context.Users
                .AnyAsync(x => x.Id == uploadedById && x.IsActive);

            if (!userExists)
                throw new KeyNotFoundException("Korisnik nije pronađen ili nije aktivan.");

            if (fileSize <= 0)
                throw new InvalidOperationException("File je prazan.");

            const long maxFileSize = 10 * 1024 * 1024;

            if (fileSize > maxFileSize)
                throw new InvalidOperationException("Maksimalna veličina file-a je 10 MB.");

            var safeFileName = Path.GetFileName(fileName);

            if (string.IsNullOrWhiteSpace(safeFileName))
                throw new InvalidOperationException("Naziv file-a nije validan.");

            var extension = Path.GetExtension(safeFileName);

            var storedFileName = $"{Guid.NewGuid():N}{extension}";

            var relativeDirectory = Path.Combine(
                "Uploads",
                "Tickets",
                ticketId.ToString());

            var absoluteDirectory = Path.Combine(
                AppContext.BaseDirectory,
                relativeDirectory);

            Directory.CreateDirectory(absoluteDirectory);

            var absolutePath = Path.Combine(
                absoluteDirectory,
                storedFileName);

            await using (var output = new FileStream(
                absolutePath,
                FileMode.CreateNew,
                FileAccess.Write,
                FileShare.None))
            {
                await fileStream.CopyToAsync(output);
            }

            var entity = new TicketAttachment
            {
                TicketId = ticketId,
                UploadedById = uploadedById,
                FileName = safeFileName,
                StoredFileName = storedFileName,
                FilePath = absolutePath,
                ContentType = string.IsNullOrWhiteSpace(contentType)
                    ? "application/octet-stream"
                    : contentType,
                FileSize = fileSize,
                CreatedAt = DateTime.UtcNow
            };

            _context.TicketAttachments.Add(entity);
            await _context.SaveChangesAsync();

            return await MapToModelAsync(entity.Id)
                ?? throw new InvalidOperationException(
                    "Attachment nije moguće učitati nakon spremanja.");
        }

        public async Task<TicketAttachments?> GetByIdAsync(int id)
        {
            return await MapToModelAsync(id);
        }

        public async Task<(Stream Stream, string ContentType, string FileName)?>
            DownloadAsync(int id)
        {
            var attachment = await _context.TicketAttachments
                .AsNoTracking()
                .FirstOrDefaultAsync(x => x.Id == id);

            if (attachment == null || !File.Exists(attachment.FilePath))
                return null;

            var stream = new FileStream(
                attachment.FilePath,
                FileMode.Open,
                FileAccess.Read,
                FileShare.Read);

            return (
                stream,
                attachment.ContentType,
                attachment.FileName);
        }

        public async Task<bool> DeleteAsync(int id)
        {
            var attachment = await _context.TicketAttachments
                .FirstOrDefaultAsync(x => x.Id == id);

            if (attachment == null)
                return false;

            if (File.Exists(attachment.FilePath))
            {
                File.Delete(attachment.FilePath);
            }

            _context.TicketAttachments.Remove(attachment);
            await _context.SaveChangesAsync();

            return true;
        }

    public async Task<List<TicketAttachments>> GetByTicketIdAsync(int ticketId){
        return await _context.TicketAttachments
            .AsNoTracking()
            .Include(x => x.UploadedBy)
            .Where(x => x.TicketId == ticketId)
            .OrderByDescending(x => x.CreatedAt)
                .Select(x => new TicketAttachments
                {
                    Id = x.Id,
                    TicketId = x.TicketId,
                    UploadedById = x.UploadedById,
                    UploadedByName = x.UploadedBy == null
                        ? null
                        : x.UploadedBy.FirstName + " " + x.UploadedBy.LastName,
                    FileName = x.FileName,
                    StoredFileName = x.StoredFileName,
                    FilePath = x.FilePath,
                    ContentType = x.ContentType,
                    FileSize = x.FileSize,
                    CreatedAt = x.CreatedAt
                }).ToListAsync();
}

        private async Task<TicketAttachments?> MapToModelAsync(int id)
        {
            return await _context.TicketAttachments
                .AsNoTracking()
                .Include(x => x.UploadedBy)
                .Where(x => x.Id == id)
                .Select(x => new TicketAttachments
                {
                    Id = x.Id,
                    TicketId = x.TicketId,
                    UploadedById = x.UploadedById,
                    UploadedByName = x.UploadedBy == null
                        ? null
                        : x.UploadedBy.FirstName + " " + x.UploadedBy.LastName,
                    FileName = x.FileName,
                    StoredFileName = x.StoredFileName,
                    FilePath = x.FilePath,
                    ContentType = x.ContentType,
                    FileSize = x.FileSize,
                    CreatedAt = x.CreatedAt
                })
                .FirstOrDefaultAsync();
        }
    }
}
