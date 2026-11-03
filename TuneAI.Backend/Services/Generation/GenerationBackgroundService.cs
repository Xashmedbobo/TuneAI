using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Generation;

/// <summary>
/// Processes AI image generations off the HTTP request thread.
/// </summary>
public sealed class GenerationBackgroundService : BackgroundService
{
    private readonly IGenerationJobQueue _queue;
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<GenerationBackgroundService> _logger;

    public GenerationBackgroundService(
        IGenerationJobQueue queue,
        IServiceScopeFactory scopeFactory,
        ILogger<GenerationBackgroundService> logger)
    {
        _queue = queue;
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("Generation background worker started.");

        await foreach (var requestId in _queue.ReadAllAsync(stoppingToken))
        {
            try
            {
                using var scope = _scopeFactory.CreateScope();
                var tuning = scope.ServiceProvider.GetRequiredService<ITuningService>();
                await tuning.ProcessQueuedGenerationAsync(requestId, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Unhandled error processing generation request {RequestId}.", requestId);
            }
        }

        _logger.LogInformation("Generation background worker stopped.");
    }
}
