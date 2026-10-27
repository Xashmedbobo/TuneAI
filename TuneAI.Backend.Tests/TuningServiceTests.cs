using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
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
        public string? ErrorCodeToReturn { get; set; } = "content_policy_violation";
        public string? ErrorMessageToReturn { get; set; } = "Prompt violated safety guidelines.";
        public byte[] GeneratedBytes { get; set; } = new byte[] { 0x89, 0x50, 0x4E, 0x47 }; // PNG magic bytes

        public Task<OpenAIGenerationResult> EditImageAsync(OpenAIImageEditRequest request, CancellationToken cancellationToken = default)
        {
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

    [Fact]
    public async Task CreateGenerationRequest_WhenAISucceeds_CompletesRequest_AndSavesImage()
    {
        // Arrange
        using var db = CreateDbContext();
        var fakeAi = new FakeOpenAIService { ShouldSucceed = true };
        var creditService = new CreditService(db, NullLogger<CreditService>.Instance);
        var tuningService = new TuningService(db, fakeAi, creditService, NullLogger<TuningService>.Instance);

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
        var creditService = new CreditService(db, NullLogger<CreditService>.Instance);
        var tuningService = new TuningService(db, fakeAi, creditService, NullLogger<TuningService>.Instance);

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
}
