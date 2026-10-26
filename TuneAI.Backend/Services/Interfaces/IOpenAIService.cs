namespace TuneAI.Backend.Services.Interfaces;

public record OpenAIGenerationRequest(
    string Prompt,
    string? Model = null,
    string? Size = null,
    string? Quality = null
);

public record OpenAIGenerationResult(
    bool IsSuccess,
    byte[]? ImageBytes = null,
    string? RevisedPrompt = null,
    string? ErrorCode = null,
    string? ErrorMessage = null
);

public interface IOpenAIService
{
    Task<OpenAIGenerationResult> GenerateImageAsync(OpenAIGenerationRequest request, CancellationToken cancellationToken = default);
}
