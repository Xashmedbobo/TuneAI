namespace TuneAI.Backend.Configuration;

public class RateLimitingOptions
{
    public const string SectionName = "RateLimiting";

    /// <summary>Global fixed-window limit per client IP (requests per window).</summary>
    public int GlobalPermitLimit { get; set; } = 120;

    /// <summary>Window length in seconds for the global limiter.</summary>
    public int GlobalWindowSeconds { get; set; } = 60;

    /// <summary>Login/register/refresh limit per client IP.</summary>
    public int AuthPermitLimit { get; set; } = 20;

    public int AuthWindowSeconds { get; set; } = 60;

    /// <summary>AI generate limit per authenticated user (falls back to IP).</summary>
    public int GeneratePermitLimit { get; set; } = 6;

    public int GenerateWindowSeconds { get; set; } = 60;
}
