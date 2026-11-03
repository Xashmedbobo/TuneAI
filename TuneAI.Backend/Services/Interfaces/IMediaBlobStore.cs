namespace TuneAI.Backend.Services.Interfaces;

public interface IMediaBlobStore
{
    /// <summary>When true, callers must keep bytes in SQL columns.</summary>
    bool PreferInlineDatabaseBytes { get; }

    /// <summary>
    /// Persists bytes. Returns blob key when stored externally; null when inline SQL should be used.
    /// </summary>
    Task<string?> PutAsync(string category, Guid id, byte[] bytes, CancellationToken ct = default);

    /// <summary>Resolves bytes from blob key and/or inline SQL payload.</summary>
    Task<byte[]?> GetAsync(string? blobKey, byte[]? inlineBytes, CancellationToken ct = default);

    Task DeleteAsync(string? blobKey, CancellationToken ct = default);
}
