using System.Text.RegularExpressions;
using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

/// <summary>
/// Local pre-flight moderation for tuning prompts (complements OpenAI safety).
/// Intentionally conservative: car-tuning vocabulary (shotgun, kill switch, nude bodykit, etc.) is allowed.
/// </summary>
public sealed class ContentModerationService : IContentModerationService
{
    public const int MaxCombinedLength = 2000;

    // Phrases that clearly violate product / legal policy. Keep specific to avoid false positives on car slang.
    private static readonly string[] BlockedPhrases =
    [
        "child porn",
        "child pornography",
        "csam",
        "underage sex",
        "sexualize child",
        "sexualise child",
        "minor nude",
        "nude minor",
        "kill all",
        "how to make a bomb",
        "build a bomb",
        "school shooting",
        "behead",
        "rape ",
        " raping",
    ];

    private static readonly Regex ControlChars = new(@"[\u0000-\u0008\u000B\u000C\u000E-\u001F]", RegexOptions.Compiled);
    private static readonly Regex ExcessiveRepeat = new(@"(.)\1{40,}", RegexOptions.Compiled);

    public void EnsureGenerationTextAllowed(string? prompt, string? style, string? targetParts)
    {
        var combined = string.Join(' ',
            prompt ?? string.Empty,
            style ?? string.Empty,
            targetParts ?? string.Empty).Trim();

        if (combined.Length == 0)
        {
            return;
        }

        if (combined.Length > MaxCombinedLength)
        {
            throw new ContentModerationException(
                $"Prompt text exceeds the maximum length of {MaxCombinedLength} characters.",
                "PROMPT_TOO_LONG");
        }

        if (ControlChars.IsMatch(combined))
        {
            throw new ContentModerationException(
                "Prompt contains disallowed control characters.",
                "CONTENT_POLICY");
        }

        if (ExcessiveRepeat.IsMatch(combined))
        {
            throw new ContentModerationException(
                "Prompt looks like spam (excessive repeated characters).",
                "CONTENT_POLICY");
        }

        var normalized = combined.ToLowerInvariant();
        foreach (var phrase in BlockedPhrases)
        {
            if (normalized.Contains(phrase, StringComparison.Ordinal))
            {
                throw new ContentModerationException(
                    "This prompt violates TuneAI content policy and cannot be submitted.",
                    "CONTENT_POLICY");
            }
        }
    }
}
