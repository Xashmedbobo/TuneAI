using System.Text.RegularExpressions;

namespace TuneAI.Backend.Configuration;

public class OpenAIOptions
{
    public const string SectionName = "OpenAI";

    private static readonly Regex ApiKeyScrubberRegex = new(@"sk-[a-zA-Z0-9_\-]{20,}", RegexOptions.Compiled);

    /// <summary>
    /// Officially documented OpenAI image models known to support the Image API and Image Edits.
    /// </summary>
    public static readonly HashSet<string> DocumentedEditModels = new(StringComparer.OrdinalIgnoreCase)
    {
        "gpt-image-2.5-sunburst",
        "gpt-image-2.5-flare",
        "gpt-image-1.5",
        "dall-e-2"
    };

    /// <summary>
    /// OpenAI API Key. Should be supplied via User Secrets or environment variable in production.
    /// NEVER commit actual production keys to source control.
    /// </summary>
    public string ApiKey { get; set; } = string.Empty;

    public string BaseUrl { get; set; } = "https://api.openai.com/v1/";

    /// <summary>
    /// Documented default image-to-image editing model. Default: gpt-image-2.5-sunburst.
    /// </summary>
    public string DefaultModel { get; set; } = "gpt-image-2.5-sunburst";

    public string DefaultSize { get; set; } = "1024x1024";

    public string DefaultQuality { get; set; } = "standard";

    public int TimeoutSeconds { get; set; } = 120;

    /// <summary>
    /// When true and ApiKey is empty, returns a local mock image so Development can run without OpenAI.
    /// Must stay false outside local Development.
    /// </summary>
    public bool UseLocalMockWhenApiKeyMissing { get; set; } = false;

    /// <summary>
    /// Validates whether the given model is officially recognized or supported for image editing.
    /// </summary>
    public static bool IsModelSupported(string? model)
    {
        if (string.IsNullOrWhiteSpace(model)) return false;
        var trimmed = model.Trim();
        return DocumentedEditModels.Contains(trimmed);
    }

    /// <summary>
    /// Removes any leaked OpenAI API keys or credentials from error messages before sending to clients.
    /// </summary>
    public static string SanitizeErrorMessage(string? rawMessage)
    {
        if (string.IsNullOrWhiteSpace(rawMessage))
        {
            return "An error occurred during AI processing.";
        }

        var scrubbed = ApiKeyScrubberRegex.Replace(rawMessage, "[REDACTED_API_KEY]");
        return scrubbed.Trim();
    }
}
