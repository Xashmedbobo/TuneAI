using System.Threading.Channels;

namespace TuneAI.Backend.Services.Generation;

public sealed class GenerationJobQueue : IGenerationJobQueue
{
    private readonly Channel<Guid> _channel = Channel.CreateUnbounded<Guid>(
        new UnboundedChannelOptions
        {
            SingleReader = true,
            SingleWriter = false
        });

    public ValueTask EnqueueAsync(Guid generationRequestId, CancellationToken cancellationToken = default)
        => _channel.Writer.WriteAsync(generationRequestId, cancellationToken);

    public IAsyncEnumerable<Guid> ReadAllAsync(CancellationToken cancellationToken)
        => _channel.Reader.ReadAllAsync(cancellationToken);
}
