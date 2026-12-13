using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;

namespace TuneAI.Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
[AllowAnonymous]
public class HealthController : ControllerBase
{
    private readonly TuneAIDbContext _db;
    private readonly OpenAIOptions _openAi;

    public HealthController(TuneAIDbContext db, IOptions<OpenAIOptions> openAi)
    {
        _db = db;
        _openAi = openAi.Value;
    }

    /// <summary>
    /// Liveness + dependency readiness. Does not call OpenAI (no billed probe).
    /// Returns 200 when the process is up; body reports per-check status.
    /// </summary>
    [HttpGet]
    public async Task<IActionResult> Get(CancellationToken ct)
    {
        var dbOk = false;
        string? dbError = null;
        try
        {
            dbOk = await _db.Database.CanConnectAsync(ct);
            if (!dbOk)
            {
                dbError = "Database reported unreachable.";
            }
        }
        catch (Exception ex)
        {
            dbError = ex.GetType().Name;
        }

        var apiKeyConfigured = !string.IsNullOrWhiteSpace(_openAi.ApiKey);
        var openAiStatus = apiKeyConfigured
            ? "Configured"
            : (_openAi.UseLocalMockWhenApiKeyMissing ? "MockFallback" : "Missing");

        var overall = dbOk ? "Healthy" : "Degraded";

        var payload = new
        {
            service = "TuneAI.Backend",
            status = overall,
            timestampUtc = DateTime.UtcNow,
            version = "1.0.0",
            checks = new
            {
                database = new { status = dbOk ? "Healthy" : "Unhealthy", error = dbError },
                openAi = new
                {
                    status = openAiStatus,
                    model = _openAi.DefaultModel,
                    // Never expose key material — only presence.
                    apiKeyConfigured
                }
            }
        };

        // Orchestrators should restart / stop routing when the database is unreachable.
        return dbOk ? Ok(payload) : StatusCode(StatusCodes.Status503ServiceUnavailable, payload);
    }
}
