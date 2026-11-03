using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface ITuningService
{
    List<TuningStyleOptionDto> GetTuningStyles();

    /// <summary>Synchronous generate (unit tests / legacy). Runs OpenAI on the calling thread.</summary>
    Task<TuningRequestDto> CreateGenerationRequestAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct = default);

    /// <summary>Accepts the job, deducts credits, returns Processing immediately; worker finishes AI work.</summary>
    Task<TuningRequestDto> EnqueueGenerationRequestAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct = default);

    /// <summary>Background worker entry — completes a Processing request.</summary>
    Task ProcessQueuedGenerationAsync(Guid generationRequestId, CancellationToken ct = default);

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
