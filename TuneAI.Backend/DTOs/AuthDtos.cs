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

public record ForgotPasswordRequestDto(string Email);

public record ForgotPasswordResponseDto(
    string Message,
    /// <summary>Only populated in Development when the account exists (no SMTP yet).</summary>
    string? DevelopmentResetToken = null
);

public record ResetPasswordRequestDto(
    string Email,
    string Token,
    string NewPassword
);
