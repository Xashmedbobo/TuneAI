using SkiaSharp;
using TuneAI.Backend.Services;

namespace TuneAI.Backend.Tests;

public class ImageThumbnailerTests
{
    [Fact]
    public void ClampMaxEdge_UsesDefaultAndBounds()
    {
        Assert.Equal(256, ImageThumbnailer.ClampMaxEdge(null));
        Assert.Equal(256, ImageThumbnailer.ClampMaxEdge(0));
        Assert.Equal(64, ImageThumbnailer.ClampMaxEdge(10));
        Assert.Equal(512, ImageThumbnailer.ClampMaxEdge(9999));
        Assert.Equal(128, ImageThumbnailer.ClampMaxEdge(128));
    }

    [Fact]
    public void TryCreate_DownscalesLargePng_ToJpegUnderMaxEdge()
    {
        var original = CreatePngBytes(800, 600);

        var result = ImageThumbnailer.TryCreate(original, maxEdge: 256);

        Assert.NotNull(result);
        Assert.Equal("image/jpeg", result!.Value.ContentType);
        Assert.True(result.Value.Bytes.Length < original.Length);

        using var thumb = SKBitmap.Decode(result.Value.Bytes);
        Assert.NotNull(thumb);
        Assert.True(thumb!.Width <= 256);
        Assert.True(thumb.Height <= 256);
        Assert.Equal(256, Math.Max(thumb.Width, thumb.Height));
    }

    [Fact]
    public void TryCreate_ReturnsNull_ForGarbageBytes()
    {
        var result = ImageThumbnailer.TryCreate(new byte[] { 1, 2, 3, 4, 5 });
        Assert.Null(result);
    }

    private static byte[] CreatePngBytes(int width, int height)
    {
        using var bitmap = new SKBitmap(width, height);
        using var canvas = new SKCanvas(bitmap);
        canvas.Clear(SKColors.SteelBlue);
        using var image = SKImage.FromBitmap(bitmap);
        using var data = image.Encode(SKEncodedImageFormat.Png, 100);
        return data!.ToArray();
    }
}
