using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

/// <summary>Stores image binaries under a local folder (S3/Blob-ready key shape: category/id.bin).</summary>
public sealed class FileSystemMediaBlobStore : IMediaBlobStore
{
    private readonly string _root;
    private readonly ILogger<FileSystemMediaBlobStore> _logger;

    public FileSystemMediaBlobStore(
        IHostEnvironment env,
        IOptions<MediaStorageOptions> options,
        ILogger<FileSystemMediaBlobStore> logger)
    {
        _logger = logger;
        var configured = options.Value?.RootPath?.Trim();
        if (string.IsNullOrWhiteSpace(configured))
        {
            configured = "App_Data/media";
        }

        _root = Path.IsPathRooted(configured)
            ? configured
            : Path.GetFullPath(Path.Combine(env.ContentRootPath, configured));

        Directory.CreateDirectory(_root);
    }

    public bool PreferInlineDatabaseBytes => false;

    public async Task<string?> PutAsync(string category, Guid id, byte[] bytes, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(bytes);
        var safeCategory = SanitizeSegment(category);
        var dir = Path.Combine(_root, safeCategory);
        Directory.CreateDirectory(dir);
        var fileName = $"{id:N}.bin";
        var path = Path.Combine(dir, fileName);
        await File.WriteAllBytesAsync(path, bytes, ct);
        var key = $"{safeCategory}/{fileName}";
        _logger.LogInformation("Wrote media blob {Key} ({Bytes} bytes)", key, bytes.Length);
        return key;
    }

    public async Task<byte[]?> GetAsync(string? blobKey, byte[]? inlineBytes, CancellationToken ct = default)
    {
        if (!string.IsNullOrWhiteSpace(blobKey))
        {
            var path = ResolvePath(blobKey);
            if (path != null && File.Exists(path))
            {
                return await File.ReadAllBytesAsync(path, ct);
            }
        }

        return inlineBytes is { Length: > 0 } ? inlineBytes : null;
    }

    public Task DeleteAsync(string? blobKey, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(blobKey)) return Task.CompletedTask;
        var path = ResolvePath(blobKey);
        if (path != null && File.Exists(path))
        {
            File.Delete(path);
        }

        return Task.CompletedTask;
    }

    private string? ResolvePath(string blobKey)
    {
        var parts = blobKey.Replace('\\', '/').Split('/', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length != 2) return null;
        var category = SanitizeSegment(parts[0]);
        var file = parts[1];
        if (file.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0) return null;
        if (!file.EndsWith(".bin", StringComparison.OrdinalIgnoreCase)) return null;
        var full = Path.GetFullPath(Path.Combine(_root, category, file));
        var rootPrefix = _root.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
                         + Path.DirectorySeparatorChar;
        if (!full.StartsWith(rootPrefix, StringComparison.OrdinalIgnoreCase)
            && !string.Equals(full, _root, StringComparison.OrdinalIgnoreCase))
        {
            return null;
        }

        return full;
    }

    private static string SanitizeSegment(string value)
    {
        var cleaned = new string(value.Where(ch => char.IsLetterOrDigit(ch) || ch is '-' or '_').ToArray());
        return string.IsNullOrWhiteSpace(cleaned) ? "misc" : cleaned.ToLowerInvariant();
    }
}
