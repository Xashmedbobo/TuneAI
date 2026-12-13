using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface ICreditService
{
    Task<CreditBalanceDto> GetBalanceAsync(Guid userId, CancellationToken ct = default);

    Task<PagedResultDto<CreditTransactionDto>> GetTransactionHistoryAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default);

    Task<bool> DeductCreditsAtomicAsync(
        Guid userId,
        int amount,
        string description,
        Guid? generationRequestId = null,
        CancellationToken ct = default);

    Task<bool> RefundCreditsAtomicAsync(
        Guid userId,
        int amount,
        string description,
        Guid? generationRequestId = null,
        CancellationToken ct = default);

    /// <summary>Refunds only when a GenerationUsage debit exists for the request (idempotent).</summary>
    Task<bool> RefundGenerationIfDebitedAsync(
        Guid userId,
        int amount,
        Guid generationRequestId,
        string description,
        CancellationToken ct = default);

    List<CreditPackageDto> GetAvailablePackages();

    Task<PurchaseResultDto> ProcessPurchaseAsync(
        Guid userId,
        PurchaseCreditsRequestDto dto,
        CancellationToken ct = default);
}
