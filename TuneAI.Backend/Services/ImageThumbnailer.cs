using SkiaSharp;

namespace TuneAI.Backend.Services;

/// <summary>
/// Creates list/grid-sized JPEG thumbnails from stored full-resolution image bytes (SkiaSharp).
/// </summary>
public static class ImageThumbnailer
{
    public const int DefaultMaxEdge = 256;
    public const int MinMaxEdge = 64;
    public const int MaxMaxEdge = 512;

    public static int ClampMaxEdge(int? maxEdge)
    {
        var edge = maxEdge is null or <= 0 ? DefaultMaxEdge : maxEdge.Value;
        return Math.Clamp(edge, MinMaxEdge, MaxMaxEdge);
    }

    /// <summary>
    /// Downscales so the longest edge is at most <paramref name="maxEdge"/> pixels.
    /// Returns JPEG bytes. If decode fails, returns null (caller may fall back to original).
    /// </summary>
    public static (byte[] Bytes, string ContentType)? TryCreate(
        byte[] sourceBytes,
        int maxEdge = DefaultMaxEdge)
    {
        if (sourceBytes == null || sourceBytes.Length == 0)
        {
            return null;
        }

        maxEdge = ClampMaxEdge(maxEdge);

        try
        {
            using var original = SKBitmap.Decode(sourceBytes);
            if (original == null)
            {
                return null;
            }

            var scale = Math.Min(1.0, (double)maxEdge / Math.Max(original.Width, original.Height));
            var targetW = Math.Max(1, (int)Math.Round(original.Width * scale));
            var targetH = Math.Max(1, (int)Math.Round(original.Height * scale));

            using var resized = original.Width == targetW && original.Height == targetH
                ? original.Copy()
                : original.Resize(new SKImageInfo(targetW, targetH), new SKSamplingOptions(SKFilterMode.Linear, SKMipmapMode.None));

            if (resized == null)
            {
                return null;
            }

            using var image = SKImage.FromBitmap(resized);
            using var data = image.Encode(SKEncodedImageFormat.Jpeg, 78);
            if (data == null)
            {
                return null;
            }

            return (data.ToArray(), "image/jpeg");
        }
        catch (Exception)
        {
            return null;
        }
    }
}
