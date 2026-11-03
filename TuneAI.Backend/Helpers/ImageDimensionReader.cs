using System.Buffers.Binary;

namespace TuneAI.Backend.Helpers;

/// <summary>
/// Reads pixel dimensions from common image containers without a full imaging library.
/// </summary>
public static class ImageDimensionReader
{
    public static bool TryGetDimensions(byte[]? bytes, out int width, out int height)
    {
        width = 0;
        height = 0;
        if (bytes == null || bytes.Length < 24)
        {
            return false;
        }

        if (IsPng(bytes))
        {
            return TryReadPng(bytes, out width, out height);
        }

        if (IsJpeg(bytes))
        {
            return TryReadJpeg(bytes, out width, out height);
        }

        if (IsWebp(bytes))
        {
            return TryReadWebp(bytes, out width, out height);
        }

        return false;
    }

    public static bool TryParseSizeToken(string? size, out int width, out int height)
    {
        width = 0;
        height = 0;
        if (string.IsNullOrWhiteSpace(size))
        {
            return false;
        }

        var parts = size.Trim().ToLowerInvariant().Split('x', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        if (parts.Length != 2)
        {
            return false;
        }

        return int.TryParse(parts[0], out width)
               && int.TryParse(parts[1], out height)
               && width > 0
               && height > 0;
    }

    private static bool IsPng(byte[] bytes) =>
        bytes.Length >= 8
        && bytes[0] == 0x89
        && bytes[1] == 0x50
        && bytes[2] == 0x4E
        && bytes[3] == 0x47
        && bytes[4] == 0x0D
        && bytes[5] == 0x0A
        && bytes[6] == 0x1A
        && bytes[7] == 0x0A;

    private static bool IsJpeg(byte[] bytes) =>
        bytes.Length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;

    private static bool IsWebp(byte[] bytes) =>
        bytes.Length >= 12
        && bytes[0] == (byte)'R'
        && bytes[1] == (byte)'I'
        && bytes[2] == (byte)'F'
        && bytes[3] == (byte)'F'
        && bytes[8] == (byte)'W'
        && bytes[9] == (byte)'E'
        && bytes[10] == (byte)'B'
        && bytes[11] == (byte)'P';

    private static bool TryReadPng(byte[] bytes, out int width, out int height)
    {
        width = 0;
        height = 0;
        // IHDR length(4) + type(4) start at offset 8; width/height at 16/20.
        if (bytes.Length < 24)
        {
            return false;
        }

        width = BinaryPrimitives.ReadInt32BigEndian(bytes.AsSpan(16, 4));
        height = BinaryPrimitives.ReadInt32BigEndian(bytes.AsSpan(20, 4));
        return width > 0 && height > 0;
    }

    private static bool TryReadJpeg(byte[] bytes, out int width, out int height)
    {
        width = 0;
        height = 0;
        var i = 2;
        while (i + 9 < bytes.Length)
        {
            if (bytes[i] != 0xFF)
            {
                i++;
                continue;
            }

            while (i < bytes.Length && bytes[i] == 0xFF)
            {
                i++;
            }

            if (i >= bytes.Length)
            {
                break;
            }

            var marker = bytes[i++];
            // Standalone markers without length.
            if (marker == 0xD8 || marker == 0xD9 || (marker >= 0xD0 && marker <= 0xD7))
            {
                continue;
            }

            if (i + 1 >= bytes.Length)
            {
                break;
            }

            var segmentLength = (bytes[i] << 8) | bytes[i + 1];
            if (segmentLength < 2 || i + segmentLength > bytes.Length)
            {
                break;
            }

            // SOF0..SOF3, SOF5..SOF7, SOF9..SOF11, SOF13..SOF15
            var isSof = (marker >= 0xC0 && marker <= 0xC3)
                        || (marker >= 0xC5 && marker <= 0xC7)
                        || (marker >= 0xC9 && marker <= 0xCB)
                        || (marker >= 0xCD && marker <= 0xCF);
            if (isSof && segmentLength >= 7 && i + 6 < bytes.Length)
            {
                height = (bytes[i + 3] << 8) | bytes[i + 4];
                width = (bytes[i + 5] << 8) | bytes[i + 6];
                return width > 0 && height > 0;
            }

            i += segmentLength;
        }

        return false;
    }

    private static bool TryReadWebp(byte[] bytes, out int width, out int height)
    {
        width = 0;
        height = 0;
        if (bytes.Length < 30)
        {
            return false;
        }

        // VP8X extended header
        if (bytes[12] == (byte)'V' && bytes[13] == (byte)'P' && bytes[14] == (byte)'8' && bytes[15] == (byte)'X')
        {
            if (bytes.Length < 30)
            {
                return false;
            }

            width = 1 + (bytes[24] | (bytes[25] << 8) | (bytes[26] << 16));
            height = 1 + (bytes[27] | (bytes[28] << 8) | (bytes[29] << 16));
            return width > 0 && height > 0;
        }

        // VP8L lossless
        if (bytes[12] == (byte)'V' && bytes[13] == (byte)'P' && bytes[14] == (byte)'8' && bytes[15] == (byte)'L')
        {
            if (bytes.Length < 25)
            {
                return false;
            }

            var bits = bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
            width = (bits & 0x3FFF) + 1;
            height = ((bits >> 14) & 0x3FFF) + 1;
            return width > 0 && height > 0;
        }

        // VP8 lossy
        if (bytes[12] == (byte)'V' && bytes[13] == (byte)'P' && bytes[14] == (byte)'8' && bytes[15] == (byte)' ')
        {
            if (bytes.Length < 30)
            {
                return false;
            }

            width = bytes[26] | (bytes[27] << 8);
            height = bytes[28] | (bytes[29] << 8);
            width &= 0x3FFF;
            height &= 0x3FFF;
            return width > 0 && height > 0;
        }

        return false;
    }
}
