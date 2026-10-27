namespace TuneAI.Backend.Configuration;

public class OpenAIOptions
{
    public const string SectionName = "OpenAI";

    /// <summary>
    /// OpenAI API Key. Should be supplied via User Secrets or environment variable in production.
    /// NEVER commit actual production keys to source control.
    /// </summary>
    public string ApiKey { get; set; } = string.Empty;

    public string BaseUrl { get; set; } = "https://api.openai.com/v1/";

    /// <summary>
    /// Supported image-to-image and editing models (e.g. gpt-image-2.5-sunburst, gpt-image-2, dall-e-2)
    /// </summary>
    public string DefaultModel { get; set; } = "gpt-image-2.5-sunburst";

    public string DefaultSize { get; set; } = "1024x1024";

    public string DefaultQuality { get; set; } = "standard";

    public int TimeoutSeconds { get; set; } = 120;
}
