namespace TuneAI.Backend.Services.Interfaces;

public interface IPushNotificationService
{
    Task RegisterDeviceAsync(Guid userId, string deviceToken, string platform, CancellationToken ct = default);

    Task UnregisterDeviceAsync(Guid userId, string deviceToken, CancellationToken ct = default);

    /// <summary>Best-effort push to all of the user's registered devices.</summary>
    Task SendToUserAsync(Guid userId, string title, string body, CancellationToken ct = default);
}
