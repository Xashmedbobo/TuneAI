using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data.Entities;

namespace TuneAI.Backend.Data;

public class TuneAIDbContext : DbContext
{
    public TuneAIDbContext(DbContextOptions<TuneAIDbContext> options) : base(options)
    {
    }

    public DbSet<User> Users => Set<User>();
    public DbSet<CarProject> CarProjects => Set<CarProject>();
    public DbSet<GenerationRequest> GenerationRequests => Set<GenerationRequest>();
    public DbSet<GeneratedImage> GeneratedImages => Set<GeneratedImage>();
    public DbSet<CreditTransaction> CreditTransactions => Set<CreditTransaction>();
    public DbSet<Purchase> Purchases => Set<Purchase>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<PushDevice> PushDevices => Set<PushDevice>();
    public DbSet<AuditLog> AuditLogs => Set<AuditLog>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // Users
        modelBuilder.Entity<User>(entity =>
        {
            entity.ToTable("Users");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Email).HasMaxLength(256).IsRequired();
            entity.HasIndex(e => e.Email).IsUnique();
            entity.Property(e => e.DisplayName).HasMaxLength(100).IsRequired();
            entity.Property(e => e.PasswordHash).HasMaxLength(256).IsRequired();
            entity.Property(e => e.Role).HasMaxLength(50).HasDefaultValue("User").IsRequired();
            entity.Property(e => e.AvailableCredits).HasDefaultValue(10);
            entity.Property(e => e.IsActive).HasDefaultValue(true);
            entity.Property(e => e.RefreshToken).HasMaxLength(256);
            entity.Property(e => e.PasswordResetTokenHash).HasMaxLength(128);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");
            entity.Property(e => e.UpdatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");
        });

        // CarProjects
        modelBuilder.Entity<CarProject>(entity =>
        {
            entity.ToTable("CarProjects");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Title).HasMaxLength(150).IsRequired();
            entity.Property(e => e.Make).HasMaxLength(100).IsRequired();
            entity.Property(e => e.Model).HasMaxLength(100).IsRequired();
            entity.Property(e => e.OriginalImageContentType).HasMaxLength(100);
            entity.Property(e => e.OriginalImageData).HasColumnType("varbinary(max)");
            entity.Property(e => e.OriginalImageBlobKey).HasMaxLength(512);
            entity.Property(e => e.IsArchived).HasDefaultValue(false);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");
            entity.Property(e => e.UpdatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.User)
                  .WithMany(u => u.CarProjects)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);

            entity.HasIndex(e => new { e.UserId, e.UpdatedAtUtc });
        });

        // GenerationRequests
        modelBuilder.Entity<GenerationRequest>(entity =>
        {
            entity.ToTable("GenerationRequests");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Prompt).HasMaxLength(2000).IsRequired();
            entity.Property(e => e.Style).HasMaxLength(100).IsRequired();
            entity.Property(e => e.TargetParts).HasMaxLength(500);
            entity.Property(e => e.Resolution).HasMaxLength(20).HasDefaultValue("1024x1024");
            entity.Property(e => e.RequestMode).HasMaxLength(50).HasDefaultValue("ImageToImageEdit");
            entity.Property(e => e.Status).HasMaxLength(50).HasDefaultValue("Pending");
            entity.Property(e => e.OpenAiModel).HasMaxLength(50).HasDefaultValue("gpt-image-2.5-sunburst");
            entity.Property(e => e.ErrorCode).HasMaxLength(100);
            entity.Property(e => e.CreditsCost).HasDefaultValue(1);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.CarProject)
                  .WithMany(cp => cp.GenerationRequests)
                  .HasForeignKey(e => e.CarProjectId)
                  .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(e => e.User)
                  .WithMany(u => u.GenerationRequests)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.NoAction);

            entity.HasIndex(e => new { e.CarProjectId, e.CreatedAtUtc });
            entity.HasIndex(e => new { e.UserId, e.Status });
        });

        // GeneratedImages
        modelBuilder.Entity<GeneratedImage>(entity =>
        {
            entity.ToTable("GeneratedImages");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.ImageData).HasColumnType("varbinary(max)").IsRequired();
            entity.Property(e => e.BlobKey).HasMaxLength(512);
            entity.Property(e => e.ContentType).HasMaxLength(100).HasDefaultValue("image/png");
            entity.Property(e => e.Width).HasDefaultValue(1024);
            entity.Property(e => e.Height).HasDefaultValue(1024);
            entity.Property(e => e.IsFavorite).HasDefaultValue(false);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.GenerationRequest)
                  .WithMany(gr => gr.GeneratedImages)
                  .HasForeignKey(e => e.GenerationRequestId)
                  .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(e => e.CarProject)
                  .WithMany(cp => cp.GeneratedImages)
                  .HasForeignKey(e => e.CarProjectId)
                  .OnDelete(DeleteBehavior.NoAction);

            entity.HasIndex(e => new { e.CarProjectId, e.CreatedAtUtc });
            entity.HasIndex(e => e.GenerationRequestId);
        });

        // CreditTransactions
        modelBuilder.Entity<CreditTransaction>(entity =>
        {
            entity.ToTable("CreditTransactions");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.TransactionType).HasMaxLength(50).IsRequired();
            entity.Property(e => e.Description).HasMaxLength(255).IsRequired();
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.User)
                  .WithMany(u => u.CreditTransactions)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);

            // NO ACTION: SQL Server rejects multiple cascade paths
            // (Users -> CreditTransactions and Users -> ... -> GenerationRequests/Purchases -> CreditTransactions).
            entity.HasOne(e => e.GenerationRequest)
                  .WithMany()
                  .HasForeignKey(e => e.GenerationRequestId)
                  .OnDelete(DeleteBehavior.NoAction);

            entity.HasOne(e => e.Purchase)
                  .WithMany()
                  .HasForeignKey(e => e.PurchaseId)
                  .OnDelete(DeleteBehavior.NoAction);

            entity.HasIndex(e => new { e.UserId, e.CreatedAtUtc });
            // One refund ledger row per generation request (matches database/04_unique_purchase_and_refund_indexes.sql).
            entity.HasIndex(e => e.GenerationRequestId)
                  .IsUnique()
                  .HasFilter("[GenerationRequestId] IS NOT NULL AND [TransactionType] = N'Refund'");
        });

        // Purchases
        modelBuilder.Entity<Purchase>(entity =>
        {
            entity.ToTable("Purchases");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.PackageId).HasMaxLength(50).IsRequired();
            entity.Property(e => e.Currency).HasMaxLength(10).HasDefaultValue("USD");
            entity.Property(e => e.PaymentProvider).HasMaxLength(50).HasDefaultValue("Simulated");
            entity.Property(e => e.ExternalTransactionId).HasMaxLength(200);
            entity.Property(e => e.Status).HasMaxLength(50).HasDefaultValue("Completed");
            entity.Property(e => e.IdempotencyKey).HasMaxLength(100).IsRequired();
            entity.HasIndex(e => e.IdempotencyKey).IsUnique();
            entity.HasIndex(e => new { e.PaymentProvider, e.ExternalTransactionId })
                  .IsUnique()
                  .HasFilter("[ExternalTransactionId] IS NOT NULL");
            entity.Property(e => e.PricePaid).HasColumnType("decimal(18,2)");
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.User)
                  .WithMany(u => u.Purchases)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);

            entity.HasIndex(e => new { e.UserId, e.CreatedAtUtc });
        });

        // Notifications
        modelBuilder.Entity<Notification>(entity =>
        {
            entity.ToTable("Notifications");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Title).HasMaxLength(200).IsRequired();
            entity.Property(e => e.Message).HasMaxLength(1000).IsRequired();
            entity.Property(e => e.Type).HasMaxLength(50).HasDefaultValue("SystemNotice");
            entity.Property(e => e.IsRead).HasDefaultValue(false);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasOne(e => e.User)
                  .WithMany(u => u.Notifications)
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);

            entity.HasIndex(e => new { e.UserId, e.IsRead, e.CreatedAtUtc });
        });

        // PushDevices
        modelBuilder.Entity<PushDevice>(entity =>
        {
            entity.ToTable("PushDevices");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.DeviceToken).HasMaxLength(512).IsRequired();
            entity.Property(e => e.Platform).HasMaxLength(20).HasDefaultValue("unknown").IsRequired();
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");
            entity.Property(e => e.LastSeenAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");
            entity.HasIndex(e => e.DeviceToken).IsUnique();
            entity.HasIndex(e => e.UserId);

            entity.HasOne(e => e.User)
                  .WithMany()
                  .HasForeignKey(e => e.UserId)
                  .OnDelete(DeleteBehavior.Cascade);
        });

        // AuditLogs
        modelBuilder.Entity<AuditLog>(entity =>
        {
            entity.ToTable("AuditLogs");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Action).HasMaxLength(100).IsRequired();
            entity.Property(e => e.EntityName).HasMaxLength(100).IsRequired();
            entity.Property(e => e.EntityId).HasMaxLength(100);
            entity.Property(e => e.CreatedAtUtc).HasDefaultValueSql("SYSUTCDATETIME()");

            entity.HasIndex(e => e.CreatedAtUtc);
        });
    }
}
