using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class AuthServiceTests
{
    private sealed class TestHostEnvironment : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = Environments.Development;
        public string ApplicationName { get; set; } = "TuneAI.Backend.Tests";
        public string ContentRootPath { get; set; } = AppContext.BaseDirectory;
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    private AuthService CreateAuthService(
        TuneAIDbContext dbContext,
        string? setupSecret = null,
        string? environmentName = null)
    {
        var jwtOptions = Options.Create(new JwtOptions
        {
            Secret = "Test_Secret_Key_At_Least_32_Characters_For_Testing_Purposes_2026!",
            Issuer = "TuneAI",
            Audience = "TuneAI-App"
        });
        var adminSetup = Options.Create(new AdminSetupOptions
        {
            SetupSecret = setupSecret ?? string.Empty
        });
        var env = new TestHostEnvironment
        {
            EnvironmentName = environmentName ?? Environments.Development
        };

        return new AuthService(dbContext, jwtOptions, adminSetup, env, NullLogger<AuthService>.Instance);
    }

    [Fact]
    public async Task Register_CreatesUserWithHashedPassword_AndInitialCredits()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        var request = new RegisterRequestDto("test@tuneai.app", "SecretPassword123!", "SpeedRacer");

        // Act
        var response = await service.RegisterAsync(request);

        // Assert
        Assert.NotNull(response);
        Assert.NotNull(response.AccessToken);
        Assert.NotNull(response.RefreshToken);
        Assert.Equal("test@tuneai.app", response.User.Email);
        Assert.Equal("SpeedRacer", response.User.DisplayName);
        Assert.Equal(10, response.User.AvailableCredits);

        var savedUser = await db.Users.FirstOrDefaultAsync(u => u.Email == "test@tuneai.app");
        Assert.NotNull(savedUser);
        Assert.NotEqual("SecretPassword123!", savedUser.PasswordHash);
        Assert.True(BCrypt.Net.BCrypt.Verify("SecretPassword123!", savedUser.PasswordHash));
    }

    [Fact]
    public async Task Register_DuplicateEmail_ThrowsInvalidOperationException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        await service.RegisterAsync(new RegisterRequestDto("dup@tuneai.app", "Pass123!", "User1"));

        // Act & Assert
        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.RegisterAsync(new RegisterRequestDto("dup@tuneai.app", "Pass456!", "User2")));
    }

    [Fact]
    public async Task Login_WithValidCredentials_ReturnsTokens()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        await service.RegisterAsync(new RegisterRequestDto("login@tuneai.app", "ValidPassword!", "LoginUser"));

        // Act
        var loginResponse = await service.LoginAsync(new LoginRequestDto("login@tuneai.app", "ValidPassword!"));

        // Assert
        Assert.NotNull(loginResponse);
        Assert.NotEmpty(loginResponse.AccessToken);
        Assert.Equal("login@tuneai.app", loginResponse.User.Email);
    }

    [Fact]
    public async Task Login_WithInvalidPassword_ThrowsUnauthorizedAccessException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        await service.RegisterAsync(new RegisterRequestDto("user@tuneai.app", "CorrectPassword!", "User"));

        // Act & Assert
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() =>
            service.LoginAsync(new LoginRequestDto("user@tuneai.app", "WrongPassword!")));
    }

    [Fact]
    public async Task SetupInitialAdmin_WhenNoAdminExists_CreatesAdmin_AndLocksSubsequentSetup()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        var request = new AdminSetupRequestDto("superadmin@tuneai.app", "SuperSecurePassword2026!", "Head Administrator");

        // Act 1: Initial admin setup succeeds
        var response = await service.SetupInitialAdminAsync(request);

        // Assert 1
        Assert.NotNull(response);
        Assert.Equal("superadmin@tuneai.app", response.User.Email);
        Assert.Equal("Admin", response.User.Role);
        Assert.NotEmpty(response.AccessToken);

        var adminUser = await db.Users.FirstOrDefaultAsync(u => u.Email == "superadmin@tuneai.app");
        Assert.NotNull(adminUser);
        Assert.Equal("Admin", adminUser.Role);
        Assert.True(BCrypt.Net.BCrypt.Verify("SuperSecurePassword2026!", adminUser.PasswordHash));

        // Act 2 & Assert 2: Second attempt must fail with InvalidOperationException
        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.SetupInitialAdminAsync(new AdminSetupRequestDto("intruder@tuneai.app", "IntruderPassword123!", "Intruder")));
        Assert.Contains("administrator account already exists", ex.Message);
    }

    [Fact]
    public async Task SetupInitialAdmin_WithWeakPassword_ThrowsArgumentException()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        var request = new AdminSetupRequestDto("admin@tuneai.app", "short", "Admin");

        // Act & Assert
        var ex = await Assert.ThrowsAsync<ArgumentException>(() =>
            service.SetupInitialAdminAsync(request));
        Assert.Contains("at least 10 characters", ex.Message);
    }

    [Fact]
    public async Task SetupInitialAdmin_WithWrongSetupSecret_ThrowsUnauthorizedAccessException()
    {
        using var db = CreateDbContext();
        var service = CreateAuthService(db, setupSecret: "expected-secret");
        var request = new AdminSetupRequestDto("admin@tuneai.app", "SuperSecurePassword2026!", "Admin", "wrong-secret");

        await Assert.ThrowsAsync<UnauthorizedAccessException>(() =>
            service.SetupInitialAdminAsync(request));
    }

    [Fact]
    public async Task SetupInitialAdmin_InNonDevelopmentWithoutConfiguredSecret_IsDisabled()
    {
        using var db = CreateDbContext();
        var service = CreateAuthService(db, setupSecret: "", environmentName: Environments.Production);
        var request = new AdminSetupRequestDto("admin@tuneai.app", "SuperSecurePassword2026!", "Admin");

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() =>
            service.SetupInitialAdminAsync(request));
        Assert.Contains("SetupSecret is not configured", ex.Message);
    }

    [Fact]
    public async Task RefreshToken_WithValidToken_RotatesRefreshToken_AndIssuesNewAccessToken()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        var reg = await service.RegisterAsync(new RegisterRequestDto("rot@tuneai.app", "Password123!", "Rotator"));
        var initialRefreshToken = reg.RefreshToken;

        // Act
        var refreshResult = await service.RefreshTokenAsync(initialRefreshToken);

        // Assert
        Assert.NotNull(refreshResult);
        Assert.NotEmpty(refreshResult.AccessToken);
        Assert.NotEqual(initialRefreshToken, refreshResult.RefreshToken);

        // Prior refresh token must be invalidated
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() =>
            service.RefreshTokenAsync(initialRefreshToken));
    }

    [Fact]
    public async Task RevokeRefreshToken_InvalidatesToken_SoRefreshFails()
    {
        // Arrange
        using var db = CreateDbContext();
        var service = CreateAuthService(db);
        var reg = await service.RegisterAsync(new RegisterRequestDto("logout@tuneai.app", "Password123!", "LogoutUser"));

        // Act: Logout / Revoke
        var user = await db.Users.FirstAsync(u => u.Email == "logout@tuneai.app");
        var revoked = await service.RevokeRefreshTokenAsync(user.Id);
        Assert.True(revoked);

        // Assert: Subsequent refresh fails
        await Assert.ThrowsAsync<UnauthorizedAccessException>(() =>
            service.RefreshTokenAsync(reg.RefreshToken));
    }
}
