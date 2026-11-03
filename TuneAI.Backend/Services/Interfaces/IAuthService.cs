using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface IAuthService
{
    Task<AuthResponseDto> RegisterAsync(RegisterRequestDto dto, CancellationToken ct = default);
    Task<AuthResponseDto> LoginAsync(LoginRequestDto dto, CancellationToken ct = default);
    Task<AuthResponseDto> RefreshTokenAsync(string refreshToken, CancellationToken ct = default);
    Task<UserProfileDto> GetProfileAsync(Guid userId, CancellationToken ct = default);
    Task<UserProfileDto> UpdateProfileAsync(Guid userId, UpdateProfileRequestDto dto, CancellationToken ct = default);
    Task<bool> DeleteAccountAsync(Guid userId, CancellationToken ct = default);
    Task<bool> RevokeRefreshTokenAsync(Guid userId, CancellationToken ct = default);
    Task<AuthResponseDto> SetupInitialAdminAsync(AdminSetupRequestDto dto, CancellationToken ct = default);

    Task<ForgotPasswordResponseDto> ForgotPasswordAsync(ForgotPasswordRequestDto dto, CancellationToken ct = default);

    Task ResetPasswordAsync(ResetPasswordRequestDto dto, CancellationToken ct = default);
}
