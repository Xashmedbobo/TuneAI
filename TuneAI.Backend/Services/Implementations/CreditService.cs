using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Hosting;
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
    private readonly IHostEnvironment _environment;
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
        IHostEnvironment environment,
        ILogger<CreditService> logger)
    {
        _dbContext = dbContext;
        _pricingOptions = pricingOptions?.Value ?? new CreditPricingOptions();
        _environment = environment;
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

        var isInMemory = string.Equals(
            _dbContext.Database.ProviderName,
            "Microsoft.EntityFrameworkCore.InMemory",
            StringComparison.Ordinal);

        if (!isInMemory)
        {
            // Single conditional UPDATE prevents concurrent overspend on SQL Server.
            var rowsAffected = await _dbContext.Users
                .Where(u => u.Id == userId && u.AvailableCredits >= amount)
                .ExecuteUpdateAsync(setters => setters
                    .SetProperty(u => u.AvailableCredits, u => u.AvailableCredits - amount)
                    .SetProperty(u => u.UpdatedAtUtc, DateTime.UtcNow), ct);

            if (rowsAffected == 0)
            {
                var exists = await _dbContext.Users.AsNoTracking().AnyAsync(u => u.Id == userId, ct);
                if (!exists)
                {
                    throw new KeyNotFoundException("User not found.");
                }

                _logger.LogWarning("User {UserId} has insufficient credits for atomic deduct of {Cost}", userId, amount);
                return false;
            }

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
            var remaining = await _dbContext.Users.AsNoTracking()
                .Where(u => u.Id == userId)
                .Select(u => u.AvailableCredits)
                .FirstAsync(ct);
            _logger.LogInformation("Deducted {Amount} credits from user {UserId}. Remaining: {Balance}",
                amount, userId, remaining);
            return true;
        }

        // InMemory provider path used by unit tests (no ExecuteUpdate concurrency semantics).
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

        // Prevent duplicate refunds for same request (app-level; unique filtered index in SQL)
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

        var isInMemory = string.Equals(
            _dbContext.Database.ProviderName,
            "Microsoft.EntityFrameworkCore.InMemory",
            StringComparison.Ordinal);

        if (!isInMemory)
        {
            // Insert ledger first so the unique refund index wins races before balance is touched.
            _dbContext.CreditTransactions.Add(new CreditTransaction
            {
                UserId = userId,
                Amount = amount,
                TransactionType = "Refund",
                GenerationRequestId = generationRequestId,
                Description = description,
                CreatedAtUtc = DateTime.UtcNow
            });

            try
            {
                await _dbContext.SaveChangesAsync(ct);
            }
            catch (DbUpdateException ex) when (generationRequestId.HasValue)
            {
                _logger.LogWarning(ex,
                    "Duplicate refund insert for generation {RequestId}; treating as already refunded.",
                    generationRequestId);
                _dbContext.ChangeTracker.Clear();
                return true;
            }

            var rowsAffected = await _dbContext.Users
                .Where(u => u.Id == userId)
                .ExecuteUpdateAsync(setters => setters
                    .SetProperty(u => u.AvailableCredits, u => u.AvailableCredits + amount)
                    .SetProperty(u => u.UpdatedAtUtc, DateTime.UtcNow), ct);

            if (rowsAffected == 0)
            {
                _logger.LogError("Refund ledger saved for user {UserId} but user row was missing when applying balance.", userId);
                return false;
            }

            return true;
        }

        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null) return false;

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

    public async Task<bool> RefundGenerationIfDebitedAsync(
        Guid userId,
        int amount,
        Guid generationRequestId,
        string description,
        CancellationToken ct = default)
    {
        if (amount <= 0) return true;

        var wasDeducted = await _dbContext.CreditTransactions.AnyAsync(
            t => t.GenerationRequestId == generationRequestId && t.TransactionType == "GenerationUsage",
            ct);

        if (!wasDeducted)
        {
            return false;
        }

        return await RefundCreditsAtomicAsync(userId, amount, description, generationRequestId, ct);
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

        var provider = string.IsNullOrWhiteSpace(dto.PaymentProvider) ? "Simulated" : dto.PaymentProvider.Trim();

        // Enforce production security rules
        if (provider.Equals("Simulated", StringComparison.OrdinalIgnoreCase))
        {
            if (!_environment.IsDevelopment() && !_pricingOptions.AllowSimulatedPurchases)
            {
                _logger.LogWarning("Rejected simulated purchase attempt by user {UserId} in non-development environment.", userId);
                throw new InvalidOperationException("Simulated payment purchases are disabled in production. A verified store billing transaction from Google Play or Apple App Store is required.");
            }
        }
        else
        {
            // Real store billing provider (e.g. GooglePlayBilling, AppleInAppPurchase, Stripe)
            if (string.IsNullOrWhiteSpace(dto.ExternalTransactionId))
            {
                throw new ArgumentException($"A valid external transaction ID or receipt token is required for payment provider '{provider}'.");
            }

            // In production, real store receipts require server-to-server verification with Apple / Google Play Developer APIs.
            // When external store verification keys are not yet configured and simulated purchases are disallowed, reject unverified client claims.
            if (!_environment.IsDevelopment() && !_pricingOptions.AllowSimulatedPurchases)
            {
                _logger.LogError("Server-side receipt verification for '{Provider}' is not configured in production settings.", provider);
                throw new InvalidOperationException($"Server-side receipt verification for payment provider '{provider}' is not configured. Active Google Play / App Store Server API credentials are required.");
            }
            else
            {
                _logger.LogWarning("Processing purchase with provider '{Provider}' in test/development mode.", provider);
            }
        }

        if (string.IsNullOrWhiteSpace(dto.IdempotencyKey))
        {
            throw new ArgumentException("IdempotencyKey is required to prevent duplicate credit delivery.");
        }

        var idempotencyKey = dto.IdempotencyKey.Trim();

        // Idempotency check: prevent duplicate credit delivery
        var existingPurchase = await _dbContext.Purchases
            .FirstOrDefaultAsync(p => p.IdempotencyKey == idempotencyKey, ct);

        if (existingPurchase != null)
        {
            if (existingPurchase.UserId != userId)
            {
                _logger.LogWarning(
                    "Idempotency key {Key} already belongs to another user. Rejecting for {UserId}.",
                    idempotencyKey,
                    userId);
                throw new InvalidOperationException("This purchase idempotency key was already used by another account.");
            }

            _logger.LogInformation("Duplicate purchase request detected with idempotency key: {Key}", idempotencyKey);
            var currentUser = await _dbContext.Users.FirstAsync(u => u.Id == userId, ct);
            return new PurchaseResultDto(existingPurchase.Id, existingPurchase.Status, existingPurchase.CreditsAdded, currentUser.AvailableCredits);
        }

        // Replay check: prevent submitting the same external transaction receipt multiple times
        if (!string.IsNullOrWhiteSpace(dto.ExternalTransactionId))
        {
            var existingTxn = await _dbContext.Purchases
                .FirstOrDefaultAsync(p => p.PaymentProvider == provider && p.ExternalTransactionId == dto.ExternalTransactionId, ct);
            if (existingTxn != null)
            {
                if (existingTxn.UserId != userId)
                {
                    _logger.LogWarning(
                        "External transaction {TxnId} already recorded for another user. Rejecting for {UserId}.",
                        dto.ExternalTransactionId,
                        userId);
                    throw new InvalidOperationException("This external transaction was already recorded for another account.");
                }

                _logger.LogWarning("Duplicate external transaction ID detected: {TxnId} for provider {Provider}", dto.ExternalTransactionId, provider);
                var currentUser = await _dbContext.Users.FirstAsync(u => u.Id == userId, ct);
                return new PurchaseResultDto(existingTxn.Id, existingTxn.Status, existingTxn.CreditsAdded, currentUser.AvailableCredits);
            }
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
            PaymentProvider = provider,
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

        try
        {
            await _dbContext.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            // Concurrent duplicate insert on unique IdempotencyKey / external txn — return idempotent result.
            _dbContext.ChangeTracker.Clear();
            var raced = await _dbContext.Purchases
                .AsNoTracking()
                .FirstOrDefaultAsync(p => p.IdempotencyKey == idempotencyKey && p.UserId == userId, ct);
            if (raced != null)
            {
                var balance = await _dbContext.Users.AsNoTracking()
                    .Where(u => u.Id == userId)
                    .Select(u => u.AvailableCredits)
                    .FirstAsync(ct);
                return new PurchaseResultDto(raced.Id, raced.Status, raced.CreditsAdded, balance);
            }

            throw;
        }

        _logger.LogInformation("Processed purchase {PurchaseId} for user {UserId}. Added {Credits} credits.",
            purchase.Id, userId, package.Credits);

        return new PurchaseResultDto(purchase.Id, purchase.Status, purchase.CreditsAdded, user.AvailableCredits);
    }
}

