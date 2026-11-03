using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class PushNotificationServiceTests
{
    private static TuneAIDbContext CreateDb()
    {
        var options = new DbContextOptionsBuilder<TuneAIDbContext>()
            .UseInMemoryDatabase(Guid.NewGuid().ToString())
            .Options;
        return new TuneAIDbContext(options);
    }

    [Fact]
    public async Task RegisterDevice_UpsertsByToken()
    {
        using var db = CreateDb();
        var sut = new PushNotificationService(
            db,
            Options.Create(new PushOptions { Enabled = false }),
            NullLogger<PushNotificationService>.Instance);

        var userA = Guid.NewGuid();
        var userB = Guid.NewGuid();
        db.Users.Add(new User { Id = userA, Email = "a@t.app", DisplayName = "A", PasswordHash = "h" });
        db.Users.Add(new User { Id = userB, Email = "b@t.app", DisplayName = "B", PasswordHash = "h" });
        await db.SaveChangesAsync();

        await sut.RegisterDeviceAsync(userA, "token-1", "android");
        await sut.RegisterDeviceAsync(userB, "token-1", "ios");

        var devices = await db.PushDevices.ToListAsync();
        Assert.Single(devices);
        Assert.Equal(userB, devices[0].UserId);
        Assert.Equal("ios", devices[0].Platform);
    }

    [Fact]
    public async Task SendToUser_WithoutEnabled_DoesNotThrow()
    {
        using var db = CreateDb();
        var userId = Guid.NewGuid();
        db.Users.Add(new User { Id = userId, Email = "p@t.app", DisplayName = "P", PasswordHash = "h" });
        db.PushDevices.Add(new PushDevice { UserId = userId, DeviceToken = "t", Platform = "android" });
        await db.SaveChangesAsync();

        var sut = new PushNotificationService(
            db,
            Options.Create(new PushOptions { Enabled = false }),
            NullLogger<PushNotificationService>.Instance);

        await sut.SendToUserAsync(userId, "Ready", "Your tune is done");
    }
}
