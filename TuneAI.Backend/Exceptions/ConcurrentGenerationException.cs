namespace TuneAI.Backend.Exceptions;

/// <summary>
/// Thrown when the user already has an in-flight generation (maps to HTTP 409).
/// </summary>
public sealed class ConcurrentGenerationException : InvalidOperationException
{
    public Guid ActiveRequestId { get; }

    public ConcurrentGenerationException(Guid activeRequestId, string message) : base(message)
    {
        ActiveRequestId = activeRequestId;
    }
}
