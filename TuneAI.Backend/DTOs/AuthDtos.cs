namespace TuneAI.Backend.DTOs;

public record RegisterRequestDto(
    string Email,
    string Password,
    string DisplayName
);

public record LoginRequestDto(
    string Email,
    string Password
);

public record RefreshTokenRequestDto(
    string RefreshToken
);

public record UserProfileDto(
    Guid Id,
    string Email,
    string DisplayName,
    string Role,
    int AvailableCredits,
    DateTime CreatedAtUtc
);

public record AuthResponseDto(
    string AccessToken,
    string RefreshToken,
    int ExpiresInSeconds,
    UserProfileDto User
);

public record UpdateProfileRequestDto(
    string? DisplayName,
    string? CurrentPassword,
    string? NewPassword
);

public record AdminSetupRequestDto(
    string Email,
    string Password,
    string DisplayName,
    string? SetupSecret = null
);
