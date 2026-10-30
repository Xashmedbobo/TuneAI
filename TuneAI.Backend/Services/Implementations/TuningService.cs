using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class TuningService : ITuningService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly IOpenAIService _openAIService;
    private readonly ICreditService _creditService;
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
        IOptions<CreditPricingOptions> pricingOptions,
        IOptions<OpenAIOptions> openAIOptions,
        ILogger<TuningService> logger)
    {
        _dbContext = dbContext;
        _openAIService = openAIService;
        _creditService = creditService;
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
        if (string.IsNullOrWhiteSpace(dto.Prompt) && string.IsNullOrWhiteSpace(dto.Style))
        {
            throw new ArgumentException("A prompt or tuning style must be specified.");
        }

        // 1. Verify project exists and belongs to the user
        var project = await _dbContext.CarProjects
            .FirstOrDefaultAsync(p => p.Id == dto.CarProjectId && p.UserId == userId, ct);

        if (project == null)
        {
            throw new KeyNotFoundException($"Project '{dto.CarProjectId}' was not found or access is denied.");
        }

        var openAiModel = !string.IsNullOrWhiteSpace(_openAIOptions.DefaultModel)
            ? _openAIOptions.DefaultModel
            : "gpt-image-2.5-sunburst";

        if (!OpenAIOptions.IsModelSupported(openAiModel))
        {
            throw new InvalidOperationException($"The configured AI model '{openAiModel}' is not supported for image editing. Supported models: {string.Join(", ", OpenAIOptions.DocumentedEditModels)}.");
        }

        var creditsCost = _pricingOptions.GenerationCostCredits > 0 ? _pricingOptions.GenerationCostCredits : 1;

        // 2. Determine request mode: Image-to-Image (if source photo exists) or Text-to-Image
        bool hasOriginalImage = project.OriginalImageData != null && project.OriginalImageData.Length > 0;
        var requestMode = hasOriginalImage ? "ImageToImageEdit" : "TextToImagePrompt";

        var promptText = (dto.Prompt ?? string.Empty).Trim();
        var styleText = (dto.Style ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(promptText) && string.IsNullOrWhiteSpace(styleText))
        {
            throw new ArgumentException("A prompt or tuning style must be specified.");
        }

        // Create the request row first so the debit ledger can reference GenerationRequestId.
        var genRequest = new GenerationRequest
        {
            CarProjectId = dto.CarProjectId,
            UserId = userId,
            Prompt = string.IsNullOrWhiteSpace(promptText) ? styleText : promptText,
            Style = string.IsNullOrWhiteSpace(styleText) ? "Custom" : styleText,
            TargetParts = dto.TargetParts?.Trim(),
            Resolution = dto.Resolution ?? "1024x1024",
            RequestMode = requestMode,
            Status = "Pending",
            OpenAiModel = openAiModel,
            CreditsCost = creditsCost,
            CreatedAtUtc = DateTime.UtcNow
        };

        _dbContext.GenerationRequests.Add(genRequest);
        await _dbContext.SaveChangesAsync(ct);

        // 3. Concurrency-safe atomic credit deduction (linked to this request)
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

        // 4. Construct prompt preserving vehicle identity
        var styleEnhancement = PredefinedStyles.FirstOrDefault(s =>
                s.Id.Equals(styleText, StringComparison.OrdinalIgnoreCase) ||
                s.Name.Equals(styleText, StringComparison.OrdinalIgnoreCase))
            ?.PromptEnhancement ?? styleText;
        var carIdentity = $"{project.Year} {project.Make} {project.Model}".Trim();

        string fullTuningPrompt;
        if (hasOriginalImage)
        {
            // Identity-preserving image-to-image edit instruction
            fullTuningPrompt = $"Modify the car in the image: Apply {styleEnhancement}. Selected modifications: {dto.TargetParts ?? "aerodynamic body styling and custom wheels"}. User details: {promptText}. Crucial instruction: Preserve the car's recognizable body proportions, perspective angle, lighting, and core vehicle silhouette while applying realistic high-end modifications.";
        }
        else
        {
            // Concept text-to-image prompt
            fullTuningPrompt = $"A high-detail realistic modified tuning concept of a {carIdentity}. Style: {styleEnhancement}. Modifications: {dto.TargetParts ?? "custom aerodynamic kit and wheels"}. Details: {promptText}. Photorealistic 8K render, automotive studio lighting.";
        }

        // 5. Invoke OpenAI Image API with timeout and resilience protection
        OpenAIGenerationResult aiResult;
        try
        {
            if (hasOriginalImage)
            {
                aiResult = await _openAIService.EditImageAsync(new OpenAIImageEditRequest(
                    ImageBytes: project.OriginalImageData!,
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
            genRequest.Status = "Failed";
            genRequest.ErrorCode = aiResult.ErrorCode ?? "GENERATION_FAILED";
            genRequest.ErrorMessage = sanitizedMsg;
            genRequest.CompletedAtUtc = DateTime.UtcNow;

            // Commit failure state using CancellationToken.None so client disconnection never aborts cleanup
            await _dbContext.SaveChangesAsync(CancellationToken.None);

            // Refund credits exactly once
            await _creditService.RefundCreditsAtomicAsync(
                userId,
                creditsCost,
                $"Refund for failed generation request {genRequest.Id}: [{genRequest.ErrorCode}]",
                genRequest.Id,
                CancellationToken.None);

            _logger.LogWarning("Generation request {RequestId} failed with code {ErrorCode}. User refunded.",
                genRequest.Id, genRequest.ErrorCode);

            throw new InvalidOperationException($"AI Tuning failed: {sanitizedMsg} (Code: {genRequest.ErrorCode}). Your credit has been refunded.");
        }

        // 7. Persist generated image binary into SQL Server VARBINARY(MAX)
        var generatedImage = new GeneratedImage
        {
            GenerationRequestId = genRequest.Id,
            CarProjectId = project.Id,
            ImageData = aiResult.ImageBytes,
            ContentType = "image/png",
            SizeBytes = aiResult.ImageBytes.Length,
            Width = 1024,
            Height = 1024,
            RevisedPrompt = aiResult.RevisedPrompt,
            IsFavorite = false,
            CreatedAtUtc = DateTime.UtcNow
        };

        _dbContext.GeneratedImages.Add(generatedImage);

        genRequest.Status = "Completed";
        genRequest.CompletedAtUtc = DateTime.UtcNow;
        project.UpdatedAtUtc = DateTime.UtcNow;

        // Create success notification
        _dbContext.Notifications.Add(new Notification
        {
            UserId = userId,
            Title = "Tuning Concept Ready!",
            Message = $"Your {dto.Style} concept for {project.Title} has been successfully rendered.",
            Type = "GenerationCompleted"
        });

        await _dbContext.SaveChangesAsync(ct);

        _logger.LogInformation("Generation request {RequestId} completed successfully. Saved {Bytes} bytes image to SQL Server.",
            genRequest.Id, generatedImage.SizeBytes);

        return new TuningRequestDto(
            genRequest.Id,
            genRequest.CarProjectId,
            genRequest.UserId,
            genRequest.Prompt,
            genRequest.Style,
            genRequest.TargetParts,
            genRequest.Resolution,
            genRequest.RequestMode,
            genRequest.Status,
            genRequest.OpenAiModel,
            null,
            null,
            genRequest.CreditsCost,
            genRequest.CreatedAtUtc,
            genRequest.CompletedAtUtc,
            new List<Guid> { generatedImage.Id }
        );
    }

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

        return new TuningRequestDto(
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
            request.GeneratedImages.Select(img => img.Id).ToList()
        );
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
                r.GeneratedImages.Select(img => img.Id).ToList()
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
            .Select(img => new { img.ImageData, img.ContentType })
            .FirstOrDefaultAsync(ct);

        if (image == null || image.ImageData == null)
        {
            throw new KeyNotFoundException("Generated image not found or access denied.");
        }

        var contentType = string.IsNullOrWhiteSpace(image.ContentType) ? "image/png" : image.ContentType;
        return (image.ImageData, contentType);
    }

    public async Task<bool> ToggleFavoriteAsync(Guid imageId, Guid userId, CancellationToken ct = default)
    {
        var image = await _dbContext.GeneratedImages
            .FirstOrDefaultAsync(img => img.Id == imageId && (img.CarProject!.UserId == userId || img.GenerationRequest!.UserId == userId), ct);

        if (image == null) return false;

        image.IsFavorite = !image.IsFavorite;
        await _dbContext.SaveChangesAsync(ct);
        return image.IsFavorite;
    }
}
