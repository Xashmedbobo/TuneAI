namespace TuneAI.Backend.Exceptions;

public sealed class ContentModerationException : Exception
{
    public string ErrorCode { get; }

    public ContentModerationException(string message, string errorCode = "CONTENT_POLICY")
        : base(message)
    {
        ErrorCode = errorCode;
    }
}
