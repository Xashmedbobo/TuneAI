namespace TuneAI.Backend.Services.Interfaces;

public record OpenAIGenerationRequest(
    string Prompt,
    string? Model = null,
    string? Size = null,
    string? Quality = null
);

public record OpenAIImageEditRequest(
    byte[] ImageBytes,
    string ImageContentType,
    string Prompt,
    string? Model = null,
    string? Size = null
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
    /// <summary>
    /// Executes real image-to-image tuning edits using OpenAI Images API (/v1/images/edits) with multipart/form-data.
    /// </summary>
    Task<OpenAIGenerationResult> EditImageAsync(OpenAIImageEditRequest request, CancellationToken cancellationToken = default);

    /// <summary>
    /// Executes text-to-image concept generation for projects without base vehicle photos (/v1/images/generations).
    /// </summary>
    Task<OpenAIGenerationResult> GenerateImageAsync(OpenAIGenerationRequest request, CancellationToken cancellationToken = default);
}
