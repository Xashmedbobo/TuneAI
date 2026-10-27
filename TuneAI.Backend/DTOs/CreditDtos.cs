namespace TuneAI.Backend.DTOs;

public record CreditBalanceDto(
    int AvailableCredits,
    int LifetimeEarned,
    int LifetimeUsed
);

public record CreditTransactionDto(
    Guid Id,
    int Amount,
    string TransactionType,
    string Description,
    DateTime CreatedAtUtc
);

public record CreditPackageDto(
    string Id,
    string Name,
    int Credits,
    decimal Price,
    string Currency,
    bool IsPopular
);

public record PurchaseCreditsRequestDto(
    string PackageId,
    string PaymentProvider, // 'AppleInAppPurchase', 'GooglePlayBilling', 'Stripe', 'Simulated'
    string? ExternalTransactionId,
    string? IdempotencyKey
);

public record PurchaseResultDto(
    Guid PurchaseId,
    string Status,
    int CreditsAdded,
    int NewBalance
);
