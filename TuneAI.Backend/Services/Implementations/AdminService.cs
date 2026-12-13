using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class AdminService : IAdminService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly ILogger<AdminService> _logger;

    public AdminService(TuneAIDbContext dbContext, ILogger<AdminService> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    public async Task<AdminAnalyticsDto> GetAnalyticsAsync(CancellationToken ct = default)
    {
        var totalUsers = await _dbContext.Users.CountAsync(ct);
        var activeUsers = await _dbContext.Users.CountAsync(u => u.IsActive, ct);
        var totalProjects = await _dbContext.CarProjects.CountAsync(ct);
        var totalGenerations = await _dbContext.GenerationRequests.CountAsync(ct);
        var successfulGenerations = await _dbContext.GenerationRequests.CountAsync(g => g.Status == "Completed", ct);
        var failedGenerations = await _dbContext.GenerationRequests.CountAsync(g => g.Status == "Failed", ct);

        var totalCreditsIssued = await _dbContext.CreditTransactions
            .Where(t => t.Amount > 0)
            .SumAsync(t => (int?)t.Amount, ct) ?? 0;

        var totalCreditsConsumed = Math.Abs(await _dbContext.CreditTransactions
            .Where(t => t.Amount < 0)
            .SumAsync(t => (int?)t.Amount, ct) ?? 0);

        var totalRevenue = await _dbContext.Purchases
            .Where(p => p.Status == "Completed")
            .SumAsync(p => (decimal?)p.PricePaid, ct) ?? 0m;

        var popularStylesData = await _dbContext.GenerationRequests
            .GroupBy(g => g.Style)
            .Select(grp => new { Style = grp.Key, Count = grp.Count() })
            .OrderByDescending(s => s.Count)
            .Take(10)
            .ToListAsync(ct);

        var popularStyles = popularStylesData
            .Select(s => new PopularStyleStatDto(s.Style, s.Count))
            .ToList();

        return new AdminAnalyticsDto(
            TotalUsers: totalUsers,
            ActiveUsers: activeUsers,
            TotalProjects: totalProjects,
            TotalGenerations: totalGenerations,
            SuccessfulGenerations: successfulGenerations,
            FailedGenerations: failedGenerations,
            TotalCreditsIssued: totalCreditsIssued,
            TotalCreditsConsumed: totalCreditsConsumed,
            TotalRevenue: totalRevenue,
            PopularStyles: popularStyles
        );
    }

    public async Task<PagedResultDto<AdminUserListItemDto>> GetUsersAsync(
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default)
    {
        if (pageNumber < 1) pageNumber = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 20;

        var query = _dbContext.Users.AsNoTracking();
        var totalCount = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(u => u.CreatedAtUtc)
            .Skip((pageNumber - 1) * pageSize)
            .Take(pageSize)
            .Select(u => new AdminUserListItemDto(
                u.Id,
                u.Email,
                u.DisplayName,
                u.Role,
                u.AvailableCredits,
                u.IsActive,
                u.CarProjects.Count,
                u.GenerationRequests.Count,
                u.CreatedAtUtc
            ))
            .ToListAsync(ct);

        var totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);

        return new PagedResultDto<AdminUserListItemDto>(items, totalCount, pageNumber, pageSize, totalPages);
    }

    public async Task<bool> AdjustUserCreditsAsync(
        Guid targetUserId,
        AdminUpdateUserCreditsDto dto,
        Guid adminUserId,
        CancellationToken ct = default)
    {
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == targetUserId, ct);
        if (user == null) return false;

        var previousBalance = user.AvailableCredits;
        var appliedDelta = dto.CreditAdjustment;
        var newBalance = previousBalance + appliedDelta;
        if (newBalance < 0)
        {
            appliedDelta = -previousBalance;
            newBalance = 0;
        }

        user.AvailableCredits = newBalance;
        user.UpdatedAtUtc = DateTime.UtcNow;

        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = targetUserId,
            Amount = appliedDelta,
            TransactionType = "AdminAdjustment",
            Description = $"Admin adjustment by {adminUserId}: {dto.Reason}",
            CreatedAtUtc = DateTime.UtcNow
        });

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserId = adminUserId,
            Action = "AdjustUserCredits",
            EntityName = "User",
            EntityId = targetUserId.ToString(),
            DetailsJson = JsonSerializer.Serialize(new
            {
                RequestedAdjustment = dto.CreditAdjustment,
                AppliedAdjustment = appliedDelta,
                PreviousBalance = previousBalance,
                NewBalance = newBalance,
                Reason = dto.Reason
            }),
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        return true;
    }

    public async Task<bool> ToggleUserStatusAsync(Guid targetUserId, Guid adminUserId, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == targetUserId, ct);
        if (user == null) return false;

        user.IsActive = !user.IsActive;
        user.UpdatedAtUtc = DateTime.UtcNow;

        if (!user.IsActive)
        {
            user.RefreshToken = null;
            user.RefreshTokenExpiryUtc = null;
        }

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserId = adminUserId,
            Action = user.IsActive ? "ActivateUser" : "DeactivateUser",
            EntityName = "User",
            EntityId = targetUserId.ToString(),
            DetailsJson = JsonSerializer.Serialize(new { NewStatus = user.IsActive }),
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        return user.IsActive;
    }
}
