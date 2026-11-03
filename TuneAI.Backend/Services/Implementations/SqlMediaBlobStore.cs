using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

/// <summary>Legacy path — images stay in SQL VARBINARY columns.</summary>
public sealed class SqlMediaBlobStore : IMediaBlobStore
{
    public bool PreferInlineDatabaseBytes => true;

    public Task<string?> PutAsync(string category, Guid id, byte[] bytes, CancellationToken ct = default)
        => Task.FromResult<string?>(null);

    public Task<byte[]?> GetAsync(string? blobKey, byte[]? inlineBytes, CancellationToken ct = default)
        => Task.FromResult(inlineBytes is { Length: > 0 } ? inlineBytes : null);

    public Task DeleteAsync(string? blobKey, CancellationToken ct = default)
        => Task.CompletedTask;
}
