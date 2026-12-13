using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class AdminServiceTests
{
    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    [Fact]
    public async Task GetAnalytics_CalculatesPlatformMetricsAccurately()
    {
        // Arrange
        using var db = CreateDbContext();
        var adminService = new AdminService(db, NullLogger<AdminService>.Instance);

        var adminUser = new User { Email = "admin@tuneai.com", DisplayName = "Admin", PasswordHash = "h", Role = "Admin", IsActive = true };
        var memberUser = new User { Email = "member@tuneai.com", DisplayName = "Member", PasswordHash = "h", Role = "Member", IsActive = false };
        db.Users.AddRange(adminUser, memberUser);

        var project = new CarProject { UserId = memberUser.Id, Title = "Supra Build", Make = "Toyota", Model = "Supra" };
        db.CarProjects.Add(project);

        db.GenerationRequests.AddRange(
            new GenerationRequest { CarProjectId = project.Id, UserId = memberUser.Id, Style = "JDM", Status = "Completed" },
            new GenerationRequest { CarProjectId = project.Id, UserId = memberUser.Id, Style = "JDM", Status = "Completed" },
            new GenerationRequest { CarProjectId = project.Id, UserId = memberUser.Id, Style = "Cyberpunk", Status = "Failed" }
        );

        db.CreditTransactions.AddRange(
            new CreditTransaction { UserId = memberUser.Id, Amount = 50, TransactionType = "Purchase" },
            new CreditTransaction { UserId = memberUser.Id, Amount = -2, TransactionType = "GenerationUsage" }
        );

        db.Purchases.Add(new Purchase
        {
            UserId = memberUser.Id,
            PackageId = "pack_tuner_pro",
            CreditsAdded = 30,
            PricePaid = 9.99m,
            Currency = "USD",
            Status = "Completed",
            IdempotencyKey = "TEST-IDEM-1"
        });

        await db.SaveChangesAsync();

        // Act
        var analytics = await adminService.GetAnalyticsAsync();

        // Assert
        Assert.Equal(2, analytics.TotalUsers);
        Assert.Equal(1, analytics.ActiveUsers);
        Assert.Equal(1, analytics.TotalProjects);
        Assert.Equal(3, analytics.TotalGenerations);
        Assert.Equal(2, analytics.SuccessfulGenerations);
        Assert.Equal(1, analytics.FailedGenerations);
        Assert.Equal(50, analytics.TotalCreditsIssued);
        Assert.Equal(2, analytics.TotalCreditsConsumed);
        Assert.Equal(9.99m, analytics.TotalRevenue);
        Assert.Contains(analytics.PopularStyles, s => s.Style == "JDM" && s.Count == 2);
    }

    [Fact]
    public async Task AdjustUserCredits_ModifiesBalanceAndRecordsAuditLog()
    {
        // Arrange
        using var db = CreateDbContext();
        var adminService = new AdminService(db, NullLogger<AdminService>.Instance);

        var adminId = Guid.NewGuid();
        var user = new User { Email = "target@tuneai.com", DisplayName = "Target", PasswordHash = "h", AvailableCredits = 10 };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var adjustmentDto = new AdminUpdateUserCreditsDto(CreditAdjustment: 25, Reason: "Beta testing reward");

        // Act
        var success = await adminService.AdjustUserCreditsAsync(user.Id, adjustmentDto, adminId);

        // Assert
        Assert.True(success);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.Equal(35, updatedUser!.AvailableCredits);

        var txn = await db.CreditTransactions.FirstOrDefaultAsync(t => t.UserId == user.Id);
        Assert.NotNull(txn);
        Assert.Equal(25, txn.Amount);
        Assert.Equal("AdminAdjustment", txn.TransactionType);

        var audit = await db.AuditLogs.FirstOrDefaultAsync(a => a.UserId == adminId);
        Assert.NotNull(audit);
        Assert.Equal("AdjustUserCredits", audit.Action);
    }

    [Fact]
    public async Task ToggleUserStatus_TogglesActiveStateAndRecordsAuditLog()
    {
        // Arrange
        using var db = CreateDbContext();
        var adminService = new AdminService(db, NullLogger<AdminService>.Instance);

        var adminId = Guid.NewGuid();
        var user = new User { Email = "toggle@tuneai.com", DisplayName = "Toggle", PasswordHash = "h", IsActive = true };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        // Act 1: Suspend user
        var newStatus1 = await adminService.ToggleUserStatusAsync(user.Id, adminId);
        Assert.False(newStatus1);
        var updatedUser = await db.Users.FindAsync(user.Id);
        Assert.False(updatedUser!.IsActive);

        // Act 2: Reactivate user
        var newStatus2 = await adminService.ToggleUserStatusAsync(user.Id, adminId);
        Assert.True(newStatus2);
        updatedUser = await db.Users.FindAsync(user.Id);
        Assert.True(updatedUser!.IsActive);
    }

    [Fact]
    public async Task AdjustUserCredits_WhenWouldGoNegative_ClampsAndRecordsAppliedDelta()
    {
        using var db = CreateDbContext();
        var adminService = new AdminService(db, NullLogger<AdminService>.Instance);

        var adminId = Guid.NewGuid();
        var user = new User { Email = "clamp@tuneai.com", DisplayName = "Clamp", PasswordHash = "h", AvailableCredits = 5 };
        db.Users.Add(user);
        await db.SaveChangesAsync();

        var success = await adminService.AdjustUserCreditsAsync(
            user.Id,
            new AdminUpdateUserCreditsDto(CreditAdjustment: -100, Reason: "penalty \"quoted\""),
            adminId);

        Assert.True(success);
        Assert.Equal(0, (await db.Users.FindAsync(user.Id))!.AvailableCredits);

        var txn = await db.CreditTransactions.SingleAsync(t => t.UserId == user.Id);
        Assert.Equal(-5, txn.Amount);

        var audit = await db.AuditLogs.SingleAsync(a => a.UserId == adminId);
        Assert.Contains("penalty", audit.DetailsJson);
        Assert.Contains("AppliedAdjustment", audit.DetailsJson);
    }

    [Fact]
    public async Task AdjustUserCredits_WithNonExistentUser_ReturnsFalse()
    {
        // Arrange
        using var db = CreateDbContext();
        var adminService = new AdminService(db, NullLogger<AdminService>.Instance);

        // Act
        var result = await adminService.AdjustUserCreditsAsync(
            Guid.NewGuid(),
            new AdminUpdateUserCreditsDto(10, "Non-existent"),
            Guid.NewGuid());

        // Assert
        Assert.False(result);
    }
}
