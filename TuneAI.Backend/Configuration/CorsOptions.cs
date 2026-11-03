namespace TuneAI.Backend.Configuration;

public class CorsOptions
{
    public const string SectionName = "Cors";

    /// <summary>
    /// Explicit browser origins allowed in non-Development environments.
    /// Mobile native clients do not use CORS; leave empty to deny browser cross-origin calls.
    /// Example: https://app.tuneai.example, https://admin.tuneai.example
    /// </summary>
    public string[] AllowedOrigins { get; set; } = Array.Empty<string>();
}
