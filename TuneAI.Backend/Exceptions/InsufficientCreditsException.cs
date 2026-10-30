namespace TuneAI.Backend.Exceptions;

/// <summary>
/// Thrown when a user lacks credits for a billable operation (maps to HTTP 402).
/// </summary>
public sealed class InsufficientCreditsException : InvalidOperationException
{
    public InsufficientCreditsException(string message) : base(message)
    {
    }
}
