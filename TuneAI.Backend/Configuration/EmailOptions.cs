namespace TuneAI.Backend.Configuration;

public class EmailOptions
{
    public const string SectionName = "Email";

    /// <summary>
    /// When false (default), messages are logged only — set SMTP fields before enabling.
    /// </summary>
    public bool Enabled { get; set; }

    public string? SmtpHost { get; set; }
    public int SmtpPort { get; set; } = 587;
    public bool UseSsl { get; set; } = true;
    public string? SmtpUser { get; set; }
    public string? SmtpPassword { get; set; }
    public string FromAddress { get; set; } = "noreply@tuneai.local";
    public string FromDisplayName { get; set; } = "TuneAI";
}
