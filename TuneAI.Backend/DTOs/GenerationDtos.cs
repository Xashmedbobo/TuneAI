namespace TuneAI.Backend.DTOs;

public record CreateTuningRequestDto(
    Guid CarProjectId,
    string Prompt,
    string Style,
    string? TargetParts,
    string? Resolution
);

public record TuningRequestDto(
    Guid Id,
    Guid CarProjectId,
    Guid UserId,
    string Prompt,
    string Style,
    string? TargetParts,
    string Resolution,
    string RequestMode,
    string Status,
    string OpenAiModel,
    string? ErrorCode,
    string? ErrorMessage,
    int CreditsCost,
    DateTime CreatedAtUtc,
    DateTime? CompletedAtUtc,
    List<Guid> GeneratedImageIds,
    List<Guid> FavoriteImageIds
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

public record TuningStyleOptionDto(
    string Id,
    string Name,
    string Description,
    string Category,
    string PromptEnhancement
);
