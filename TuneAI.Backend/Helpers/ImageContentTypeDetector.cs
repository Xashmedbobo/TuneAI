namespace TuneAI.Backend.Helpers;

/// <summary>Sniffs common image magic bytes (JPEG / PNG / WebP).</summary>
public static class ImageContentTypeDetector
{
    public static string? TryDetect(byte[]? bytes)
    {
        if (bytes == null || bytes.Length < 3)
        {
            return null;
        }

        if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF)
        {
            return "image/jpeg";
        }

        if (bytes.Length >= 8 &&
            bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47 &&
            bytes[4] == 0x0D && bytes[5] == 0x0A && bytes[6] == 0x1A && bytes[7] == 0x0A)
        {
            return "image/png";
        }

        if (bytes.Length >= 12 &&
            bytes[0] == (byte)'R' && bytes[1] == (byte)'I' && bytes[2] == (byte)'F' && bytes[3] == (byte)'F' &&
            bytes[8] == (byte)'W' && bytes[9] == (byte)'E' && bytes[10] == (byte)'B' && bytes[11] == (byte)'P')
        {
            return "image/webp";
        }

        return null;
    }

    /// <summary>Defaults to image/png when magic bytes are unrecognized (generated AI payloads).</summary>
    public static string DetectOrPng(byte[] bytes) => TryDetect(bytes) ?? "image/png";
}
