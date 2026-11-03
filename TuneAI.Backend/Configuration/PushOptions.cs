namespace TuneAI.Backend.Configuration;

public class PushOptions
{
    public const string SectionName = "Push";

    /// <summary>
    /// When false (default), push is logged only — wire FCM/APNs credentials before enabling.
    /// </summary>
    public bool Enabled { get; set; } = false;

    /// <summary>Optional FCM server key / HTTP v1 placeholder for future wiring.</summary>
    public string? FcmServerKey { get; set; }
}
