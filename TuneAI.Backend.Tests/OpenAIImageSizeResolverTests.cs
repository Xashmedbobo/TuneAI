using TuneAI.Backend.Helpers;

namespace TuneAI.Backend.Tests;

public class OpenAIImageSizeResolverTests
{
    [Fact]
    public void ResolveFromSource_WithGptImage25_MatchesLandscapeSourceNearOriginal()
    {
        var size = OpenAIImageSizeResolver.ResolveFromSource(1920, 1080, "gpt-image-2.5-sunburst");
        Assert.Equal("1920x1088", size); // 1080 -> aligned to 16
    }

    [Fact]
    public void ResolveFromSource_WithGptImage25_KeepsSquareSource()
    {
        var size = OpenAIImageSizeResolver.ResolveFromSource(2048, 2048, "gpt-image-2.5-sunburst");
        Assert.Equal("2048x2048", size);
    }

    [Fact]
    public void ResolveFromSource_WithLegacyModel_PicksStandardLandscape()
    {
        var size = OpenAIImageSizeResolver.ResolveFromSource(1920, 1080, "gpt-image-1.5");
        Assert.Equal("1536x1024", size);
    }

    [Fact]
    public void ResolveFromSource_WithTinyImage_UpscalesToApiMinimumPixels()
    {
        var size = OpenAIImageSizeResolver.ResolveFromSource(640, 480, "gpt-image-2.5-sunburst");
        Assert.True(ImageDimensionReader.TryParseSizeToken(size, out var w, out var h));
        Assert.True((long)w * h >= 655_360);
        Assert.Equal(0, w % 16);
        Assert.Equal(0, h % 16);
    }

    [Fact]
    public void TryGetDimensions_ReadsPngHeader()
    {
        var png = BuildPngHeader(1600, 900);
        Assert.True(ImageDimensionReader.TryGetDimensions(png, out var w, out var h));
        Assert.Equal(1600, w);
        Assert.Equal(900, h);
    }

    private static byte[] BuildPngHeader(int width, int height)
    {
        var bytes = new byte[24];
        bytes[0] = 0x89;
        bytes[1] = 0x50;
        bytes[2] = 0x4E;
        bytes[3] = 0x47;
        bytes[4] = 0x0D;
        bytes[5] = 0x0A;
        bytes[6] = 0x1A;
        bytes[7] = 0x0A;
        System.Buffers.Binary.BinaryPrimitives.WriteInt32BigEndian(bytes.AsSpan(16, 4), width);
        System.Buffers.Binary.BinaryPrimitives.WriteInt32BigEndian(bytes.AsSpan(20, 4), height);
        return bytes;
    }
}
