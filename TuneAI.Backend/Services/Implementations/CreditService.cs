using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class CreditService : ICreditService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly CreditPricingOptions _pricingOptions;
    private readonly ILogger<CreditService> _logger;

    private static readonly List<CreditPackageDto> DefaultPackages = new()
    {
        new CreditPackageDto("pack_starter", "Starter Pack", 10, 4.99m, "USD", false),
        new CreditPackageDto("pack_tuner_pro", "Tuner Pro", 30, 9.99m, "USD", true),
        new CreditPackageDto("pack_garage_master", "Garage Master", 100, 24.99m, "USD", false)
    };

    public CreditService(
        TuneAIDbContext dbContext,
        IOptions<CreditPricingOptions> pricingOptions,
        ILogger<CreditService> logger)
    {
        _dbContext = dbContext;
        _pricingOptions = pricingOptions?.Value ?? new CreditPricingOptions();
        _logger = logger;
    }

    public async Task<CreditBalanceDto> GetBalanceAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            throw new KeyNotFoundException("User not found.");
        }

        var lifetimeEarned = await _dbContext.CreditTransactions
            .AsNoTracking()
            .Where(t => t.UserId == userId && t.Amount > 0)
            .SumAsync(t => (int?)t.Amount, ct) ?? 0;

        var lifetimeUsed = Math.Abs(await _dbContext.CreditTransactions
            .AsNoTracking()
            .Where(t => t.UserId == userId && t.Amount < 0)
            .SumAsync(t => (int?)t.Amount, ct) ?? 0);

        return new CreditBalanceDto(user.AvailableCredits, lifetimeEarned, lifetimeUsed);
    }

    public async Task<PagedResultDto<CreditTransactionDto>> GetTransactionHistoryAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default)
    {
        if (pageNumber < 1) pageNumber = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 20;

        var query = _dbContext.CreditTransactions
            .AsNoTracking()
            .Where(t => t.UserId == userId);

        var totalCount = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(t => t.CreatedAtUtc)
            .Skip((pageNumber - 1) * pageSize)
            .Take(pageSize)
            .Select(t => new CreditTransactionDto(
                t.Id,
                t.Amount,
                t.TransactionType,
                t.Description,
                t.CreatedAtUtc
            ))
            .ToListAsync(ct);

        var totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);

        return new PagedResultDto<CreditTransactionDto>(
            Items: items,
            TotalCount: totalCount,
            PageNumber: pageNumber,
            PageSize: pageSize,
            TotalPages: totalPages
        );
    }

    public async Task<bool> DeductCreditsAtomicAsync(
        Guid userId,
        int amount,
        string description,
        Guid? generationRequestId = null,
        CancellationToken ct = default)
    {
        if (amount <= 0) return true;

        // Use transaction with repeatable read / serializable or EF Core optimistic/pessimistic check
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            throw new KeyNotFoundException("User not found.");
        }

        if (user.AvailableCredits < amount)
        {
            _logger.LogWarning("User {UserId} has insufficient credits ({Available} < {Cost})",
                userId, user.AvailableCredits, amount);
            return false;
        }

        user.AvailableCredits -= amount;
        user.UpdatedAtUtc = DateTime.UtcNow;

        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = userId,
            Amount = -amount,
            TransactionType = "GenerationUsage",
            GenerationRequestId = generationRequestId,
            Description = description,
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Deducted {Amount} credits from user {UserId}. Remaining: {Balance}",
            amount, userId, user.AvailableCredits);

        return true;
    }

    public async Task<bool> RefundCreditsAtomicAsync(
        Guid userId,
        int amount,
        string description,
        Guid? generationRequestId = null,
        CancellationToken ct = default)
    {
        if (amount <= 0) return true;

        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return false;

        // Prevent duplicate refunds for same request
        if (generationRequestId.HasValue)
        {
            var alreadyRefunded = await _dbContext.CreditTransactions
                .AnyAsync(t => t.UserId == userId &&
                               t.GenerationRequestId == generationRequestId.Value &&
                               t.TransactionType == "Refund", ct);

            if (alreadyRefunded)
            {
                _logger.LogWarning("Refund already issued for generation request {RequestId}. Skipping duplicate refund.", generationRequestId);
                return true;
            }
        }

        user.AvailableCredits += amount;
        user.UpdatedAtUtc = DateTime.UtcNow;

        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = userId,
            Amount = amount,
            TransactionType = "Refund",
            GenerationRequestId = generationRequestId,
            Description = description,
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Refunded {Amount} credits to user {UserId}. New balance: {Balance}",
            amount, userId, user.AvailableCredits);

        return true;
    }

    public List<CreditPackageDto> GetAvailablePackages()
    {
        if (_pricingOptions.Packages != null && _pricingOptions.Packages.Count > 0)
        {
            return _pricingOptions.Packages
                .Select(p => new CreditPackageDto(p.Id, p.Name, p.Credits, p.Price, p.Currency, p.IsPopular))
                .ToList();
        }

        return DefaultPackages;
    }

    public async Task<PurchaseResultDto> ProcessPurchaseAsync(
        Guid userId,
        PurchaseCreditsRequestDto dto,
        CancellationToken ct = default)
    {
        var packages = GetAvailablePackages();
        var package = packages.FirstOrDefault(p => p.Id == dto.PackageId);
        if (package == null)
        {
            throw new ArgumentException($"Invalid package ID '{dto.PackageId}'.");
        }

        var idempotencyKey = string.IsNullOrWhiteSpace(dto.IdempotencyKey)
            ? $"IDEM-{userId}-{dto.PackageId}-{DateTime.UtcNow.Ticks}"
            : dto.IdempotencyKey.Trim();

        // Idempotency check: prevent duplicate credit delivery
        var existingPurchase = await _dbContext.Purchases
            .FirstOrDefaultAsync(p => p.IdempotencyKey == idempotencyKey, ct);

        if (existingPurchase != null)
        {
            _logger.LogInformation("Duplicate purchase request detected with idempotency key: {Key}", idempotencyKey);
            var currentUser = await _dbContext.Users.FirstAsync(u => u.Id == userId, ct);
            return new PurchaseResultDto(existingPurchase.Id, existingPurchase.Status, existingPurchase.CreditsAdded, currentUser.AvailableCredits);
        }

        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            throw new KeyNotFoundException("User not found.");
        }

        var purchase = new Purchase
        {
            UserId = userId,
            PackageId = package.Id,
            CreditsAdded = package.Credits,
            PricePaid = package.Price,
            Currency = package.Currency,
            PaymentProvider = string.IsNullOrWhiteSpace(dto.PaymentProvider) ? "Simulated" : dto.PaymentProvider,
            ExternalTransactionId = dto.ExternalTransactionId ?? $"TXN-{Guid.NewGuid():N}",
            Status = "Completed",
            IdempotencyKey = idempotencyKey,
            CreatedAtUtc = DateTime.UtcNow,
            CompletedAtUtc = DateTime.UtcNow
        };

        _dbContext.Purchases.Add(purchase);

        user.AvailableCredits += package.Credits;
        user.UpdatedAtUtc = DateTime.UtcNow;

        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = userId,
            Amount = package.Credits,
            TransactionType = "Purchase",
            PurchaseId = purchase.Id,
            Description = $"Purchased {package.Name} ({package.Credits} Credits)",
            CreatedAtUtc = DateTime.UtcNow
        });

        _dbContext.Notifications.Add(new Notification
        {
            UserId = userId,
            Title = "Credits Added!",
            Message = $"Successfully added {package.Credits} credits from {package.Name}.",
            Type = "CreditPurchased"
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Processed purchase {PurchaseId} for user {UserId}. Added {Credits} credits.",
            purchase.Id, userId, package.Credits);

        return new PurchaseResultDto(purchase.Id, purchase.Status, purchase.CreditsAdded, user.AvailableCredits);
    }
}
