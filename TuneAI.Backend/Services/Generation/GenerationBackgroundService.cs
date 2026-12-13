using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Generation;

/// <summary>
/// Processes AI image generations off the HTTP request thread.
/// On startup, re-queues recent in-flight jobs lost from the in-memory channel after a restart.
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

        try
        {
            await RecoverInFlightJobsAsync(stoppingToken);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Failed to recover in-flight generation jobs on startup.");
        }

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

    private async Task RecoverInFlightJobsAsync(CancellationToken ct)
    {
        using var scope = _scopeFactory.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<TuneAIDbContext>();
        var openAi = scope.ServiceProvider.GetRequiredService<IOptions<OpenAIOptions>>().Value
                     ?? new OpenAIOptions();
        var creditService = scope.ServiceProvider.GetRequiredService<ICreditService>();

        var timeoutSeconds = openAi.TimeoutSeconds > 0 ? openAi.TimeoutSeconds : 120;
        var staleBeforeUtc = DateTime.UtcNow.AddSeconds(-Math.Max(timeoutSeconds * 2, 300));

        var inFlight = await db.GenerationRequests
            .Where(r => r.Status == "Pending" || r.Status == "Processing")
            .OrderBy(r => r.CreatedAtUtc)
            .ToListAsync(ct);

        if (inFlight.Count == 0)
        {
            return;
        }

        var requeued = 0;
        var failedStale = 0;

        foreach (var request in inFlight)
        {
            if (request.CreatedAtUtc < staleBeforeUtc)
            {
                request.Status = "Failed";
                request.ErrorCode = "STALE_TIMEOUT";
                request.ErrorMessage = "Previous generation timed out and was cancelled after restart.";
                request.CompletedAtUtc = DateTime.UtcNow;
                await db.SaveChangesAsync(ct);

                await creditService.RefundGenerationIfDebitedAsync(
                    request.UserId,
                    request.CreditsCost,
                    request.Id,
                    $"Refund for failed generation request {request.Id}: [STALE_TIMEOUT]",
                    ct);

                failedStale++;
                continue;
            }

            await _queue.EnqueueAsync(request.Id, ct);
            requeued++;
        }

        _logger.LogInformation(
            "Startup recovery: re-queued {Requeued} in-flight generation(s), auto-failed {Stale} stale request(s).",
            requeued,
            failedStale);
    }
}
