namespace TuneAI.Backend.DTOs;

public record CreateCarProjectDto(
    string Title,
    string Make,
    string Model,
    int? Year,
    string? Notes
);

public record UpdateCarProjectDto(
    string? Title,
    string? Make,
    string? Model,
    int? Year,
    string? Notes,
    bool? IsArchived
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
    bool IsArchived,
    DateTime CreatedAtUtc,
    DateTime UpdatedAtUtc
);

public record PagedResultDto<T>(
    List<T> Items,
    int TotalCount,
    int PageNumber,
    int PageSize,
    int TotalPages
);
