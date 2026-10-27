using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class CreditServiceTests
{
    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    private CreditService CreateService(TuneAIDbContext db, CreditPricingOptions? pricing = null)
    {
        return new CreditService(
            db,
            Options.Create(pricing ?? new CreditPricingOptions()),
            NullLogger<CreditService>.Instance);
    }

    [Fact]
    public async Task DeductCreditsAtomic_WithSufficientBalance_DeductsAndRecordsTransaction()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateService(db);

        var user = new User
        {
            Email = "tuner@tuneai.app",
            DisplayName = "Tuner",
            PasswordHash = "hash",
            AvailableCredits = 5
        };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        // Act
        var result = await service.DeductCreditsAtomicAsync(user.Id, 2, "Tuning request");

        // Assert
        Assert.True(result);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(3, updatedUser!.AvailableCredits);

        var txn = await db.CreditTransactions.FirstOrDefaultAsync(t => t.UserId == user.Id);
        Assert.NotNull(txn);
        Assert.Equal(-2, txn.Amount);
        Assert.Equal("GenerationUsage", txn.TransactionType);
    }

    [Fact]
    public async Task DeductCreditsAtomic_WithInsufficientBalance_ReturnsFalseAndDoesNotDeduct()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateService(db);

        var user = new User
        {
            Email = "poor@tuneai.app",
            DisplayName = "Poor Tuner",
            PasswordHash = "hash",
            AvailableCredits = 1
        };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        // Act
        var result = await service.DeductCreditsAtomicAsync(user.Id, 2, "Expensive request");

        // Assert
        Assert.False(result);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(1, updatedUser!.AvailableCredits);
        Assert.Empty(db.CreditTransactions);
    }

    [Fact]
    public async Task RefundCreditsAtomic_RefundsCreditsAndPreventsDuplicateRefund()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateService(db);

        var requestId = Guid.NewGuid();
        var user = new User
        {
            Email = "refund@tuneai.app",
            DisplayName = "Refund User",
            PasswordHash = "hash",
            AvailableCredits = 0
        };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        // Act 1: Initial refund
        var refund1 = await service.RefundCreditsAtomicAsync(user.Id, 1, "Failed generation refund", requestId);

        // Assert 1
        Assert.True(refund1);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(1, updatedUser!.AvailableCredits);

        // Act 2: Attempt duplicate refund for the same request
        var refund2 = await service.RefundCreditsAtomicAsync(user.Id, 1, "Duplicate refund attempt", requestId);

        // Assert 2: Balance should NOT increase again
        updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(1, updatedUser!.AvailableCredits);
        Assert.Single(db.CreditTransactions.Where(t => t.TransactionType == "Refund"));
    }

    [Fact]
    public async Task ProcessPurchase_WithSameIdempotencyKey_PreventsDoubleCreditDelivery()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateService(db);

        var user = new User
        {
            Email = "buyer@tuneai.app",
            DisplayName = "Buyer",
            PasswordHash = "hash",
            AvailableCredits = 0
        };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var request = new PurchaseCreditsRequestDto("pack_starter", "Simulated", "TXN-1", "IDEM-KEY-UNIQUE-123");

        // Act 1: First purchase call
        var result1 = await service.ProcessPurchaseAsync(user.Id, request);
        Assert.Equal(10, result1.NewBalance);

        // Act 2: Duplicate webhook / repeated user button press with same idempotency key
        var result2 = await service.ProcessPurchaseAsync(user.Id, request);

        // Assert: Credits should remain 10 (NOT 20)
        Assert.Equal(10, result2.NewBalance);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(10, updatedUser!.AvailableCredits);
        Assert.Single(db.Purchases);
    }

    [Fact]
    public void GetAvailablePackages_ReturnsConfiguredCreditPackages()
    {
        // Arrange
        using var db = CreateDbContext();
        var customPricing = new CreditPricingOptions
        {
            Packages = new List<CreditPackageConfig>
            {
                new() { Id = "custom_promo", Name = "Promo Pack", Credits = 50, Price = 12.50m, Currency = "USD", IsPopular = true }
            }
        };
        var service = CreateService(db, customPricing);

        // Act
        var packages = service.GetAvailablePackages();

        // Assert
        Assert.Single(packages);
        Assert.Equal("custom_promo", packages[0].Id);
        Assert.Equal(50, packages[0].Credits);
        Assert.Equal(12.50m, packages[0].Price);
    }
}
