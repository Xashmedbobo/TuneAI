using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class EmailSenderTests
{
    [Fact]
    public async Task SendAsync_WhenDisabled_DoesNotThrow()
    {
        var sender = new EmailSender(
            Options.Create(new EmailOptions { Enabled = false }),
            NullLogger<EmailSender>.Instance);

        await sender.SendAsync("user@tuneai.app", "Subject", "Body");
    }

    [Fact]
    public async Task SendAsync_EmptyRecipient_Throws()
    {
        var sender = new EmailSender(
            Options.Create(new EmailOptions { Enabled = false }),
            NullLogger<EmailSender>.Instance);

        await Assert.ThrowsAsync<ArgumentException>(() =>
            sender.SendAsync("  ", "Subject", "Body"));
    }
}
