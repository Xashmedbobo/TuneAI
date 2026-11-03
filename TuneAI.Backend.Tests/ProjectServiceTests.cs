using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;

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

    [Fact]
    public async Task GetUserProjects_OnlyReturnsProjectsOwnedByUser()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

        var userA = Guid.NewGuid();
        var userB = Guid.NewGuid();

        await service.CreateProjectAsync(userA, new CreateCarProjectDto("Car A1", "Nissan", "GT-R", 2020, null));
        await service.CreateProjectAsync(userA, new CreateCarProjectDto("Car A2", "Toyota", "Supra", 2021, null));
        await service.CreateProjectAsync(userB, new CreateCarProjectDto("Car B1", "BMW", "M3", 2022, null));

        // Act
        var resultUserA = await service.GetUserProjectsAsync(userA);
        var resultUserB = await service.GetUserProjectsAsync(userB);

        // Assert
        Assert.Equal(2, resultUserA.TotalCount);
        Assert.All(resultUserA.Items, p => Assert.Equal(userA, p.UserId));

        Assert.Equal(1, resultUserB.TotalCount);
        Assert.All(resultUserB.Items, p => Assert.Equal(userB, p.UserId));
    }

    [Fact]
    public async Task GetProjectById_WhenUserDoesNotOwnProject_ThrowsKeyNotFoundException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

        var ownerId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();

        var project = await service.CreateProjectAsync(ownerId, new CreateCarProjectDto("Owner Car", "Audi", "RS6", 2023, null));

        // Act & Assert (stranger trying to access owner's car project)
        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            service.GetProjectByIdAsync(project.Id, strangerId));
    }

    [Fact]
    public async Task SaveOriginalImage_WithOversizedBytes_ThrowsArgumentException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));

        // 31MB array (> 30MB limit)
        var oversizedBytes = new byte[31 * 1024 * 1024];

        // Act & Assert
        await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SaveOriginalImageAsync(project.Id, userId, oversizedBytes, "image/jpeg"));
    }

    [Fact]
    public async Task SaveOriginalImage_WithInvalidContentType_ThrowsArgumentException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

        var userId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(userId, new CreateCarProjectDto("Car", "Make", "Model", 2020, null));
        var validBytes = MinimalPngBytes();

        // Act & Assert
        await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SaveOriginalImageAsync(project.Id, userId, validBytes, "application/pdf"));
    }

    [Fact]
    public async Task SaveOriginalImage_WithSpoofedMimeButInvalidMagicBytes_ThrowsArgumentException()
    {
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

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
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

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
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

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
        // Arrange
        using var db = CreateDbContext();
        var service = new ProjectService(db, new SqlMediaBlobStore(), NullLogger<ProjectService>.Instance);

        var ownerId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();
        var project = await service.CreateProjectAsync(ownerId, new CreateCarProjectDto("Owner Car", "Audi", "R8", 2022, null));
        await service.SaveOriginalImageAsync(project.Id, ownerId, MinimalPngBytes(), "image/png");

        // Act & Assert (stranger should not be able to retrieve owner's vehicle image bytes)
        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            service.GetOriginalImageAsync(project.Id, strangerId));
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
            var opts = Microsoft.Extensions.Options.Options.Create(new Configuration.MediaStorageOptions
            {
                Provider = "FileSystem",
                RootPath = "media"
            });
            var store = new FileSystemMediaBlobStore(env, opts, NullLogger<FileSystemMediaBlobStore>.Instance);
            var service = new ProjectService(db, store, NullLogger<ProjectService>.Instance);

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
