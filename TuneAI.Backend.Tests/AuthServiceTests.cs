using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class AuthServiceTests
{
    private TuneAIDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    private AuthService CreateAuthService(TuneAIDbContext dbContext)
    {
        var jwtOptions = Options.Create(new JwtOptions
        {
            Secret = "Test_Secret_Key_At_Least_32_Characters_For_Testing_Purposes_2026!",
            Issuer = "TuneAI",
            Audience = "TuneAI-App"
        });

        return new AuthService(dbContext, jwtOptions, NullLogger<AuthService>.Instance);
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
}
