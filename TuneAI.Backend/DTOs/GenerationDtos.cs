namespace TuneAI.Backend.DTOs;

public record CreateGenerationRequestDto(
    Guid UserId,
    Guid CarProjectId,
    string Prompt,
    string Style,
    string? TargetParts,
    string? Resolution
);

public record GenerationRequestDto(
    Guid Id,
    Guid CarProjectId,
    Guid UserId,
    string Prompt,
    string Style,
    string? TargetParts,
    string Resolution,
    string Status,
    string OpenAiModel,
    string? ErrorCode,
    string? ErrorMessage,
    int CreditsCost,
    DateTime CreatedAtUtc,
    DateTime? CompletedAtUtc,
    List<Guid>? GeneratedImageIds
);

public record GeneratedImageMetadataDto(
    Guid Id,
    Guid GenerationRequestId,
    Guid CarProjectId,
    string ContentType,
    long SizeBytes,
    int Width,
    int Height,
    string? RevisedPrompt,
    bool IsFavorite,
    DateTime CreatedAtUtc
);
