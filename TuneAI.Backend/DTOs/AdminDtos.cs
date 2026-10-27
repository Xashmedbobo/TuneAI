namespace TuneAI.Backend.DTOs;

public record NotificationDto(
    Guid Id,
    string Title,
    string Message,
    string Type,
    bool IsRead,
    DateTime CreatedAtUtc
);

public record AdminAnalyticsDto(
    int TotalUsers,
    int ActiveUsers,
    int TotalProjects,
    int TotalGenerations,
    int SuccessfulGenerations,
    int FailedGenerations,
    int TotalCreditsIssued,
    int TotalCreditsConsumed,
    decimal TotalRevenue,
    List<PopularStyleStatDto> PopularStyles
);

public record PopularStyleStatDto(
    string Style,
    int Count
);

public record AdminUserListItemDto(
    Guid Id,
    string Email,
    string DisplayName,
    string Role,
    int AvailableCredits,
    bool IsActive,
    int ProjectCount,
    int GenerationCount,
    DateTime CreatedAtUtc
);

public record AdminUpdateUserCreditsDto(
    int CreditAdjustment,
    string Reason
);

public record AdminUpdatePricingDto(
    string Key,
    int Value
);
