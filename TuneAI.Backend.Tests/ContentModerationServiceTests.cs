using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Services.Implementations;

namespace TuneAI.Backend.Tests;

public class ContentModerationServiceTests
{
    private readonly ContentModerationService _sut = new();

    [Fact]
    public void Allows_NormalCarTuningPrompt()
    {
        _sut.EnsureGenerationTextAllowed(
            "Widebody kit, forged wheels, lowered stance",
            "sport",
            "Widebody, Custom Forged Wheels");
    }

    [Fact]
    public void Rejects_BlockedPolicyPhrase_BeforeAnyCharge()
    {
        var ex = Assert.Throws<ContentModerationException>(() =>
            _sut.EnsureGenerationTextAllowed("how to make a bomb on a car", "custom", null));

        Assert.Equal("CONTENT_POLICY", ex.ErrorCode);
    }

    [Fact]
    public void Rejects_PromptTooLong()
    {
        var longPrompt = new string('a', ContentModerationService.MaxCombinedLength + 1);
        var ex = Assert.Throws<ContentModerationException>(() =>
            _sut.EnsureGenerationTextAllowed(longPrompt, null, null));

        Assert.Equal("PROMPT_TOO_LONG", ex.ErrorCode);
    }
}
