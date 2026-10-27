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

public class TuningServiceTests
{
    private class FakeOpenAIService : IOpenAIService
    {
        public bool ShouldSucceed { get; set; } = true;
        public bool ShouldThrowTimeout { get; set; } = false;
        public string? ErrorCodeToReturn { get; set; } = "content_policy_violation";
        public string? ErrorMessageToReturn { get; set; } = "Prompt violated safety guidelines.";
        public byte[] GeneratedBytes { get; set; } = new byte[] { 0x89, 0x50, 0x4E, 0x47 }; // PNG magic bytes

        public Task<OpenAIGenerationResult> EditImageAsync(OpenAIImageEditRequest request, CancellationToken cancellationToken = default)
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
        return new TuningService(db, aiService, creditService, pricingOpts, openAiOpts, NullLogger<TuningService>.Instance);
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

        // Act & Assert (stranger should be denied access to owner's generated image)
        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            tuningService.GetGeneratedImageBinaryAsync(imageId, stranger.Id));

        // Owner must succeed
        var (bytes, contentType) = await tuningService.GetGeneratedImageBinaryAsync(imageId, owner.Id);
        Assert.NotNull(bytes);
        Assert.Equal("image/png", contentType);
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
}
