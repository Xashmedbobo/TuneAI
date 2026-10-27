namespace TuneAI.Backend.Data.Entities;

public class Purchase
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string PackageId { get; set; } = string.Empty; // pack_starter, pack_tuner_pro, pack_garage_master
    public int CreditsAdded { get; set; }
    public decimal PricePaid { get; set; }
    public string Currency { get; set; } = "USD";
    public string PaymentProvider { get; set; } = "Simulated"; // AppleInAppPurchase, GooglePlayBilling, Stripe, Simulated
    public string? ExternalTransactionId { get; set; }
    public string Status { get; set; } = "Completed"; // Pending, Completed, Failed, Refunded
    public string IdempotencyKey { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? CompletedAtUtc { get; set; }

    public User? User { get; set; }
}
