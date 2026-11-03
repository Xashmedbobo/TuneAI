namespace TuneAI.Backend.Data.Entities;

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Email { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public string Role { get; set; } = "User"; // "User", "Admin"
    public int AvailableCredits { get; set; } = 10;
    public bool IsActive { get; set; } = true;
    public string? RefreshToken { get; set; }
    public DateTime? RefreshTokenExpiryUtc { get; set; }
    /// <summary>SHA-256 hex of the one-time password-reset token (raw token never stored).</summary>
    public string? PasswordResetTokenHash { get; set; }
    public DateTime? PasswordResetTokenExpiryUtc { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;

    public ICollection<CarProject> CarProjects { get; set; } = new List<CarProject>();
    public ICollection<GenerationRequest> GenerationRequests { get; set; } = new List<GenerationRequest>();
    public ICollection<CreditTransaction> CreditTransactions { get; set; } = new List<CreditTransaction>();
    public ICollection<Purchase> Purchases { get; set; } = new List<Purchase>();
    public ICollection<Notification> Notifications { get; set; } = new List<Notification>();
}
