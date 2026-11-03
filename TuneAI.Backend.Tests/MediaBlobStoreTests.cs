using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class MediaBlobStoreTests
{
    [Fact]
    public async Task SqlStore_KeepsBytesInline()
    {
        var store = new SqlMediaBlobStore();
        Assert.True(store.PreferInlineDatabaseBytes);

        var bytes = new byte[] { 1, 2, 3, 4 };
        var key = await store.PutAsync("projects", Guid.NewGuid(), bytes);
        Assert.Null(key);

        var loaded = await store.GetAsync(null, bytes);
        Assert.Equal(bytes, loaded);
    }

    [Fact]
    public async Task FileSystemStore_RoundTripsBytes()
    {
        var root = Path.Combine(Path.GetTempPath(), "tuneai-media-tests", Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            var env = new TestHostEnvironment { ContentRootPath = root, EnvironmentName = "Development" };
            var opts = Options.Create(new MediaStorageOptions
            {
                Provider = "FileSystem",
                RootPath = "media"
            });
            var store = new FileSystemMediaBlobStore(env, opts, NullLogger<FileSystemMediaBlobStore>.Instance);
            Assert.False(store.PreferInlineDatabaseBytes);

            var id = Guid.NewGuid();
            var bytes = Enumerable.Range(0, 64).Select(i => (byte)i).ToArray();
            var key = await store.PutAsync("projects", id, bytes);
            Assert.False(string.IsNullOrWhiteSpace(key));
            Assert.StartsWith("projects/", key);

            var loaded = await store.GetAsync(key, null);
            Assert.Equal(bytes, loaded);

            await store.DeleteAsync(key);
            var missing = await store.GetAsync(key, null);
            Assert.Null(missing);
        }
        finally
        {
            if (Directory.Exists(root))
            {
                Directory.Delete(root, recursive: true);
            }
        }
    }
}
