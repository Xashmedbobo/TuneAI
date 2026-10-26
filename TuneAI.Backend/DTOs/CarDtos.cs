namespace TuneAI.Backend.DTOs;

public record CreateCarProjectDto(
    Guid UserId,
    string Title,
    string Make,
    string Model,
    int? Year,
    string? Notes
);

public record CarProjectDto(
    Guid Id,
    Guid UserId,
    string Title,
    string Make,
    string Model,
    int? Year,
    bool HasOriginalImage,
    string? OriginalImageContentType,
    long? OriginalImageSizeBytes,
    string? Notes,
    DateTime CreatedAtUtc,
    DateTime UpdatedAtUtc
);
