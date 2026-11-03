namespace TuneAI.Backend.Data.Entities;

public class PushDevice
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    /// <summary>FCM / APNs device token (or local stub token in Development).</summary>
    public string DeviceToken { get; set; } = string.Empty;
    /// <summary>android | ios | web | unknown</summary>
    public string Platform { get; set; } = "unknown";
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime LastSeenAtUtc { get; set; } = DateTime.UtcNow;

    public User? User { get; set; }
}
