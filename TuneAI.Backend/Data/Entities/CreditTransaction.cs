namespace TuneAI.Backend.Data.Entities;

public class CreditTransaction
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public int Amount { get; set; } // Positive (credit) or negative (debit)
    public string TransactionType { get; set; } = string.Empty; // InitialGrant, Purchase, GenerationUsage, Refund, AdminAdjustment
    public Guid? GenerationRequestId { get; set; }
    public Guid? PurchaseId { get; set; }
    public string Description { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;

    public User? User { get; set; }
    public GenerationRequest? GenerationRequest { get; set; }
    public Purchase? Purchase { get; set; }
}
