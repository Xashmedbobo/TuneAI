namespace TuneAI.Backend.Services.Interfaces;

public interface IContentModerationService
{
    /// <summary>
    /// Throws <see cref="Exceptions.ContentModerationException"/> when user text violates policy.
    /// Runs before credit deduction so rejected prompts never charge the user.
    /// </summary>
    void EnsureGenerationTextAllowed(string? prompt, string? style, string? targetParts);
}
