using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Helpers;
using TuneAI.Backend.Services.Generation;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class TuningService : ITuningService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly IOpenAIService _openAIService;
    private readonly ICreditService _creditService;
    private readonly IGenerationJobQueue _generationJobQueue;
    private readonly IContentModerationService _contentModeration;
    private readonly IPushNotificationService _pushNotificationService;
    private readonly IMediaBlobStore _mediaBlobStore;
    private readonly CreditPricingOptions _pricingOptions;
    private readonly OpenAIOptions _openAIOptions;
    private readonly ILogger<TuningService> _logger;

    private static readonly List<TuningStyleOptionDto> PredefinedStyles = new()
    {
        new TuningStyleOptionDto("sport", "Sport", "Aggressive aerodynamics, lowering springs, performance wheels and dual exhaust", "Performance", "Sport performance package, aerodynamic front bumper, subtle ducktail spoiler, lightweight track alloy wheels"),
        new TuningStyleOptionDto("luxury", "Luxury VIP", "Polished chrome or brushed accents, executive stance, premium tinted glass and deep luster paint", "Executive", "VIP executive luxury styling, ultra-clean polished finishes, high-end forged wheels, deep gloss metallic paint"),
        new TuningStyleOptionDto("black_edition", "Black Edition", "Murdered out all-black styling, smoked lights, satin black body, gloss accents", "Stealth", "Black Edition murdered out package, matte satin black body wrap, gloss black accents, dark smoked headlights and taillights"),
        new TuningStyleOptionDto("racing", "Time-Attack Racing", "Massive carbon fiber GT wing, vented hood, front splitter with canards, racing livery", "Motorsport", "Track-ready GT racing aerodynamics, swan neck rear wing, functional carbon fiber air diffusers, competition livery and slick tires"),
        new TuningStyleOptionDto("jdm", "JDM Midnight", "Classic Japanese tuning aesthetic, wide fenders, bronze forged wheels, titanium exhaust", "Street", "Midnight runner JDM street styling, custom widebody fenders, deep-dish bronze multi-spoke wheels, blue titanium exhaust tips"),
        new TuningStyleOptionDto("stance", "Stance & Camber", "Air ride slammed suspension, custom wheel fitment with aggressive offset and stretched tires", "Show", "Stance show car styling, air suspension slammed to ground, custom multi-piece wheels with flush fitment"),
        new TuningStyleOptionDto("offroad", "Off-Road Overland", "Lift kit, all-terrain beadlock tires, safari roof rack with LED lightbars and bullbar", "Adventure", "Rugged overland off-road package, heavy duty suspension lift, all-terrain tires, safari roof rack, high-output LED light bar"),
        new TuningStyleOptionDto("restomod", "Vintage Restomod", "Classic heritage lines preserved with contemporary carbon parts, LED halo headlights, retro-modern wheels", "Heritage", "Restomod vintage aesthetic, classic bodywork retained, modern LED lighting, brushed metal accents and modern performance stance"),
        new TuningStyleOptionDto("cyberpunk", "Cyberpunk Neon", "Futuristic angular bodykit, illuminated neon accents, holographic decals, neo-Tokyo street lighting", "Futuristic", "Futuristic Cyberpunk street aesthetic, neon underglow, geometric aerodynamic modifications, wet asphalt neon reflections"),
        new TuningStyleOptionDto("custom", "Custom Vision", "Custom prompt driven modifications tailored to your unique tuning specifications", "Custom", "")
    };

    public TuningService(
        TuneAIDbContext dbContext,
        IOpenAIService openAIService,
        ICreditService creditService,
        IGenerationJobQueue generationJobQueue,
        IContentModerationService contentModeration,
        IPushNotificationService pushNotificationService,
        IMediaBlobStore mediaBlobStore,
        IOptions<CreditPricingOptions> pricingOptions,
        IOptions<OpenAIOptions> openAIOptions,
        ILogger<TuningService> logger)
    {
        _dbContext = dbContext;
        _openAIService = openAIService;
        _creditService = creditService;
        _generationJobQueue = generationJobQueue;
        _contentModeration = contentModeration;
        _pushNotificationService = pushNotificationService;
        _mediaBlobStore = mediaBlobStore;
        _pricingOptions = pricingOptions?.Value ?? new CreditPricingOptions();
        _openAIOptions = openAIOptions?.Value ?? new OpenAIOptions();
        _logger = logger;
    }

    public List<TuningStyleOptionDto> GetTuningStyles() => PredefinedStyles;

    public async Task<TuningRequestDto> CreateGenerationRequestAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct = default)
    {
        var prepared = await PrepareGenerationAsync(userId, dto, ct);
        return await RunOpenAiAndFinalizeAsync(
            prepared.Request,
            prepared.Project,
            prepared.HasOriginalImage,
            prepared.OriginalImageBytes,
            prepared.FullTuningPrompt,
            prepared.StyleForNotification,
            throwOnFailure: true,
            ct);
    }

    public async Task<TuningRequestDto> EnqueueGenerationRequestAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct = default)
    {
        var prepared = await PrepareGenerationAsync(userId, dto, ct);
        await _generationJobQueue.EnqueueAsync(prepared.Request.Id, ct);
        _logger.LogInformation("Queued generation request {RequestId} for background processing.", prepared.Request.Id);
        return MapToDto(prepared.Request, Array.Empty<Guid>());
    }

    public async Task ProcessQueuedGenerationAsync(Guid generationRequestId, CancellationToken ct = default)
    {
        GenerationRequest? genRequest = null;
        try
        {
            genRequest = await _dbContext.GenerationRequests
                .FirstOrDefaultAsync(r => r.Id == generationRequestId, ct);

            if (genRequest == null)
            {
                _logger.LogWarning("Queued generation {RequestId} not found — skipping.", generationRequestId);
                return;
            }

            if (genRequest.Status is not ("Pending" or "Processing"))
            {
                _logger.LogInformation(
                    "Queued generation {RequestId} already in status {Status} — skipping.",
                    generationRequestId,
                    genRequest.Status);
                return;
            }

            var project = await _dbContext.CarProjects
                .FirstOrDefaultAsync(p => p.Id == genRequest.CarProjectId, ct);

            if (project == null)
            {
                await FailAndRefundAsync(
                    genRequest,
                    "PROJECT_MISSING",
                    "Car project was deleted before generation finished.",
                    CancellationToken.None);
                return;
            }

            if (genRequest.Status == "Pending")
            {
                genRequest.Status = "Processing";
                await _dbContext.SaveChangesAsync(ct);
            }

            var originalImageBytes = await ResolveOriginalImageBytesAsync(project, ct);
            var hasOriginalImage = originalImageBytes is { Length: > 0 };
            var fullTuningPrompt = BuildTuningPrompt(
                project,
                hasOriginalImage,
                genRequest.Prompt,
                genRequest.Style,
                genRequest.TargetParts);

            await RunOpenAiAndFinalizeAsync(
                genRequest,
                project,
                hasOriginalImage,
                originalImageBytes,
                fullTuningPrompt,
                genRequest.Style,
                throwOnFailure: false,
                ct);
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled error while processing generation {RequestId}.", generationRequestId);
            if (genRequest != null && genRequest.Status is "Pending" or "Processing")
            {
                await FailAndRefundAsync(
                    genRequest,
                    "WORKER_ERROR",
                    "Generation failed due to an unexpected server error.",
                    CancellationToken.None);
            }
        }
    }

    private async Task<(GenerationRequest Request, CarProject Project, bool HasOriginalImage, byte[]? OriginalImageBytes, string FullTuningPrompt, string StyleForNotification)> PrepareGenerationAsync(
        Guid userId,
        CreateTuningRequestDto dto,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(dto.Prompt) && string.IsNullOrWhiteSpace(dto.Style))
        {
            throw new ArgumentException("A prompt or tuning style must be specified.");
        }

        _contentModeration.EnsureGenerationTextAllowed(dto.Prompt, dto.Style, dto.TargetParts);

        var project = await _dbContext.CarProjects
            .FirstOrDefaultAsync(p => p.Id == dto.CarProjectId && p.UserId == userId, ct);

        if (project == null)
        {
            throw new KeyNotFoundException($"Project '{dto.CarProjectId}' was not found or access is denied.");
        }

        await EnsureNoActiveGenerationAsync(userId, ct);

        var openAiModel = !string.IsNullOrWhiteSpace(_openAIOptions.DefaultModel)
            ? _openAIOptions.DefaultModel
            : "gpt-image-2.5-sunburst";

        if (!OpenAIOptions.IsModelSupported(openAiModel))
        {
            throw new InvalidOperationException($"The configured AI model '{openAiModel}' is not supported for image editing. Supported models: {string.Join(", ", OpenAIOptions.DocumentedEditModels)}.");
        }

        var creditsCost = _pricingOptions.GenerationCostCredits > 0 ? _pricingOptions.GenerationCostCredits : 1;
        var originalImageBytes = await ResolveOriginalImageBytesAsync(project, ct);
        bool hasOriginalImage = originalImageBytes is { Length: > 0 };
        var requestMode = hasOriginalImage ? "ImageToImageEdit" : "TextToImagePrompt";

        var promptText = (dto.Prompt ?? string.Empty).Trim();
        var styleText = (dto.Style ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(promptText) && string.IsNullOrWhiteSpace(styleText))
        {
            throw new ArgumentException("A prompt or tuning style must be specified.");
        }

        var resolvedResolution = ResolveOutputResolution(
            hasOriginalImage,
            originalImageBytes,
            openAiModel,
            dto.Resolution);

        var genRequest = new GenerationRequest
        {
            CarProjectId = dto.CarProjectId,
            UserId = userId,
            Prompt = string.IsNullOrWhiteSpace(promptText) ? styleText : promptText,
            Style = string.IsNullOrWhiteSpace(styleText) ? "Custom" : styleText,
            TargetParts = dto.TargetParts?.Trim(),
            Resolution = resolvedResolution,
            RequestMode = requestMode,
            Status = "Pending",
            OpenAiModel = openAiModel,
            CreditsCost = creditsCost,
            CreatedAtUtc = DateTime.UtcNow
        };

        _dbContext.GenerationRequests.Add(genRequest);
        await _dbContext.SaveChangesAsync(ct);

        var deducted = await _creditService.DeductCreditsAtomicAsync(
            userId,
            creditsCost,
            $"AI Tuning generation for {project.Title} ({genRequest.Style})",
            genRequest.Id,
            ct);

        if (!deducted)
        {
            genRequest.Status = "Failed";
            genRequest.ErrorCode = "INSUFFICIENT_CREDITS";
            genRequest.ErrorMessage = "Insufficient credits.";
            genRequest.CompletedAtUtc = DateTime.UtcNow;
            await _dbContext.SaveChangesAsync(ct);
            throw new InsufficientCreditsException("Insufficient credits to perform AI tuning generation. Please purchase additional credits.");
        }

        genRequest.Status = "Processing";
        await _dbContext.SaveChangesAsync(ct);

        var fullTuningPrompt = BuildTuningPrompt(
            project,
            hasOriginalImage,
            promptText,
            styleText,
            dto.TargetParts);

        return (genRequest, project, hasOriginalImage, originalImageBytes, fullTuningPrompt, styleText);
    }

    private async Task<byte[]?> ResolveOriginalImageBytesAsync(CarProject project, CancellationToken ct)
        => await _mediaBlobStore.GetAsync(project.OriginalImageBlobKey, project.OriginalImageData, ct);

    private string BuildTuningPrompt(
        CarProject project,
        bool hasOriginalImage,
        string promptText,
        string styleText,
        string? targetParts)
    {
        var styleEnhancement = PredefinedStyles.FirstOrDefault(s =>
                s.Id.Equals(styleText, StringComparison.OrdinalIgnoreCase) ||
                s.Name.Equals(styleText, StringComparison.OrdinalIgnoreCase))
            ?.PromptEnhancement ?? styleText;
        var carIdentity = $"{project.Year} {project.Make} {project.Model}".Trim();
        var parts = targetParts ?? "aerodynamic body styling and custom wheels";

        if (hasOriginalImage)
        {
            return $"Modify the car in the image: Apply {styleEnhancement}. Selected modifications: {parts}. User details: {promptText}. Crucial instruction: Preserve the car's recognizable body proportions, perspective angle, lighting, and core vehicle silhouette while applying realistic high-end modifications.";
        }

        return $"A high-detail realistic modified tuning concept of a {carIdentity}. Style: {styleEnhancement}. Modifications: {parts}. Details: {promptText}. Photorealistic 8K render, automotive studio lighting.";
    }

    private async Task<TuningRequestDto> RunOpenAiAndFinalizeAsync(
        GenerationRequest genRequest,
        CarProject project,
        bool hasOriginalImage,
        byte[]? originalImageBytes,
        string fullTuningPrompt,
        string styleForNotification,
        bool throwOnFailure,
        CancellationToken ct)
    {
        var userId = genRequest.UserId;

        OpenAIGenerationResult aiResult;
        try
        {
            if (hasOriginalImage && originalImageBytes is { Length: > 0 })
            {
                aiResult = await _openAIService.EditImageAsync(new OpenAIImageEditRequest(
                    ImageBytes: originalImageBytes,
                    ImageContentType: project.OriginalImageContentType ?? "image/png",
                    Prompt: fullTuningPrompt,
                    Model: genRequest.OpenAiModel,
                    Size: genRequest.Resolution
                ), ct);
            }
            else
            {
                aiResult = await _openAIService.GenerateImageAsync(new OpenAIGenerationRequest(
                    Prompt: fullTuningPrompt,
                    Model: genRequest.OpenAiModel,
                    Size: genRequest.Resolution
                ), ct);
            }
        }
        catch (Exception ex) when (ex is TimeoutException || (ex is OperationCanceledException && !ct.IsCancellationRequested))
        {
            // Upstream HTTP timeout occurred (120s limit reached)
            _logger.LogWarning("OpenAI generation timed out for request {RequestId}.", genRequest.Id);
            aiResult = new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "TIMEOUT",
                ErrorMessage: "The image generation request timed out after 120 seconds."
            );
        }
        catch (OperationCanceledException)
        {
            _logger.LogWarning("Client cancelled the request {RequestId}.", genRequest.Id);
            aiResult = new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "CANCELLED",
                ErrorMessage: "The image generation request was cancelled."
            );
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error occurred during AI image generation for request {RequestId}.", genRequest.Id);
            aiResult = new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "UNEXPECTED_ERROR",
                ErrorMessage: OpenAIOptions.SanitizeErrorMessage(ex.Message)
            );
        }

        // 6. Handle Error / Failure state -> REFUND CREDITS ATOMICALLY
        if (!aiResult.IsSuccess || aiResult.ImageBytes == null)
        {
            var sanitizedMsg = OpenAIOptions.SanitizeErrorMessage(aiResult.ErrorMessage ?? "Unknown OpenAI generation error.");
            await FailAndRefundAsync(
                genRequest,
                aiResult.ErrorCode ?? "GENERATION_FAILED",
                sanitizedMsg,
                CancellationToken.None);

            _logger.LogWarning("Generation request {RequestId} failed with code {ErrorCode}. User refunded.",
                genRequest.Id, genRequest.ErrorCode);

            if (throwOnFailure)
            {
                throw new InvalidOperationException($"AI Tuning failed: {sanitizedMsg} (Code: {genRequest.ErrorCode}). Your credit has been refunded.");
            }

            return MapToDto(genRequest, Array.Empty<Guid>());
        }

        try
        {
            if (!ImageDimensionReader.TryGetDimensions(aiResult.ImageBytes, out var outWidth, out var outHeight)
                && !ImageDimensionReader.TryParseSizeToken(genRequest.Resolution, out outWidth, out outHeight))
            {
                outWidth = 1024;
                outHeight = 1024;
            }

            var imageId = Guid.NewGuid();
            var blobKey = await _mediaBlobStore.PutAsync("generated", imageId, aiResult.ImageBytes, CancellationToken.None);
            var storeInline = _mediaBlobStore.PreferInlineDatabaseBytes || string.IsNullOrWhiteSpace(blobKey);

            var generatedImage = new GeneratedImage
            {
                Id = imageId,
                GenerationRequestId = genRequest.Id,
                CarProjectId = project.Id,
                ImageData = storeInline ? aiResult.ImageBytes : Array.Empty<byte>(),
                BlobKey = storeInline ? null : blobKey,
                ContentType = ImageContentTypeDetector.DetectOrPng(aiResult.ImageBytes),
                SizeBytes = aiResult.ImageBytes.Length,
                Width = outWidth,
                Height = outHeight,
                RevisedPrompt = aiResult.RevisedPrompt,
                IsFavorite = false,
                CreatedAtUtc = DateTime.UtcNow
            };

            _dbContext.GeneratedImages.Add(generatedImage);

            genRequest.Status = "Completed";
            genRequest.CompletedAtUtc = DateTime.UtcNow;
            project.UpdatedAtUtc = DateTime.UtcNow;

            var notifTitle = "Tuning Concept Ready!";
            var notifBody = $"Your {styleForNotification} concept for {project.Title} has been successfully rendered.";
            _dbContext.Notifications.Add(new Notification
            {
                UserId = userId,
                Title = notifTitle,
                Message = notifBody,
                Type = "GenerationCompleted"
            });

            await _dbContext.SaveChangesAsync(CancellationToken.None);

            try
            {
                await _pushNotificationService.SendToUserAsync(userId, notifTitle, notifBody, CancellationToken.None);
            }
            catch (Exception pushEx)
            {
                _logger.LogWarning(pushEx, "Push notification failed for user {UserId} after generation {RequestId}", userId, genRequest.Id);
            }

            _logger.LogInformation(
                "Generation request {RequestId} completed successfully. Saved {Bytes} bytes via {Provider}.",
                genRequest.Id,
                generatedImage.SizeBytes,
                storeInline ? "Sql" : "Blob");

            return MapToDto(genRequest, new List<Guid> { generatedImage.Id });
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Failed to persist successful OpenAI result for request {RequestId}.", genRequest.Id);
            // Detach incomplete entities so FailAndRefund can save a clean Failed state.
            foreach (var entry in _dbContext.ChangeTracker.Entries<GeneratedImage>()
                         .Where(e => e.Entity.GenerationRequestId == genRequest.Id)
                         .ToList())
            {
                entry.State = EntityState.Detached;
            }

            foreach (var entry in _dbContext.ChangeTracker.Entries<Notification>()
                         .Where(e => e.Entity.UserId == userId && e.State == EntityState.Added)
                         .ToList())
            {
                entry.State = EntityState.Detached;
            }

            await FailAndRefundAsync(
                genRequest,
                "PERSISTENCE_FAILED",
                "Image was generated but could not be saved. Credits were refunded.",
                CancellationToken.None);

            if (throwOnFailure)
            {
                throw new InvalidOperationException(
                    $"AI Tuning failed: Image was generated but could not be saved (Code: PERSISTENCE_FAILED). Your credit has been refunded.");
            }

            return MapToDto(genRequest, Array.Empty<Guid>());
        }
    }

    private static TuningRequestDto MapToDto(
        GenerationRequest request,
        IReadOnlyList<Guid> imageIds,
        IReadOnlyList<Guid>? favoriteImageIds = null) =>
        new(
            request.Id,
            request.CarProjectId,
            request.UserId,
            request.Prompt,
            request.Style,
            request.TargetParts,
            request.Resolution,
            request.RequestMode,
            request.Status,
            request.OpenAiModel,
            request.ErrorCode,
            request.ErrorMessage,
            request.CreditsCost,
            request.CreatedAtUtc,
            request.CompletedAtUtc,
            imageIds.ToList(),
            favoriteImageIds?.ToList() ?? new List<Guid>());

    public async Task<TuningRequestDto> GetRequestByIdAsync(Guid requestId, Guid userId, CancellationToken ct = default)
    {
        var request = await _dbContext.GenerationRequests
            .AsNoTracking()
            .Where(r => r.Id == requestId && r.UserId == userId)
            .Include(r => r.GeneratedImages)
            .FirstOrDefaultAsync(ct);

        if (request == null)
        {
            throw new KeyNotFoundException($"Generation request '{requestId}' was not found or access is denied.");
        }

        return MapToDto(
            request,
            request.GeneratedImages.Select(img => img.Id).ToList(),
            request.GeneratedImages.Where(img => img.IsFavorite).Select(img => img.Id).ToList());
    }

    public async Task<PagedResultDto<TuningRequestDto>> GetUserHistoryAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        CancellationToken ct = default)
    {
        if (pageNumber < 1) pageNumber = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 20;

        var query = _dbContext.GenerationRequests
            .AsNoTracking()
            .Where(r => r.UserId == userId);

        var totalCount = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(r => r.CreatedAtUtc)
            .Skip((pageNumber - 1) * pageSize)
            .Take(pageSize)
            .Include(r => r.GeneratedImages)
            .Select(r => new TuningRequestDto(
                r.Id,
                r.CarProjectId,
                r.UserId,
                r.Prompt,
                r.Style,
                r.TargetParts,
                r.Resolution,
                r.RequestMode,
                r.Status,
                r.OpenAiModel,
                r.ErrorCode,
                r.ErrorMessage,
                r.CreditsCost,
                r.CreatedAtUtc,
                r.CompletedAtUtc,
                r.GeneratedImages.Select(img => img.Id).ToList(),
                r.GeneratedImages.Where(img => img.IsFavorite).Select(img => img.Id).ToList()
            ))
            .ToListAsync(ct);

        var totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);

        return new PagedResultDto<TuningRequestDto>(
            Items: items,
            TotalCount: totalCount,
            PageNumber: pageNumber,
            PageSize: pageSize,
            TotalPages: totalPages
        );
    }

    public async Task<(byte[]? Bytes, string ContentType)> GetGeneratedImageBinaryAsync(
        Guid imageId,
        Guid userId,
        CancellationToken ct = default)
    {
        // Enforce ownership: user must own the project or request
        var image = await _dbContext.GeneratedImages
            .AsNoTracking()
            .Where(img => img.Id == imageId && (img.CarProject!.UserId == userId || img.GenerationRequest!.UserId == userId))
            .Select(img => new { img.ImageData, img.BlobKey, img.ContentType })
            .FirstOrDefaultAsync(ct);

        if (image == null)
        {
            throw new KeyNotFoundException("Generated image not found or access denied.");
        }

        var bytes = await _mediaBlobStore.GetAsync(image.BlobKey, image.ImageData, ct);
        if (bytes == null || bytes.Length == 0)
        {
            throw new KeyNotFoundException("Generated image not found or access denied.");
        }

        var contentType = string.IsNullOrWhiteSpace(image.ContentType) ? "image/png" : image.ContentType;
        return (bytes, contentType);
    }

    public async Task<bool> ToggleFavoriteAsync(Guid imageId, Guid userId, CancellationToken ct = default)
    {
        var image = await _dbContext.GeneratedImages
            .FirstOrDefaultAsync(img => img.Id == imageId && (img.CarProject!.UserId == userId || img.GenerationRequest!.UserId == userId), ct);

        if (image == null)
        {
            throw new KeyNotFoundException("Generated image not found or access denied.");
        }

        image.IsFavorite = !image.IsFavorite;
        await _dbContext.SaveChangesAsync(ct);
        return image.IsFavorite;
    }

    /// <summary>
    /// Blocks a second generate while one is Pending/Processing.
    /// Stale in-flight rows older than ~2× OpenAI timeout are auto-failed and refunded so users are not stuck.
    /// </summary>
    private async Task EnsureNoActiveGenerationAsync(Guid userId, CancellationToken ct)
    {
        var timeoutSeconds = _openAIOptions.TimeoutSeconds > 0 ? _openAIOptions.TimeoutSeconds : 120;
        var staleBeforeUtc = DateTime.UtcNow.AddSeconds(-Math.Max(timeoutSeconds * 2, 300));

        var inFlight = await _dbContext.GenerationRequests
            .Where(r => r.UserId == userId && (r.Status == "Pending" || r.Status == "Processing"))
            .OrderByDescending(r => r.CreatedAtUtc)
            .ToListAsync(ct);

        var stale = inFlight.Where(r => r.CreatedAtUtc < staleBeforeUtc).ToList();
        if (stale.Count > 0)
        {
            foreach (var request in stale)
            {
                await FailAndRefundAsync(
                    request,
                    "STALE_TIMEOUT",
                    "Previous generation timed out and was cancelled.",
                    ct);
            }

            _logger.LogWarning(
                "Auto-failed {Count} stale in-flight generation(s) for user {UserId}.",
                stale.Count,
                userId);
        }

        var active = inFlight.FirstOrDefault(r => r.Status is "Pending" or "Processing");
        if (active != null)
        {
            throw new ConcurrentGenerationException(
                active.Id,
                "A tuning generation is already in progress. Please wait for it to finish before starting another.");
        }
    }

    /// <summary>
    /// Marks a request Failed and refunds credits only when a GenerationUsage debit exists for it.
    /// </summary>
    private async Task FailAndRefundAsync(
        GenerationRequest request,
        string errorCode,
        string errorMessage,
        CancellationToken ct)
    {
        if (request.Status is "Pending" or "Processing")
        {
            request.Status = "Failed";
            request.ErrorCode = errorCode;
            request.ErrorMessage = errorMessage;
            request.CompletedAtUtc = DateTime.UtcNow;
            await _dbContext.SaveChangesAsync(ct);
        }

        await _creditService.RefundGenerationIfDebitedAsync(
            request.UserId,
            request.CreditsCost,
            request.Id,
            $"Refund for failed generation request {request.Id}: [{errorCode}]",
            ct);
    }

    private string ResolveOutputResolution(
        bool hasOriginalImage,
        byte[]? originalImageBytes,
        string openAiModel,
        string? requestedResolution)
    {
        var fallback = string.IsNullOrWhiteSpace(requestedResolution)
            ? (_openAIOptions.DefaultSize ?? "1024x1024")
            : requestedResolution.Trim();

        if (!hasOriginalImage || originalImageBytes == null || originalImageBytes.Length == 0)
        {
            return fallback;
        }

        if (!ImageDimensionReader.TryGetDimensions(originalImageBytes, out var width, out var height))
        {
            _logger.LogWarning("Could not read original image dimensions; using resolution {Resolution}.", fallback);
            return fallback;
        }

        var resolved = OpenAIImageSizeResolver.ResolveFromSource(width, height, openAiModel, fallback);
        _logger.LogInformation(
            "Resolved generation size {Resolved} from original {Width}x{Height} (model {Model}).",
            resolved, width, height, openAiModel);
        return resolved;
    }
}
