namespace TuneAI.Backend.Configuration;

public class AdminSetupOptions
{
    public const string SectionName = "AdminSetup";

    /// <summary>
    /// Shared secret required by POST /api/auth/setup-admin.
    /// Leave empty only for local Development bootstrap; production must set a strong value via secrets.
    /// </summary>
    public string SetupSecret { get; set; } = string.Empty;
}
