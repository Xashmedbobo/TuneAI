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
        "gpt-image-2.5-sunburst-2026-09-08",
        "gpt-image-2.5-flare",
        "gpt-image-2.5-flare-2026-09-08",
        "gpt-image-2",
        "gpt-image-2-2026-04-21",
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

    /// <summary>
    /// Default image quality. GPT image models use low|medium|high|auto; DALL·E uses standard|hd.
    /// </summary>
    public string DefaultQuality { get; set; } = "auto";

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
    /// GPT image family always returns base64 and rejects the legacy <c>response_format</c> parameter.
    /// </summary>
    public static bool IsGptImageModel(string? model)
    {
        if (string.IsNullOrWhiteSpace(model)) return false;
        return model.Trim().StartsWith("gpt-image", StringComparison.OrdinalIgnoreCase);
    }

    /// <summary>
    /// <c>response_format</c> is only accepted by DALL·E models. GPT image models always return b64_json.
    /// </summary>
    public static bool SupportsResponseFormat(string? model) =>
        !string.IsNullOrWhiteSpace(model)
        && model.Trim().StartsWith("dall-e", StringComparison.OrdinalIgnoreCase);

    /// <summary>
    /// Maps quality to values accepted by the target model family.
    /// </summary>
    public static string ResolveQuality(string model, string? requestedQuality, string defaultQuality)
    {
        var quality = string.IsNullOrWhiteSpace(requestedQuality) ? defaultQuality : requestedQuality.Trim();
        if (IsGptImageModel(model))
        {
            // Legacy DALL·E values are invalid for GPT image models.
            if (quality.Equals("standard", StringComparison.OrdinalIgnoreCase)
                || quality.Equals("hd", StringComparison.OrdinalIgnoreCase))
            {
                return "auto";
            }

            return quality;
        }

        if (quality.Equals("auto", StringComparison.OrdinalIgnoreCase)
            || quality.Equals("low", StringComparison.OrdinalIgnoreCase)
            || quality.Equals("medium", StringComparison.OrdinalIgnoreCase)
            || quality.Equals("high", StringComparison.OrdinalIgnoreCase))
        {
            return "standard";
        }

        return quality;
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
