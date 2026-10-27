namespace TuneAI.Backend.Data.Entities;

public class GenerationRequest
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CarProjectId { get; set; }
    public Guid UserId { get; set; }
    public string Prompt { get; set; } = string.Empty;
    public string Style { get; set; } = string.Empty;
    public string? TargetParts { get; set; }
    public string Resolution { get; set; } = "1024x1024";
    public string RequestMode { get; set; } = "ImageToImageEdit"; // "ImageToImageEdit", "TextToImagePrompt"
    public string Status { get; set; } = "Pending"; // Pending, Processing, Completed, Failed, Cancelled
    public string OpenAiModel { get; set; } = "gpt-image-2.5-sunburst";
    public string? OpenAiRequestId { get; set; }
    public string? ErrorCode { get; set; }
    public string? ErrorMessage { get; set; }
    public int CreditsCost { get; set; } = 1;
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? CompletedAtUtc { get; set; }

    public CarProject? CarProject { get; set; }
    public User? User { get; set; }
    public ICollection<GeneratedImage> GeneratedImages { get; set; } = new List<GeneratedImage>();
}
