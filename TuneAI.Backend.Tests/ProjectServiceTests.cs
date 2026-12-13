using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Tests;

public class ProjectServiceTests
{
    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    private static ProjectService CreateService(TuneAIDbContext db, IMediaBlobStore? store = null)
    {
        var creditService = new CreditService(
            db,
            Options.Create(new CreditPricingOptions()),
            new TestHostEnvironment { EnvironmentName = "Development" },
            NullLogger<CreditService>.Instance);
        return new ProjectService(
            db,
            store ?? new SqlMediaBlobStore(),
            creditService,
            NullLogger<ProjectService>.Instance);
    }

    [Fact]
    public async Task GetUserProjects_OnlyReturnsProjectsOwnedByUser()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userA = Guid.NewGuid();
        var userB = Guid.NewGuid();

        await service.CreateProjectAsync(userA, new CreateCarProjectDto("Car A1", "Nissan", "GT-R", 2020, null));
        await service.CreateProjectAsync(userA, new CreateCarProjectDto("Car A2", "Toyota", "Supra", 2021, null));
        await service.CreateProjectAsync(userB, new CreateCarProjectDto("Car B1", "BMW", "M3", 2022, null));

        var resultUserA = await service.GetUserProjectsAsync(userA);
        var resultUserB = await service.GetUserProjectsAsync(userB);

        Assert.Equal(2, resultUserA.TotalCount);
        Assert.All(resultUserA.Items, p => Assert.Equal(userA, p.UserId));

        Assert.Equal(1, resultUserB.TotalCount);
        Assert.All(resultUserB.Items, p => Assert.Equal(userB, p.UserId));
    }

    [Fact]
    public async Task GetProjectById_WhenUserDoesNotOwnProject_ThrowsKeyNotFoundException()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var ownerId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();

        var project = await service.CreateProjectAsync(ownerId, new CreateCarProjectDto("Owner Car", "Audi", "RS6", 2023, null));

        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            service.GetProjectByIdAsync(project.Id, strangerId));
    }

    [Fact]
    public async Task SaveOriginalImage_WithOversizedBytes_ThrowsArgumentException()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));

        var oversizedBytes = new byte[31 * 1024 * 1024];

        await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SaveOriginalImageAsync(project.Id, userId, oversizedBytes, "image/jpeg"));
    }

    [Fact]
    public async Task SaveOriginalImage_WithInvalidContentType_ThrowsArgumentException()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));
        var validBytes = MinimalPngBytes();

        await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SaveOriginalImageAsync(project.Id, userId, validBytes, "application/pdf"));
    }

    [Fact]
    public async Task SaveOriginalImage_WithSpoofedMimeButInvalidMagicBytes_ThrowsArgumentException()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));
        var fakeBytes = new byte[] { 1, 2, 3, 4, 5, 6, 7, 8 };

        await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SaveOriginalImageAsync(project.Id, userId, fakeBytes, "image/png"));
    }

    [Fact]
    public async Task SaveOriginalImage_WithValidPngMagicBytes_StoresSniffedContentType()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));
        var pngBytes = MinimalPngBytes();

        await service.SaveOriginalImageAsync(project.Id, userId, pngBytes, "image/jpeg");

        var (bytes, contentType) = await service.GetOriginalImageAsync(project.Id, userId);
        Assert.Equal(pngBytes, bytes);
        Assert.Equal("image/png", contentType);
    }

    [Fact]
    public async Task SaveOriginalImage_WithOctetStreamContentType_AcceptsWhenMagicBytesValid()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));
        var pngBytes = MinimalPngBytes();

        await service.SaveOriginalImageAsync(project.Id, userId, pngBytes, "application/octet-stream");

        var (bytes, contentType) = await service.GetOriginalImageAsync(project.Id, userId);
        Assert.Equal(pngBytes, bytes);
        Assert.Equal("image/png", contentType);
    }

    [Fact]
    public async Task GetOriginalImage_WhenUserDoesNotOwnProject_ThrowsKeyNotFoundException()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var ownerId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(ownerId, new CreateCarProjectDto("Owner Car", "Audi", "R8", 2022, null));
        await service.SaveOriginalImageAsync(project.Id, ownerId, MinimalPngBytes(), "image/png");

        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            service.GetOriginalImageAsync(project.Id, strangerId));
    }

    [Fact]
    public async Task DeleteProject_WithInFlightGeneration_RefundsDeductedCredits()
    {
        using var db = CreateDbContext();
        var service = CreateService(db);

        var user = new User
        {
            Email = "delete-refund@tuneai.app",
            DisplayName = "Delete",
            PasswordHash = "h",
            AvailableCredits = 4
        };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var project = await service.CreateProjectAsync(
            user.Id,
            new CreateCarProjectDto("InFlight Car", "Ford", "Mustang", 2020, null));

        var request = new GenerationRequest
        {
            UserId = user.Id,
            CarProjectId = project.Id,
            Prompt = "in flight",
            Style = "sport",
            Status = "Processing",
            CreditsCost = 1,
            CreatedAtUtc = DateTime.UtcNow
        };
        db.GenerationRequests.Add(request);
        db.CreditTransactions.Add(new CreditTransaction
        {
            UserId = user.Id,
            Amount = -1,
            TransactionType = "GenerationUsage",
            GenerationRequestId = request.Id,
            Description = "in-flight debit",
            CreatedAtUtc = DateTime.UtcNow
        });
        await db.SaveChangesAsync();

        var deleted = await service.DeleteProjectAsync(project.Id, user.Id);
        Assert.True(deleted);
        Assert.Equal(5, (await db.Users.FindAsync(user.Id))!.AvailableCredits);
        // GenerationRequestId is cleared before cascade delete; assert refund by type/amount.
        Assert.True(await db.CreditTransactions.AnyAsync(t =>
            t.UserId == user.Id && t.TransactionType == "Refund" && t.Amount == 1));
    }

    [Fact]
    public async Task SaveAndGetOriginalImage_WithFileSystemStore_UsesBlobKey()
    {
        var root = Path.Combine(Path.GetTempPath(), "tuneai-project-media", Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            using var db = CreateDbContext();
            var env = new TestHostEnvironment { ContentRootPath = root, EnvironmentName = "Development" };
            var opts = Options.Create(new MediaStorageOptions
            {
                Provider = "FileSystem",
                RootPath = "media"
            });
            var store = new FileSystemMediaBlobStore(env, opts, NullLogger<FileSystemMediaBlobStore>.Instance);
            var service = CreateService(db, store);

            var userId = Guid.NewGuid();
            var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("FS Car", "Mazda", "MX-5", 2019, null));
            var png = MinimalPngBytes();
            await service.SaveOriginalImageAsync(project.Id, userId, png, "image/png");

            var entity = await db.CarProjects.FindAsync(project.Id);
            Assert.NotNull(entity);
            Assert.Null(entity!.OriginalImageData);
            Assert.False(string.IsNullOrWhiteSpace(entity.OriginalImageBlobKey));

            var (bytes, contentType) = await service.GetOriginalImageAsync(project.Id, userId);
            Assert.Equal(png, bytes);
            Assert.Equal("image/png", contentType);
            Assert.True((await service.GetProjectByIdAsync(project.Id, userId))!.HasOriginalImage);
        }
        finally
        {
            if (Directory.Exists(root))
            {
                Directory.Delete(root, recursive: true);
            }
        }
    }

    private static byte[] MinimalPngBytes() =>
    [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82
    ];
}
