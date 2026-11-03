namespace TuneAI.Backend.Data.Entities;

public class GeneratedImage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid GenerationRequestId { get; set; }
    public Guid CarProjectId { get; set; }
    public byte[] ImageData { get; set; } = Array.Empty<byte>();
    /// <summary>External blob key when not storing inline VARBINARY.</summary>
    public string? BlobKey { get; set; }
    public string ContentType { get; set; } = "image/png";
    public long SizeBytes { get; set; }
    public int Width { get; set; } = 1024;
    public int Height { get; set; } = 1024;
    public string? RevisedPrompt { get; set; }
    public bool IsFavorite { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;

    public GenerationRequest? GenerationRequest { get; set; }
    public CarProject? CarProject { get; set; }
}
