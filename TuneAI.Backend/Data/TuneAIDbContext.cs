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
            entity.Property(e => e.PasswordHash).HasMaxLength(256);
            entity.Property(e => e.AvailableCredits).HasDefaultValue(0);
            entity.Property(e => e.IsActive).HasDefaultValue(true);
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
            entity.Property(e => e.Status).HasMaxLength(50).HasDefaultValue("Pending");
            entity.Property(e => e.OpenAiModel).HasMaxLength(50).HasDefaultValue("dall-e-3");
            entity.Property(e => e.OpenAiRequestId).HasMaxLength(100);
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

            entity.HasOne(e => e.GenerationRequest)
                  .WithMany()
                  .HasForeignKey(e => e.GenerationRequestId)
                  .OnDelete(DeleteBehavior.SetNull);

            entity.HasIndex(e => new { e.UserId, e.CreatedAtUtc });
        });
    }
}
