using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

/// <summary>
/// Stores device tokens and delivers push. Without Push:Enabled + provider credentials,
/// delivery is logged only (in-app notifications still work).
/// </summary>
public sealed class PushNotificationService : IPushNotificationService
{
    private readonly TuneAIDbContext _db;
    private readonly PushOptions _options;
    private readonly ILogger<PushNotificationService> _logger;

    public PushNotificationService(
        TuneAIDbContext db,
        IOptions<PushOptions> options,
        ILogger<PushNotificationService> logger)
    {
        _db = db;
        _options = options.Value ?? new PushOptions();
        _logger = logger;
    }

    public async Task RegisterDeviceAsync(Guid userId, string deviceToken, string platform, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(deviceToken))
        {
            throw new ArgumentException("Device token is required.");
        }

        var token = deviceToken.Trim();
        var plat = string.IsNullOrWhiteSpace(platform) ? "unknown" : platform.Trim().ToLowerInvariant();
        if (plat.Length > 20) plat = plat[..20];

        var existing = await _db.PushDevices
            .FirstOrDefaultAsync(d => d.DeviceToken == token, ct);

        if (existing != null)
        {
            existing.UserId = userId;
            existing.Platform = plat;
            existing.LastSeenAtUtc = DateTime.UtcNow;
        }
        else
        {
            _db.PushDevices.Add(new PushDevice
            {
                UserId = userId,
                DeviceToken = token,
                Platform = plat,
                CreatedAtUtc = DateTime.UtcNow,
                LastSeenAtUtc = DateTime.UtcNow
            });
        }

        await _db.SaveChangesAsync(ct);
        _logger.LogInformation("Registered push device for user {UserId} ({Platform})", userId, plat);
    }

    public async Task UnregisterDeviceAsync(Guid userId, string deviceToken, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(deviceToken)) return;

        var token = deviceToken.Trim();
        var rows = await _db.PushDevices
            .Where(d => d.UserId == userId && d.DeviceToken == token)
            .ToListAsync(ct);

        if (rows.Count == 0) return;

        _db.PushDevices.RemoveRange(rows);
        await _db.SaveChangesAsync(ct);
    }

    public async Task SendToUserAsync(Guid userId, string title, string body, CancellationToken ct = default)
    {
        var devices = await _db.PushDevices
            .AsNoTracking()
            .Where(d => d.UserId == userId)
            .ToListAsync(ct);

        if (devices.Count == 0)
        {
            _logger.LogDebug("No push devices for user {UserId}; skip push.", userId);
            return;
        }

        if (!_options.Enabled || string.IsNullOrWhiteSpace(_options.FcmServerKey))
        {
            _logger.LogInformation(
                "Push stub (not enabled): would notify {Count} device(s) for user {UserId}: {Title} — {Body}",
                devices.Count,
                userId,
                title,
                body);
            return;
        }

        // Provider HTTP wiring (FCM HTTP v1 / APNs) is intentionally deferred until store credentials exist.
        _logger.LogWarning(
            "Push:Enabled is true but outbound FCM/APNs client is not implemented yet. Tokens registered: {Count}.",
            devices.Count);
        await Task.CompletedTask;
    }
}
