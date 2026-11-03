namespace TuneAI.Backend.Helpers;

/// <summary>
/// Maps a source photo's pixel size to an OpenAI Images API <c>size</c> value.
/// </summary>
public static class OpenAIImageSizeResolver
{
    private const int MinTotalPixels = 655_360;      // OpenAI custom-size floor
    private const int MaxTotalPixels = 8_294_400;    // 4K budget
    private const int MaxEdge = 3840;
    private const int Alignment = 16;

    public static readonly string[] StandardSizes =
    [
        "1024x1024",
        "1536x1024",
        "1024x1536"
    ];

    /// <summary>
    /// gpt-image-2 / gpt-image-2.5 family accepts arbitrary WIDTHxHEIGHT (with constraints).
    /// Older GPT image models only accept the three standard sizes (+ auto).
    /// </summary>
    public static bool SupportsArbitrarySizes(string? model)
    {
        if (string.IsNullOrWhiteSpace(model))
        {
            return false;
        }

        var m = model.Trim().ToLowerInvariant();
        return m.StartsWith("gpt-image-2", StringComparison.Ordinal);
    }

    public static string ResolveFromSource(
        int sourceWidth,
        int sourceHeight,
        string? model,
        string? fallbackSize = "1024x1024")
    {
        if (sourceWidth <= 0 || sourceHeight <= 0)
        {
            return string.IsNullOrWhiteSpace(fallbackSize) ? "1024x1024" : fallbackSize.Trim();
        }

        if (SupportsArbitrarySizes(model))
        {
            return FormatArbitrarySize(sourceWidth, sourceHeight);
        }

        return PickStandardSize(sourceWidth, sourceHeight);
    }

    public static string FormatArbitrarySize(int sourceWidth, int sourceHeight)
    {
        double width = sourceWidth;
        double height = sourceHeight;

        // Clamp aspect ratio into [1:3, 3:1].
        var ratio = width / height;
        if (ratio > 3.0)
        {
            width = height * 3.0;
        }
        else if (ratio < 1.0 / 3.0)
        {
            height = width * 3.0;
        }

        // Fit within max edge.
        var maxEdgeScale = Math.Min(1.0, MaxEdge / Math.Max(width, height));
        width *= maxEdgeScale;
        height *= maxEdgeScale;

        var pixels = width * height;
        if (pixels > MaxTotalPixels)
        {
            var scale = Math.Sqrt(MaxTotalPixels / pixels);
            width *= scale;
            height *= scale;
        }
        else if (pixels < MinTotalPixels)
        {
            // Prefer matching source when possible; only upscale tiny inputs to API minimum.
            var scale = Math.Sqrt(MinTotalPixels / pixels);
            width *= scale;
            height *= scale;
            if (Math.Max(width, height) > MaxEdge)
            {
                var edgeScale = MaxEdge / Math.Max(width, height);
                width *= edgeScale;
                height *= edgeScale;
            }
        }

        var w = Align(width);
        var h = Align(height);

        // Re-check after alignment — rounding can undershoot/overshoot the pixel budget.
        if ((long)w * h > MaxTotalPixels)
        {
            var scale = Math.Sqrt(MaxTotalPixels / ((double)w * h));
            w = Align(w * scale);
            h = Align(h * scale);
        }

        while ((long)w * h < MinTotalPixels)
        {
            if (w < MaxEdge && (w <= h || h >= MaxEdge))
            {
                w = Math.Min(MaxEdge, w + Alignment);
            }
            else if (h < MaxEdge)
            {
                h = Math.Min(MaxEdge, h + Alignment);
            }
            else
            {
                break;
            }
        }

        w = Math.Clamp(w, Alignment, MaxEdge);
        h = Math.Clamp(h, Alignment, MaxEdge);
        w -= w % Alignment;
        h -= h % Alignment;
        if (w < Alignment) w = Alignment;
        if (h < Alignment) h = Alignment;

        return $"{w}x{h}";
    }

    public static string PickStandardSize(int sourceWidth, int sourceHeight)
    {
        var ratio = sourceWidth / (double)sourceHeight;
        if (ratio >= 1.2)
        {
            return "1536x1024";
        }

        if (ratio <= 0.83)
        {
            return "1024x1536";
        }

        return "1024x1024";
    }

    private static int Align(double value)
    {
        var rounded = (int)Math.Round(value / Alignment, MidpointRounding.AwayFromZero) * Alignment;
        return Math.Max(Alignment, rounded);
    }
}
