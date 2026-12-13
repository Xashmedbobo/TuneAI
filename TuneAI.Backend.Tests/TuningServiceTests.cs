using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Services.Generation;
using TuneAI.Backend.Services.Implementations;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Tests;

public class TuningServiceTests
{
    private class FakeOpenAIService : IOpenAIService
    {
        public bool ShouldSucceed { get; set; } = true;
        public bool ShouldThrowTimeout { get; set; } = false;
        public string? ErrorCodeToReturn { get; set; } = "content_policy_violation";
        public string? ErrorMessageToReturn { get; set; } = "Prompt violated safety guidelines.";
        public byte[] GeneratedBytes { get; set; } = new byte[] { 0x89, 0x50, 0x4E, 0x47 }; // PNG magic bytes
        public string? LastEditSize { get; private set; }

        public Task<OpenAIGenerationResult> EditImageAsync(OpenAIImageEditRequest request, CancellationToken cancellationToken = default)
        {
            LastEditSize = request.Size;
            if (ShouldThrowTimeout)
            {
                throw new TaskCanceledException("OpenAI Image API request timed out after 120s.");
            }

            if (ShouldSucceed)
            {
                return Task.FromResult(new OpenAIGenerationResult(
                    IsSuccess: true,
                    ImageBytes: GeneratedBytes,
                    RevisedPrompt: "High-detail tuned sports vehicle"
                ));
            }

            return Task.FromResult(new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: ErrorCodeToReturn,
                ErrorMessage: ErrorMessageToReturn
            ));
        }

        public Task<OpenAIGenerationResult> GenerateImageAsync(OpenAIGenerationRequest request, CancellationToken cancellationToken = default)
        {
            if (ShouldThrowTimeout)
            {
                throw new TaskCanceledException("OpenAI Image API request timed out after 120s.");
            }

            if (ShouldSucceed)
            {
                return Task.FromResult(new OpenAIGenerationResult(
                    IsSuccess: true,
                    ImageBytes: GeneratedBytes,
                    RevisedPrompt: "Photorealistic modified vehicle render"
                ));
            }

            return Task.FromResult(new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: ErrorCodeToReturn,
                ErrorMessage: ErrorMessageToReturn
            ));
        }
    }

    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    private TuningService CreateTuningService(
        TuneAIDbContext db,
        IOpenAIService aiService,
        CreditPricingOptions? pricing = null,
        OpenAIOptions? openAi = null)
    {
        var pricingOpts = Options.Create(pricing ?? new CreditPricingOptions());
        var openAiOpts = Options.Create(openAi ?? new OpenAIOptions());
        var env = new TestHostEnvironment { EnvironmentName = "Development" };
        var creditService = new CreditService(db, pricingOpts, env, NullLogger<CreditService>.Instance);
        return new TuningService(
            db,
            aiService,
            creditService,
            new DiscardGenerationJobQueue(),
            new ContentModerationService(),
            new NoOpPushNotificationService(),
            new SqlMediaBlobStore(),
            pricingOpts,
            openAiOpts,
            NullLogger<TuningService>.Instance);
    }

    private sealed class NoOpPushNotificationService : IPushNotificationService
    {
        public Task RegisterDeviceAsync(Guid userId, string deviceToken, string platform, CancellationToken ct = default)
            => Task.CompletedTask;

        public Task UnregisterDeviceAsync(Guid userId, string deviceToken, CancellationToken ct = default)
            => Task.CompletedTask;

        public Task SendToUserAsync(Guid userId, string title, string body, CancellationToken ct = default)
            => Task.CompletedTask;
    }

    private sealed class DiscardGenerationJobQueue : IGenerationJobQueue
    {
        public ValueTask EnqueueAsync(Guid generationRequestId, CancellationToken cancellationToken = default)
            => ValueTask.CompletedTask;

        public async IAsyncEnumerable<Guid> ReadAllAsync(
            [System.Runtime.CompilerServices.EnumeratorCancellation] CancellationToken cancellationToken)
        {
            await Task.CompletedTask;
            yield break;
        }
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenAISucceeds_CompletesRequest_AndSavesImage()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "u@tuneai.app", DisplayName = "Tuner", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Project R34",
            Make = "Nissan",
            Model = "Skyline",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Add widebody kit", "Cyberpunk Neon", "Rims, Wing", "1024x1024");

        // Act
        var result = await tuningService.CreateGenerationRequestAsync(user.Id, requestDto);

        // Assert
        Assert.NotNull(result);
        Assert.Equal("Completed", result.Status);
        Assert.Single(result.GeneratedImageIds);

        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(4, userAfter!.AvailableCredits); // 1 credit deducted

        var image = await db.GeneratedImages.FirstOrDefaultAsync();
        Assert.NotNull(image);
        Assert.Equal(fakeAi.GeneratedBytes.Length, image.SizeBytes);
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenAIFails_RefundsCredits_AndMarksRequestFailed()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = false, ErrorCodeToReturn = "content_policy_violation" };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "fail@tuneai.app", DisplayName = "Tuner", PasswordHash = "h", AvailableCredits = 3 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Project RX7",
            Make = "Mazda",
            Model = "RX-7",
            OriginalImageData = new byte[] { 1, 2 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Unsafe prompt content", "Sport", "Fenders", "1024x1024");

        // Act & Assert
        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            tuningService.CreateGenerationRequestAsync(user.Id, requestDto));

        // Assert request status in database
        var genRequest = await db.GenerationRequests.FirstOrDefaultAsync();
        Assert.NotNull(genRequest);
        Assert.Equal("Failed", genRequest.Status);
        Assert.Equal("content_policy_violation", genRequest.ErrorCode);

        // Assert user was refunded back to original balance 3
        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(3, userAfter!.AvailableCredits);
    }

    [Fact]
    public async Task CreateGenerationRequest_WithCustomPricingConfig_DeductsConfiguredCost()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var customPricing = new CreditPricingOptions { GenerationCostCredits = 2 };
        var tuningService = CreateTuningService(db, fakeAi, pricing: customPricing);

        var user = new User { Email = "custom@tuneai.app", DisplayName = "Tuner", PasswordHash = "h", AvailableCredits = 10 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Project S15",
            Make = "Nissan",
            Model = "Silvia",
            OriginalImageData = new byte[] { 1, 2 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "JDM aero kit", "JDM Midnight", "Widebody", "1024x1024");

        // Act
        var result = await tuningService.CreateGenerationRequestAsync(user.Id, requestDto);

        // Assert: 2 credits deducted according to configured pricing
        Assert.NotNull(result);
        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(8, userAfter!.AvailableCredits);
        Assert.Equal(2, result.CreditsCost);
    }

    [Fact]
    public async Task CreateGenerationRequest_WithUnsupportedModel_ThrowsInvalidOperationException_WithoutDeductingCredits()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var invalidOpenAiConfig = new OpenAIOptions { DefaultModel = "unsupported-image-model-xyz" };
        var tuningService = CreateTuningService(db, fakeAi, openAi: invalidOpenAiConfig);

        var user = new User { Email = "modeluser@tuneai.app", DisplayName = "Tuner", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Project S14",
            Make = "Nissan",
            Model = "240SX",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Drift tune", "Drift Beast", "Widebody", "1024x1024");

        // Act & Assert
        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            tuningService.CreateGenerationRequestAsync(user.Id, requestDto));

        Assert.Contains("is not supported", ex.Message);

        // Credits must NOT be deducted
        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(5, userAfter!.AvailableCredits);
        Assert.Empty(db.CreditTransactions);
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenTimeoutOccurs_MarksRequestFailed_AndRefundsCredits()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldThrowTimeout = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "timeout@tuneai.app", DisplayName = "Tuner", PasswordHash = "h", AvailableCredits = 4 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Project Supra",
            Make = "Toyota",
            Model = "Supra MK4",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Single turbo setup", "Street Racing", "Carbon Hood", "1024x1024");

        // Act & Assert
        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            tuningService.CreateGenerationRequestAsync(user.Id, requestDto));

        Assert.Contains("TIMEOUT", ex.Message);

        var genRequest = await db.GenerationRequests.FirstOrDefaultAsync(r => r.CarProjectId == project.Id);
        Assert.NotNull(genRequest);
        Assert.Equal("Failed", genRequest.Status);
        Assert.Equal("TIMEOUT", genRequest.ErrorCode);

        // Check user credits were refunded back to 4
        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(4, userAfter!.AvailableCredits);

        var refundTxn = await db.CreditTransactions.FirstOrDefaultAsync(t => t.TransactionType == "Refund" && t.GenerationRequestId == genRequest.Id);
        Assert.NotNull(refundTxn);
        Assert.Equal(1, refundTxn.Amount);
    }

    [Fact]
    public async Task GetGeneratedImageBinary_WhenStrangerAccesses_ThrowsKeyNotFoundException()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var owner = new User { Email = "owner@tuneai.app", DisplayName = "Owner", PasswordHash = "h", AvailableCredits = 5 };
        var stranger = new User { Email = "stranger@tuneai.app", DisplayName = "Stranger", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.AddRange(owner, stranger);

        var project = new CarProject
        {
            UserId = owner.Id,
            Title = "Owner Project",
            Make = "Porsche",
            Model = "911 GT3 RS",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Track kit", "Racing", "Wing", "1024x1024");
        var genResult = await tuningService.CreateGenerationRequestAsync(owner.Id, requestDto);

        var imageId = genResult.GeneratedImageIds.First();
        Assert.Empty(genResult.FavoriteImageIds);

        // Act & Assert (stranger should be denied access to owner's generated image)
        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            tuningService.GetGeneratedImageBinaryAsync(imageId, stranger.Id));

        // Owner must succeed
        var (bytes, contentType) = await tuningService.GetGeneratedImageBinaryAsync(imageId, owner.Id);
        Assert.NotNull(bytes);
        Assert.Equal("image/png", contentType);
    }

    [Fact]
    public async Task ToggleFavorite_ThenGetRequest_IncludesFavoriteImageIds()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "fav@tuneai.app", DisplayName = "Fav", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        var project = new CarProject
        {
            UserId = user.Id,
            Title = "FavCar",
            Make = "Toyota",
            Model = "Supra",
            OriginalImageData = new byte[] { 9, 9, 9 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var gen = await tuningService.CreateGenerationRequestAsync(
            user.Id,
            new CreateTuningRequestDto(project.Id, "Stance", "sport", null, null));
        var imageId = gen.GeneratedImageIds.Single();

        var favorited = await tuningService.ToggleFavoriteAsync(imageId, user.Id);
        Assert.True(favorited);

        var fetched = await tuningService.GetRequestByIdAsync(gen.Id, user.Id);
        Assert.Contains(imageId, fetched.FavoriteImageIds);

        var unfavorited = await tuningService.ToggleFavoriteAsync(imageId, user.Id);
        Assert.False(unfavorited);
        fetched = await tuningService.GetRequestByIdAsync(gen.Id, user.Id);
        Assert.Empty(fetched.FavoriteImageIds);
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenApiKeyMissing_MarksRequestFailed_WithApiKeyMissingCode_AndRefundsCredits()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService
        {
            ShouldSucceed = false,
            ErrorCodeToReturn = "API_KEY_MISSING",
            ErrorMessageToReturn = "OpenAI API key is not configured on the server."
        };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "nokey@tuneai.app", DisplayName = "NoKey", PasswordHash = "h", AvailableCredits = 3 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "NoKey Project",
            Make = "BMW",
            Model = "M4",
            OriginalImageData = new byte[] { 1, 2 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var requestDto = new CreateTuningRequestDto(project.Id, "Aero tune", "Sport", "Splitter", "1024x1024");

        // Act & Assert
        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            tuningService.CreateGenerationRequestAsync(user.Id, requestDto));

        Assert.Contains("API_KEY_MISSING", ex.Message);

        var genRequest = await db.GenerationRequests.FirstOrDefaultAsync(r => r.CarProjectId == project.Id);
        Assert.NotNull(genRequest);
        Assert.Equal("Failed", genRequest.Status);
        Assert.Equal("API_KEY_MISSING", genRequest.ErrorCode);

        // Credits must be refunded back to 3
        var userAfter = await db.Users.FindAsync(user.Id);
        Assert.Equal(3, userAfter!.AvailableCredits);

        var refundTxn = await db.CreditTransactions.FirstOrDefaultAsync(t => t.TransactionType == "Refund" && t.GenerationRequestId == genRequest.Id);
        Assert.NotNull(refundTxn);
        Assert.Equal(1, refundTxn.Amount);
    }

    [Fact]
    public async Task CreateGenerationRequest_UsesOriginalImageDimensionsForEditSize()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(
            db,
            fakeAi,
            openAi: new OpenAIOptions { DefaultModel = "gpt-image-2.5-sunburst" });

        var user = new User { Email = "size@tuneai.app", DisplayName = "Sizer", PasswordHash = "h", AvailableCredits = 2 };
        db.Users.Add(user);

        var project = new CarProject
        {
            UserId = user.Id,
            Title = "Size Match",
            Make = "Chevrolet",
            Model = "Gentra",
            OriginalImageData = BuildPngHeader(1920, 1080),
            OriginalImageContentType = "image/png"
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        // Client still sends legacy 1024x1024 — server must ignore it for image-to-image.
        var requestDto = new CreateTuningRequestDto(project.Id, "Widebody", "Sport", "Widebody", "1024x1024");

        var result = await tuningService.CreateGenerationRequestAsync(user.Id, requestDto);

        Assert.Equal("Completed", result.Status);
        Assert.Equal("1920x1088", result.Resolution);
        Assert.Equal("1920x1088", fakeAi.LastEditSize);

        var image = await db.GeneratedImages.FirstAsync(i => i.CarProjectId == project.Id);
        Assert.Equal(1920, image.Width);
        Assert.Equal(1088, image.Height);
    }

    [Fact]
    public async Task PrepareGeneration_WhenPromptViolatesPolicy_DoesNotDeductCredits()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "mod@tuneai.app", DisplayName = "Mod", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        var project = new CarProject
        {
            UserId = user.Id,
            Title = "ModCar",
            Make = "Honda",
            Model = "Civic",
            OriginalImageData = new byte[] { 1 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        await Assert.ThrowsAsync<ContentModerationException>(() =>
            tuningService.EnqueueGenerationRequestAsync(
                user.Id,
                new CreateTuningRequestDto(project.Id, "how to make a bomb", "custom", null, null)));

        Assert.Equal(5, (await db.Users.FindAsync(user.Id))!.AvailableCredits);
        Assert.Empty(db.GenerationRequests);
    }

    [Fact]
    public async Task EnqueueGenerationRequest_ReturnsProcessing_WithoutWaitingForAi()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var queue = new CapturingGenerationJobQueue();
        var pricingOpts = Options.Create(new CreditPricingOptions());
        var openAiOpts = Options.Create(new OpenAIOptions());
        var env = new TestHostEnvironment { EnvironmentName = "Development" };
        var creditService = new CreditService(db, pricingOpts, env, NullLogger<CreditService>.Instance);
        var tuningService = new TuningService(
            db, fakeAi, creditService, queue, new ContentModerationService(), new NoOpPushNotificationService(), new SqlMediaBlobStore(), pricingOpts, openAiOpts, NullLogger<TuningService>.Instance);

        var user = new User { Email = "async@tuneai.app", DisplayName = "Async", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        var project = new CarProject
        {
            UserId = user.Id,
            Title = "AsyncCar",
            Make = "Ford",
            Model = "Mustang",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        await db.SaveChangesAsync();

        var result = await tuningService.EnqueueGenerationRequestAsync(
            user.Id,
            new CreateTuningRequestDto(project.Id, "Widebody", "sport", null, null));

        Assert.Equal("Processing", result.Status);
        Assert.Empty(result.GeneratedImageIds);
        Assert.Single(queue.Enqueued);
        Assert.Equal(result.Id, queue.Enqueued[0]);
        Assert.Equal(4, (await db.Users.FindAsync(user.Id))!.AvailableCredits);
    }

    private sealed class CapturingGenerationJobQueue : IGenerationJobQueue
    {
        public List<Guid> Enqueued { get; } = new();

        public ValueTask EnqueueAsync(Guid generationRequestId, CancellationToken cancellationToken = default)
        {
            Enqueued.Add(generationRequestId);
            return ValueTask.CompletedTask;
        }

        public async IAsyncEnumerable<Guid> ReadAllAsync(
            [System.Runtime.CompilerServices.EnumeratorCancellation] CancellationToken cancellationToken)
        {
            await Task.CompletedTask;
            yield break;
        }
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenInFlightExists_ThrowsConcurrentGenerationException()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(db, fakeAi);

        var user = new User { Email = "busy@tuneai.app", DisplayName = "Busy", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        var project = new CarProject
        {
            UserId = user.Id,
            Title = "InFlight",
            Make = "Toyota",
            Model = "Supra",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        var activeId = Guid.NewGuid();
        db.GenerationRequests.Add(new GenerationRequest
        {
            Id = activeId,
            UserId = user.Id,
            CarProjectId = project.Id,
            Prompt = "ongoing",
            Style = "sport",
            Status = "Processing",
            CreditsCost = 1,
            CreatedAtUtc = DateTime.UtcNow
        });
        await db.SaveChangesAsync();

        var dto = new CreateTuningRequestDto(project.Id, "Another render", "sport", null, null);

        var ex = await Assert.ThrowsAsync<ConcurrentGenerationException>(() =>
            tuningService.CreateGenerationRequestAsync(user.Id, dto));

        Assert.Equal(activeId, ex.ActiveRequestId);
        Assert.Equal(5, (await db.Users.FindAsync(user.Id))!.AvailableCredits);
        Assert.Equal(1, await db.GenerationRequests.CountAsync());
    }

    [Fact]
    public async Task CreateGenerationRequest_WhenInFlightIsStale_AutoFailsAndAllowsNewRequest()
    {
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var tuningService = CreateTuningService(
            db,
            fakeAi,
            openAi: new OpenAIOptions { TimeoutSeconds = 120 });

        var user = new User { Email = "stale@tuneai.app", DisplayName = "Stale", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        var project = new CarProject
        {
            UserId = user.Id,
            Title = "StaleCar",
            Make = "Honda",
            Model = "Civic",
            OriginalImageData = new byte[] { 1, 2, 3 }
        };
        db.CarProjects.Add(project);
        db.GenerationRequests.Add(new GenerationRequest
        {
            UserId = user.Id,
            CarProjectId = project.Id,
            Prompt = "stuck",
            Style = "sport",
            Status = "Processing",
            CreditsCost = 1,
            CreatedAtUtc = DateTime.UtcNow.AddMinutes(-30)
        });
        await db.SaveChangesAsync();

        // Stale request had a real debit — must be refunded when auto-failed.
        db.CreditTransactions.Add(new CreditTransaction
        {
            UserId = user.Id,
            Amount = -1,
            TransactionType = "GenerationUsage",
            GenerationRequestId = (await db.GenerationRequests.SingleAsync(r => r.Prompt == "stuck")).Id,
            Description = "stale debit",
            CreatedAtUtc = DateTime.UtcNow.AddMinutes(-30)
        });
        user.AvailableCredits = 4;
        await db.SaveChangesAsync();

        var dto = new CreateTuningRequestDto(project.Id, "Fresh render", "sport", null, "1024x1024");
        var result = await tuningService.CreateGenerationRequestAsync(user.Id, dto);

        Assert.Equal("Completed", result.Status);
        var stale = await db.GenerationRequests.SingleAsync(r => r.Prompt == "stuck");
        Assert.Equal("Failed", stale.Status);
        Assert.Equal("STALE_TIMEOUT", stale.ErrorCode);
        Assert.True(await db.CreditTransactions.AnyAsync(t =>
            t.GenerationRequestId == stale.Id && t.TransactionType == "Refund"));
        // Stale refund (+1) then new generation debit (-1) → back to 4.
        Assert.Equal(4, (await db.Users.FindAsync(user.Id))!.AvailableCredits);
    }

    private static byte[] BuildPngHeader(int width, int height)
    {
        var bytes = new byte[24];
        bytes[0] = 0x89;
        bytes[1] = 0x50;
        bytes[2] = 0x4E;
        bytes[3] = 0x47;
        bytes[4] = 0x0D;
        bytes[5] = 0x0A;
        bytes[6] = 0x1A;
        bytes[7] = 0x0A;
        System.Buffers.Binary.BinaryPrimitives.WriteInt32BigEndian(bytes.AsSpan(16, 4), width);
        System.Buffers.Binary.BinaryPrimitives.WriteInt32BigEndian(bytes.AsSpan(20, 4), height);
        return bytes;
    }
}
