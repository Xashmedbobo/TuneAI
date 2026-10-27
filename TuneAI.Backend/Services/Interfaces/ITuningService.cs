using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface ITuningService
{
    List<TuningStyleOptionDto> GetTuningStyles();

    Task<TuningRequestDto> CreateGenerationRequestAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct = default);

    Task<TuningRequestDto> GetRequestByIdAsync(Guid requestId, Guid userId, CancellationToken ct = default);

    Task<PagedResultDto<TuningRequestDto>> GetUserHistoryAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default);

    Task<(byte[]? Bytes, string ContentType)> GetGeneratedImageBinaryAsync(
        Guid imageId,
        Guid userId,
        CancellationToken ct = default);

    Task<bool> ToggleFavoriteAsync(Guid imageId, Guid userId, CancellationToken ct = default);
}
