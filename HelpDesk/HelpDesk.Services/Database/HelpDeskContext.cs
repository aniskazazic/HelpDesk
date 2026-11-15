using Microsoft.EntityFrameworkCore;

namespace HelpDesk.Services.Database;

public partial class HelpDeskContext : DbContext
{
    public HelpDeskContext()
    {
    }

    public HelpDeskContext(
        DbContextOptions<HelpDeskContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Category> Categories { get; set; }

    public virtual DbSet<Role> Roles { get; set; }

    public virtual DbSet<UserRole> UserRoles { get; set; }

    public virtual DbSet<Ticket> Tickets { get; set; }

    public virtual DbSet<TicketAttachment> TicketAttachments { get; set; }

    public virtual DbSet<TicketComment> TicketComments { get; set; }

    public virtual DbSet<TicketHistory> TicketHistories { get; set; }

    public virtual DbSet<User> Users { get; set; }
    public virtual DbSet<RefreshToken> RefreshTokens { get; set; }

    public virtual DbSet<PasswordResetCode> PasswordResetCodes { get; set; }

    protected override void OnModelCreating(
        ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<Category>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.Name)
                .IsUnique()
                .HasDatabaseName("UQ_Categories_Name");

            entity.Property(x => x.Name)
                .HasMaxLength(100)
                .IsRequired();

            entity.Property(x => x.Description)
                .HasMaxLength(500);
        });

        modelBuilder.Entity<Role>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.Name)
                .IsUnique()
                .HasDatabaseName("UQ_Roles_Name");

            entity.Property(x => x.Name)
                .HasMaxLength(50)
                .IsRequired();

            entity.Property(x => x.Description)
                .HasMaxLength(255);
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.Email)
                .IsUnique()
                .HasDatabaseName("UQ_Users_Email");

            entity.HasIndex(x => x.Username)
                .IsUnique()
                .HasDatabaseName("UQ_Users_Username");

            entity.Property(x => x.FirstName)
                .HasMaxLength(100)
                .IsRequired();

            entity.Property(x => x.LastName)
                .HasMaxLength(100)
                .IsRequired();

            entity.Property(x => x.Email)
                .HasMaxLength(255)
                .IsRequired();

            entity.Property(x => x.Username)
                .HasMaxLength(50)
                .IsRequired();

            entity.Property(x => x.PasswordHash)
                .HasMaxLength(500)
                .IsRequired();

            entity.Property(x => x.PasswordSalt)
                .HasMaxLength(500)
                .IsRequired();

            entity.Property(x => x.BirthDate)
                .HasColumnType("date");

            entity.Property(x => x.ProfilePicture)
                .HasColumnType("nvarchar(max)");

            entity.Property(x => x.PhoneNumber)
                .HasMaxLength(20);

            entity.Property(x => x.IsActive)
                .HasDefaultValue(true);

            entity.Property(x => x.CreatedAt)
                .HasDefaultValueSql("SYSUTCDATETIME()");
        });

        modelBuilder.Entity<UserRole>(entity =>
        {
            entity.HasKey(x =>
                new
                {
                    x.UserId,
                    x.RoleId
                });

            entity.ToTable("UserRoles");

            entity.HasIndex(x => x.RoleId)
                .HasDatabaseName("IX_UserRoles_RoleId");

            entity.HasOne(x => x.User)
                .WithMany(x => x.UserRoles)
                .HasForeignKey(x => x.UserId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_UserRoles_Users");

            entity.HasOne(x => x.Role)
                .WithMany(x => x.UserRoles)
                .HasForeignKey(x => x.RoleId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_UserRoles_Roles");
        });

        modelBuilder.Entity<Ticket>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.TicketNumber)
                .IsUnique()
                .HasDatabaseName("UQ_Tickets_TicketNumber");

            entity.HasIndex(x => x.CategoryId)
                .HasDatabaseName("IX_Tickets_CategoryId");

            entity.HasIndex(x => x.CreatedById)
                .HasDatabaseName("IX_Tickets_CreatedById");

            entity.HasIndex(x => x.AssignedToId)
                .HasDatabaseName("IX_Tickets_AssignedToId");

            entity.HasIndex(x => x.Status)
                .HasDatabaseName("IX_Tickets_Status");

            entity.HasIndex(x => x.Priority)
                .HasDatabaseName("IX_Tickets_Priority");

            entity.Property(x => x.TicketNumber)
                .HasMaxLength(30)
                .IsRequired();

            entity.Property(x => x.Title)
                .HasMaxLength(200)
                .IsRequired();

            entity.Property(x => x.Description)
                .IsRequired();

            entity.Property(x => x.Status)
                .HasDefaultValue((byte)1);

            entity.Property(x => x.Priority)
                .HasDefaultValue((byte)2);

            entity.Property(x => x.CreatedAt)
                .HasDefaultValueSql("SYSUTCDATETIME()");

            entity.Property(x => x.IsDeleted)
                .HasDefaultValue(false);

            entity.HasOne(x => x.Category)
                .WithMany(x => x.Tickets)
                .HasForeignKey(x => x.CategoryId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Tickets_Categories");

            entity.HasOne(x => x.CreatedBy)
                .WithMany(x => x.TicketCreatedBies)
                .HasForeignKey(x => x.CreatedById)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Tickets_CreatedBy");

            entity.HasOne(x => x.AssignedTo)
                .WithMany(x => x.TicketAssignedTos)
                .HasForeignKey(x => x.AssignedToId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Tickets_AssignedTo");
        });

        modelBuilder.Entity<TicketComment>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.TicketId)
                .HasDatabaseName("IX_TicketComments_TicketId");

            entity.Property(x => x.Content)
                .IsRequired();

            entity.Property(x => x.CreatedAt)
                .HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(x => x.Ticket)
                .WithMany(x => x.TicketComments)
                .HasForeignKey(x => x.TicketId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_TicketComments_Tickets");

            entity.HasOne(x => x.User)
                .WithMany(x => x.TicketComments)
                .HasForeignKey(x => x.UserId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_TicketComments_Users");
        });

        modelBuilder.Entity<TicketAttachment>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.HasIndex(x => x.TicketId)
                .HasDatabaseName("IX_TicketAttachments_TicketId");

            entity.Property(x => x.FileName)
                .HasMaxLength(255)
                .IsRequired();

            entity.Property(x => x.StoredFileName)
                .HasMaxLength(255)
                .IsRequired();

            entity.Property(x => x.FilePath)
                .HasMaxLength(1000)
                .IsRequired();

            entity.Property(x => x.ContentType)
                .HasMaxLength(200)
                .IsRequired();

            entity.Property(x => x.CreatedAt)
                .HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(x => x.Ticket)
                .WithMany(x => x.TicketAttachments)
                .HasForeignKey(x => x.TicketId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_TicketAttachments_Tickets");

            entity.HasOne(x => x.UploadedBy)
                .WithMany(x => x.TicketAttachments)
                .HasForeignKey(x => x.UploadedById)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_TicketAttachments_Users");
        });

        modelBuilder.Entity<TicketHistory>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.ToTable("TicketHistory");

            entity.HasIndex(x => x.TicketId)
                .HasDatabaseName("IX_TicketHistory_TicketId");

            entity.Property(x => x.Action)
                .HasMaxLength(100)
                .IsRequired();

            entity.Property(x => x.OldValue)
                .HasMaxLength(500);

            entity.Property(x => x.NewValue)
                .HasMaxLength(500);

            entity.Property(x => x.CreatedAt)
                .HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(x => x.Ticket)
                .WithMany(x => x.TicketHistories)
                .HasForeignKey(x => x.TicketId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_TicketHistory_Tickets");

            entity.HasOne(x => x.ChangedBy)
                .WithMany(x => x.TicketHistories)
                .HasForeignKey(x => x.ChangedById)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_TicketHistory_Users");
        });

        modelBuilder.Entity<PasswordResetCode>(entity =>
        {
            entity.HasKey(x => x.Id);

            entity.Property(x => x.CodeHash)
                .HasMaxLength(500)
                .IsRequired();

            entity.Property(x => x.CodeSalt)
                .HasMaxLength(500)
                .IsRequired();

            entity.HasIndex(x => new { x.UserId, x.CreatedAt })
                .HasDatabaseName("IX_PasswordResetCodes_UserId_CreatedAt");

            entity.HasOne(x => x.User)
                .WithMany()
                .HasForeignKey(x => x.UserId)
                .OnDelete(DeleteBehavior.Cascade)
                .HasConstraintName("FK_PasswordResetCodes_Users");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(
        ModelBuilder modelBuilder);
}