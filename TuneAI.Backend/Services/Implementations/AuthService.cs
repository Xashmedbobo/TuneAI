using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class AuthService : IAuthService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly JwtOptions _jwtOptions;
    private readonly AdminSetupOptions _adminSetupOptions;
    private readonly IEmailSender _emailSender;
    private readonly IHostEnvironment _environment;
    private readonly ILogger<AuthService> _logger;

    public AuthService(
        TuneAIDbContext dbContext,
        IOptions<JwtOptions> jwtOptions,
        IOptions<AdminSetupOptions> adminSetupOptions,
        IEmailSender emailSender,
        IHostEnvironment environment,
        ILogger<AuthService> logger)
    {
        _dbContext = dbContext;
        _jwtOptions = jwtOptions.Value;
        _adminSetupOptions = adminSetupOptions?.Value ?? new AdminSetupOptions();
        _emailSender = emailSender;
        _environment = environment;
        _logger = logger;
    }

    public async Task<AuthResponseDto> RegisterAsync(RegisterRequestDto dto, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(dto.Email) || string.IsNullOrWhiteSpace(dto.Password))
        {
            throw new ArgumentException("Email and password are required.");
        }

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();

        var existingUser = await _dbContext.Users.AnyAsync(u => u.Email == normalizedEmail, ct);
        if (existingUser)
        {
            throw new InvalidOperationException("A user with this email already exists.");
        }

        var passwordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password);
        var refreshToken = GenerateRefreshTokenString();

        var user = new User
        {
            Email = normalizedEmail,
            DisplayName = string.IsNullOrWhiteSpace(dto.DisplayName) ? "Tuner" : dto.DisplayName.Trim(),
            PasswordHash = passwordHash,
            Role = "User",
            AvailableCredits = 10, // Initial grant
            IsActive = true,
            RefreshToken = refreshToken,
            RefreshTokenExpiryUtc = DateTime.UtcNow.AddDays(_jwtOptions.RefreshTokenExpirationDays),
            CreatedAtUtc = DateTime.UtcNow,
            UpdatedAtUtc = DateTime.UtcNow
        };

        _dbContext.Users.Add(user);

        // Record initial credit grant transaction
        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = user.Id,
            Amount = 10,
            TransactionType = "InitialGrant",
            Description = "Welcome starter bonus (10 credits)"
        });

        // Record initial welcome notification
        _dbContext.Notifications.Add(new Notification
        {
            UserId = user.Id,
            Title = "Welcome to TuneAI!",
            Message = "You have received 10 free credits to start your first car tuning concept.",
            Type = "SystemNotice"
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Registered new user: {Email} ({UserId})", user.Email, user.Id);

        var (accessToken, expiresIn) = GenerateAccessToken(user);

        return new AuthResponseDto(
            AccessToken: accessToken,
            RefreshToken: refreshToken,
            ExpiresInSeconds: expiresIn,
            User: MapToProfileDto(user)
        );
    }

    public async Task<AuthResponseDto> LoginAsync(LoginRequestDto dto, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(dto.Email) || string.IsNullOrWhiteSpace(dto.Password))
        {
            throw new ArgumentException("Email and password are required.");
        }

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);

        if (user == null || !user.IsActive)
        {
            throw new UnauthorizedAccessException("Invalid email or password.");
        }

        bool isPasswordValid = BCrypt.Net.BCrypt.Verify(dto.Password, user.PasswordHash);
        if (!isPasswordValid)
        {
            throw new UnauthorizedAccessException("Invalid email or password.");
        }

        var newRefreshToken = GenerateRefreshTokenString();
        user.RefreshToken = newRefreshToken;
        user.RefreshTokenExpiryUtc = DateTime.UtcNow.AddDays(_jwtOptions.RefreshTokenExpirationDays);
        user.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("User logged in successfully: {Email}", user.Email);

        var (accessToken, expiresIn) = GenerateAccessToken(user);

        return new AuthResponseDto(
            AccessToken: accessToken,
            RefreshToken: newRefreshToken,
            ExpiresInSeconds: expiresIn,
            User: MapToProfileDto(user)
        );
    }

    public async Task<AuthResponseDto> RefreshTokenAsync(string refreshToken, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(refreshToken))
        {
            throw new ArgumentException("Refresh token is required.");
        }

        var user = await _dbContext.Users.FirstOrDefaultAsync(
            u => u.RefreshToken == refreshToken && u.RefreshTokenExpiryUtc > DateTime.UtcNow, ct);

        if (user == null || !user.IsActive)
        {
            throw new UnauthorizedAccessException("Invalid or expired refresh token.");
        }

        var newRefreshToken = GenerateRefreshTokenString();
        user.RefreshToken = newRefreshToken;
        user.RefreshTokenExpiryUtc = DateTime.UtcNow.AddDays(_jwtOptions.RefreshTokenExpirationDays);
        user.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);

        var (accessToken, expiresIn) = GenerateAccessToken(user);

        return new AuthResponseDto(
            AccessToken: accessToken,
            RefreshToken: newRefreshToken,
            ExpiresInSeconds: expiresIn,
            User: MapToProfileDto(user)
        );
    }

    public async Task<UserProfileDto> GetProfileAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            throw new KeyNotFoundException("User not found.");
        }

        return MapToProfileDto(user);
    }

    public async Task<UserProfileDto> UpdateProfileAsync(Guid userId, UpdateProfileRequestDto dto, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            throw new KeyNotFoundException("User not found.");
        }

        if (!string.IsNullOrWhiteSpace(dto.DisplayName))
        {
            user.DisplayName = dto.DisplayName.Trim();
        }

        if (!string.IsNullOrWhiteSpace(dto.NewPassword))
        {
            if (string.IsNullOrWhiteSpace(dto.CurrentPassword) ||
                !BCrypt.Net.BCrypt.Verify(dto.CurrentPassword, user.PasswordHash))
            {
                throw new UnauthorizedAccessException("Current password is incorrect.");
            }

            user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(dto.NewPassword);
            // Match ResetPasswordAsync — invalidate sessions after credential change.
            user.RefreshToken = null;
            user.RefreshTokenExpiryUtc = null;
        }

        user.UpdatedAtUtc = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(ct);

        return MapToProfileDto(user);
    }

    public async Task<bool> DeleteAccountAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            return false;
        }

        // Stop in-flight workers from continuing after account teardown.
        var inFlight = await _dbContext.GenerationRequests
            .Where(g => g.UserId == userId && (g.Status == "Pending" || g.Status == "Processing"))
            .ToListAsync(ct);
        foreach (var request in inFlight)
        {
            request.Status = "Failed";
            request.ErrorCode = "ACCOUNT_DELETED";
            request.ErrorMessage = "User account was deleted before generation finished.";
            request.CompletedAtUtc = DateTime.UtcNow;
        }

        if (inFlight.Count > 0)
        {
            await _dbContext.SaveChangesAsync(ct);
        }

        // Explicit teardown avoids SQL Server NO ACTION FK failures:
        // GenerationRequests.UserId, GeneratedImages.CarProjectId, CreditTransactions → Generation/Purchase.
        var projectIds = await _dbContext.CarProjects
            .Where(p => p.UserId == userId)
            .Select(p => p.Id)
            .ToListAsync(ct);

        var generationIds = await _dbContext.GenerationRequests
            .Where(g => g.UserId == userId || projectIds.Contains(g.CarProjectId))
            .Select(g => g.Id)
            .ToListAsync(ct);

        var creditTransactions = await _dbContext.CreditTransactions
            .Where(t => t.UserId == userId
                        || (t.GenerationRequestId != null && generationIds.Contains(t.GenerationRequestId.Value)))
            .ToListAsync(ct);
        _dbContext.CreditTransactions.RemoveRange(creditTransactions);

        var generatedImages = await _dbContext.GeneratedImages
            .Where(i => generationIds.Contains(i.GenerationRequestId) || projectIds.Contains(i.CarProjectId))
            .ToListAsync(ct);
        _dbContext.GeneratedImages.RemoveRange(generatedImages);

        var generationRequests = await _dbContext.GenerationRequests
            .Where(g => generationIds.Contains(g.Id))
            .ToListAsync(ct);
        _dbContext.GenerationRequests.RemoveRange(generationRequests);

        var projects = await _dbContext.CarProjects
            .Where(p => projectIds.Contains(p.Id))
            .ToListAsync(ct);
        _dbContext.CarProjects.RemoveRange(projects);

        var purchases = await _dbContext.Purchases
            .Where(p => p.UserId == userId)
            .ToListAsync(ct);
        _dbContext.Purchases.RemoveRange(purchases);

        var notifications = await _dbContext.Notifications
            .Where(n => n.UserId == userId)
            .ToListAsync(ct);
        _dbContext.Notifications.RemoveRange(notifications);

        var auditLogs = await _dbContext.AuditLogs
            .Where(a => a.UserId == userId)
            .ToListAsync(ct);
        _dbContext.AuditLogs.RemoveRange(auditLogs);

        _dbContext.Users.Remove(user);
        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("User account deleted: {UserId}", userId);
        return true;
    }

    public async Task<bool> RevokeRefreshTokenAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, ct);
        if (user == null)
        {
            return false;
        }

        user.RefreshToken = null;
        user.RefreshTokenExpiryUtc = null;
        user.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Revoked refresh token for user {UserId}", userId);
        return true;
    }

    private (string token, int expiresInSeconds) GenerateAccessToken(User user)
    {
        var tokenHandler = new JwtSecurityTokenHandler();
        var key = Encoding.UTF8.GetBytes(_jwtOptions.Secret);
        var expires = DateTime.UtcNow.AddMinutes(_jwtOptions.AccessTokenExpirationMinutes);

        var tokenDescriptor = new SecurityTokenDescriptor
        {
            Subject = new ClaimsIdentity(new[]
            {
                new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
                new Claim(ClaimTypes.Email, user.Email),
                new Claim(ClaimTypes.Name, user.DisplayName),
                new Claim(ClaimTypes.Role, user.Role)
            }),
            Expires = expires,
            Issuer = _jwtOptions.Issuer,
            Audience = _jwtOptions.Audience,
            SigningCredentials = new SigningCredentials(
                new SymmetricSecurityKey(key),
                SecurityAlgorithms.HmacSha256Signature)
        };

        var token = tokenHandler.CreateToken(tokenDescriptor);
        var tokenString = tokenHandler.WriteToken(token);
        var expiresInSeconds = (int)(expires - DateTime.UtcNow).TotalSeconds;

        return (tokenString, expiresInSeconds);
    }

    private static string GenerateRefreshTokenString()
    {
        var randomNumber = new byte[64];
        using var rng = RandomNumberGenerator.Create();
        rng.GetBytes(randomNumber);
        return Convert.ToBase64String(randomNumber);
    }

    public async Task<AuthResponseDto> SetupInitialAdminAsync(AdminSetupRequestDto dto, CancellationToken ct = default)
    {
        // 1. Check if any admin account already exists
        var adminExists = await _dbContext.Users.AnyAsync(u => u.Role == "Admin", ct);
        if (adminExists)
        {
            throw new InvalidOperationException("Initial administrator account already exists. Administrator setup is permanently locked.");
        }

        var configuredSecret = _adminSetupOptions.SetupSecret?.Trim() ?? string.Empty;
        if (string.IsNullOrEmpty(configuredSecret))
        {
            if (!_environment.IsDevelopment())
            {
                throw new InvalidOperationException("Administrator setup is disabled because AdminSetup:SetupSecret is not configured.");
            }
        }
        else if (!string.Equals(configuredSecret, dto.SetupSecret?.Trim(), StringComparison.Ordinal))
        {
            _logger.LogWarning("Rejected admin setup attempt due to invalid SetupSecret.");
            throw new UnauthorizedAccessException("Invalid administrator setup secret.");
        }

        if (string.IsNullOrWhiteSpace(dto.Email) || string.IsNullOrWhiteSpace(dto.Password))
        {
            throw new ArgumentException("Admin email and password are required.");
        }

        if (dto.Password.Length < 10)
        {
            throw new ArgumentException("Administrator password must be at least 10 characters long.");
        }

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        var existingUser = await _dbContext.Users.AnyAsync(u => u.Email == normalizedEmail, ct);
        if (existingUser)
        {
            throw new InvalidOperationException("A user with this email already exists.");
        }

        var passwordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password);
        var refreshToken = GenerateRefreshTokenString();

        var admin = new User
        {
            Email = normalizedEmail,
            DisplayName = string.IsNullOrWhiteSpace(dto.DisplayName) ? "TuneAI Administrator" : dto.DisplayName.Trim(),
            PasswordHash = passwordHash,
            Role = "Admin",
            AvailableCredits = 500,
            IsActive = true,
            RefreshToken = refreshToken,
            RefreshTokenExpiryUtc = DateTime.UtcNow.AddDays(_jwtOptions.RefreshTokenExpirationDays),
            CreatedAtUtc = DateTime.UtcNow,
            UpdatedAtUtc = DateTime.UtcNow
        };

        _dbContext.Users.Add(admin);

        _dbContext.CreditTransactions.Add(new CreditTransaction
        {
            UserId = admin.Id,
            Amount = 500,
            TransactionType = "InitialGrant",
            Description = "Administrator bootstrap credit grant",
            CreatedAtUtc = DateTime.UtcNow
        });

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserId = admin.Id,
            Action = "InitialAdminSetup",
            EntityName = "Users",
            EntityId = admin.Id.ToString(),
            DetailsJson = "Initial administrator bootstrap account created securely.",
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Initial administrator account {Email} created successfully. Setup is now locked.", normalizedEmail);

        var (accessToken, expiresInSeconds) = GenerateAccessToken(admin);

        return new AuthResponseDto(
            AccessToken: accessToken,
            RefreshToken: refreshToken,
            ExpiresInSeconds: expiresInSeconds,
            User: MapToProfileDto(admin)
        );
    }

    public async Task<ForgotPasswordResponseDto> ForgotPasswordAsync(
        ForgotPasswordRequestDto dto,
        CancellationToken ct = default)
    {
        const string genericMessage =
            "If an account exists for that email, password reset instructions have been issued.";

        if (string.IsNullOrWhiteSpace(dto.Email))
        {
            throw new ArgumentException("Email is required.");
        }

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);

        if (user == null || !user.IsActive)
        {
            // Same response either way — avoid account enumeration.
            return new ForgotPasswordResponseDto(genericMessage);
        }

        var rawToken = GeneratePasswordResetToken();
        user.PasswordResetTokenHash = HashPasswordResetToken(rawToken);
        user.PasswordResetTokenExpiryUtc = DateTime.UtcNow.AddHours(1);
        user.UpdatedAtUtc = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(ct);

        var emailBody =
            $"A password reset was requested for your TuneAI account.\n\n" +
            $"Reset token (valid 1 hour):\n{rawToken}\n\n" +
            "Open the TuneAI app → Forgot password → enter this token with your new password.\n" +
            "If you did not request this, you can ignore this message.";

        try
        {
            await _emailSender.SendAsync(
                user.Email,
                "TuneAI password reset",
                emailBody,
                ct);
        }
        catch (Exception ex)
        {
            // Token is already stored; do not leak delivery failures to the client.
            _logger.LogError(ex, "Failed to send password-reset email to {Email}", user.Email);
        }

        _logger.LogInformation(
            "Password reset token issued for {Email} (expires {ExpiryUtc:o}).",
            user.Email,
            user.PasswordResetTokenExpiryUtc);

        // Expose token only in Development for local QA / mobile reset UI when SMTP is stubbed.
        var developmentToken = _environment.IsDevelopment() ? rawToken : null;
        return new ForgotPasswordResponseDto(genericMessage, developmentToken);
    }

    public async Task ResetPasswordAsync(ResetPasswordRequestDto dto, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(dto.Email) || string.IsNullOrWhiteSpace(dto.Token))
        {
            throw new ArgumentException("Email and reset token are required.");
        }

        if (string.IsNullOrWhiteSpace(dto.NewPassword) || dto.NewPassword.Length < 6)
        {
            throw new ArgumentException("New password must be at least 6 characters.");
        }

        var normalizedEmail = dto.Email.Trim().ToLowerInvariant();
        var user = await _dbContext.Users.FirstOrDefaultAsync(u => u.Email == normalizedEmail, ct);
        if (user == null ||
            string.IsNullOrWhiteSpace(user.PasswordResetTokenHash) ||
            user.PasswordResetTokenExpiryUtc is null ||
            user.PasswordResetTokenExpiryUtc < DateTime.UtcNow)
        {
            throw new UnauthorizedAccessException("Invalid or expired password reset token.");
        }

        var incomingHash = HashPasswordResetToken(dto.Token.Trim());
        var incomingBytes = Encoding.UTF8.GetBytes(incomingHash);
        var storedBytes = Encoding.UTF8.GetBytes(user.PasswordResetTokenHash);
        if (incomingBytes.Length != storedBytes.Length ||
            !CryptographicOperations.FixedTimeEquals(incomingBytes, storedBytes))
        {
            throw new UnauthorizedAccessException("Invalid or expired password reset token.");
        }

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(dto.NewPassword);
        user.PasswordResetTokenHash = null;
        user.PasswordResetTokenExpiryUtc = null;
        user.RefreshToken = null;
        user.RefreshTokenExpiryUtc = null;
        user.UpdatedAtUtc = DateTime.UtcNow;

        _dbContext.AuditLogs.Add(new AuditLog
        {
            UserId = user.Id,
            Action = "PasswordReset",
            EntityName = "Users",
            EntityId = user.Id.ToString(),
            DetailsJson = "Password reset via one-time token.",
            CreatedAtUtc = DateTime.UtcNow
        });

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Password reset completed for {Email}", user.Email);
    }

    private static string GeneratePasswordResetToken()
    {
        var bytes = new byte[32];
        RandomNumberGenerator.Fill(bytes);
        return Convert.ToBase64String(bytes)
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');
    }

    private static string HashPasswordResetToken(string rawToken)
    {
        var hash = SHA256.HashData(Encoding.UTF8.GetBytes(rawToken));
        return Convert.ToHexString(hash);
    }

    private static UserProfileDto MapToProfileDto(User user) => new(
        Id: user.Id,
        Email: user.Email,
        DisplayName: user.DisplayName,
        Role: user.Role,
        AvailableCredits: user.AvailableCredits,
        CreatedAtUtc: user.CreatedAtUtc
    );
}
