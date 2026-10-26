namespace TuneAI.Backend.Configuration;

public class OpenAIOptions
{
    public const string SectionName = "OpenAI";

    /// <summary>
    /// OpenAI API Key. Should be supplied via User Secrets or environment variable in production.
    /// NEVER commit actual keys to source control.
    /// </summary>
    public string ApiKey { get; set; } = string.Empty;

    public string BaseUrl { get; set; } = "https://api.openai.com/v1/";

    public string DefaultModel { get; set; } = "dall-e-3";

    public string DefaultQuality { get; set; } = "standard";

    public string DefaultSize { get; set; } = "1024x1024";

    public int TimeoutSeconds { get; set; } = 120;
}
