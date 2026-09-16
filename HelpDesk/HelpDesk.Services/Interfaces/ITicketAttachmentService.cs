using HelpDesk.Model.Models;

namespace HelpDesk.Services.Interfaces;

public interface ITicketAttachmentService
{
    Task<TicketAttachments> UploadAsync(
        int ticketId,
        int uploadedById,
        Stream fileStream,
        string fileName,
        string contentType,
        long fileSize);

    Task<TicketAttachments?> GetByIdAsync(int id);

    Task<(Stream Stream, string ContentType, string FileName)?>
        DownloadAsync(int id);

    Task<bool> DeleteAsync(int id);

    Task<List<TicketAttachments>> GetByTicketIdAsync(int ticketId);
}