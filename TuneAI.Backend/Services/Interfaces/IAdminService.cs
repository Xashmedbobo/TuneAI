using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface IAdminService
{
    Task<AdminAnalyticsDto> GetAnalyticsAsync(CancellationToken ct = default);

    Task<PagedResultDto<AdminUserListItemDto>> GetUsersAsync(
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default);

    Task<bool> AdjustUserCreditsAsync(
        Guid targetUserId,
        AdminUpdateUserCreditsDto dto,
        Guid adminUserId,
        CancellationToken ct = default);

    Task<bool> ToggleUserStatusAsync(Guid targetUserId, Guid adminUserId, CancellationToken ct = default);
}
