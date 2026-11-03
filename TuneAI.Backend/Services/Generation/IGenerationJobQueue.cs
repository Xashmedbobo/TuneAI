namespace TuneAI.Backend.Services.Generation;

public interface IGenerationJobQueue
{
    ValueTask EnqueueAsync(Guid generationRequestId, CancellationToken cancellationToken = default);
    IAsyncEnumerable<Guid> ReadAllAsync(CancellationToken cancellationToken);
}
