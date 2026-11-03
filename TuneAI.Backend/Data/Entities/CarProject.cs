namespace TuneAI.Backend.Data.Entities;

public class CarProject
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Make { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public int? Year { get; set; }
    public byte[]? OriginalImageData { get; set; }
    /// <summary>External blob key when MediaStorage Provider is FileSystem (or future S3).</summary>
    public string? OriginalImageBlobKey { get; set; }
    public string? OriginalImageContentType { get; set; }
    public long? OriginalImageSizeBytes { get; set; }
    public string? Notes { get; set; }
    public bool IsArchived { get; set; } = false;
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;

    public User? User { get; set; }
    public ICollection<GenerationRequest> GenerationRequests { get; set; } = new List<GenerationRequest>();
    public ICollection<GeneratedImage> GeneratedImages { get; set; } = new List<GeneratedImage>();
}
