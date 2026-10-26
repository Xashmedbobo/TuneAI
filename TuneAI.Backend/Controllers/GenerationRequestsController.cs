using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
public class GenerationRequestsController : ControllerBase
{
    private readonly TuneAIDbContext _dbContext;
    private readonly IOpenAIService _openAIService;
    private readonly ILogger<GenerationRequestsController> _logger;

    public GenerationRequestsController(
        TuneAIDbContext dbContext,
        IOpenAIService openAIService,
        ILogger<GenerationRequestsController> logger)
    {
        _dbContext = dbContext;
        _openAIService = openAIService;
        _logger = logger;
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<GenerationRequestDto>> GetRequestById(Guid id, CancellationToken ct)
    {
        var request = await _dbContext.GenerationRequests
            .AsNoTracking()
            .Where(r => r.Id == id)
            .Include(r => r.GeneratedImages)
            .FirstOrDefaultAsync(ct);

        if (request == null)
        {
            return NotFound(new { message = $"Generation request '{id}' was not found." });
        }

        var dto = new GenerationRequestDto(
            request.Id,
            request.CarProjectId,
            request.UserId,
            request.Prompt,
            request.Style,
            request.TargetParts,
            request.Resolution,
            request.Status,
            request.OpenAiModel,
            request.ErrorCode,
            request.ErrorMessage,
            request.CreditsCost,
            request.CreatedAtUtc,
            request.CompletedAtUtc,
            request.GeneratedImages.Select(img => img.Id).ToList()
        );

        return Ok(dto);
    }

    [HttpGet("images/{imageId:guid}")]
    public async Task<IActionResult> GetGeneratedImage(Guid imageId, CancellationToken ct)
    {
        var image = await _dbContext.GeneratedImages
            .AsNoTracking()
            .Where(img => img.Id == imageId)
            .Select(img => new { img.ImageData, img.ContentType })
            .FirstOrDefaultAsync(ct);

        if (image == null || image.ImageData == null)
        {
            return NotFound(new { message = $"Generated image '{imageId}' was not found." });
        }

        var contentType = string.IsNullOrWhiteSpace(image.ContentType) ? "image/png" : image.ContentType;
        return File(image.ImageData, contentType);
    }

    [HttpPost]
    public async Task<ActionResult<GenerationRequestDto>> CreateGeneration(
        [FromBody] CreateGenerationRequestDto dto,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(dto.Prompt))
        {
            return BadRequest(new { message = "Prompt cannot be empty." });
        }

        var project = await _dbContext.CarProjects.FirstOrDefaultAsync(p => p.Id == dto.CarProjectId, ct);
        if (project == null)
        {
            return NotFound(new { message = $"Project '{dto.CarProjectId}' was not found." });
        }

        // Initialize request record with 'Pending' status
        var genRequest = new GenerationRequest
        {
            CarProjectId = dto.CarProjectId,
            UserId = dto.UserId,
            Prompt = dto.Prompt,
            Style = dto.Style,
            TargetParts = dto.TargetParts,
            Resolution = dto.Resolution ?? "1024x1024",
            Status = "Processing",
            OpenAiModel = "dall-e-3",
            CreditsCost = 1,
            CreatedAtUtc = DateTime.UtcNow
        };

        _dbContext.GenerationRequests.Add(genRequest);
        await _dbContext.SaveChangesAsync(ct);

        // Construct enriched prompt incorporating car context
        var carContext = $"{project.Year} {project.Make} {project.Model}".Trim();
        var fullPrompt = $"A high-detail realistic modified tuning concept of a {carContext}. Style: {dto.Style}. Modifications: {dto.TargetParts ?? "custom aerodynamic kit and wheels"}. Details: {dto.Prompt}";

        // Call OpenAI Images API
        var aiResult = await _openAIService.GenerateImageAsync(new OpenAIGenerationRequest(
            Prompt: fullPrompt,
            Model: genRequest.OpenAiModel,
            Size: genRequest.Resolution
        ), ct);

        if (!aiResult.IsSuccess || aiResult.ImageBytes == null)
        {
            genRequest.Status = "Failed";
            genRequest.ErrorCode = aiResult.ErrorCode ?? "GENERATION_FAILED";
            genRequest.ErrorMessage = aiResult.ErrorMessage ?? "Unknown OpenAI generation error.";
            genRequest.CompletedAtUtc = DateTime.UtcNow;

            await _dbContext.SaveChangesAsync(ct);

            _logger.LogWarning("Generation request {RequestId} failed: [{ErrorCode}] {ErrorMessage}",
                genRequest.Id, genRequest.ErrorCode, genRequest.ErrorMessage);

            return StatusCode(StatusCodes.Status502BadGateway, new
            {
                message = "AI image generation failed.",
                requestId = genRequest.Id,
                errorCode = genRequest.ErrorCode,
                errorMessage = genRequest.ErrorMessage
            });
        }

        // Save generated image bytes directly into SQL Server
        var generatedImage = new GeneratedImage
        {
            GenerationRequestId = genRequest.Id,
            CarProjectId = genRequest.CarProjectId,
            ImageData = aiResult.ImageBytes,
            ContentType = "image/png",
            SizeBytes = aiResult.ImageBytes.Length,
            Width = 1024,
            Height = 1024,
            RevisedPrompt = aiResult.RevisedPrompt,
            CreatedAtUtc = DateTime.UtcNow
        };

        _dbContext.GeneratedImages.Add(generatedImage);

        genRequest.Status = "Completed";
        genRequest.CompletedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);

        _logger.LogInformation("Generation request {RequestId} completed successfully. Stored image ({Bytes} bytes) in SQL Server.",
            genRequest.Id, generatedImage.SizeBytes);

        var responseDto = new GenerationRequestDto(
            genRequest.Id,
            genRequest.CarProjectId,
            genRequest.UserId,
            genRequest.Prompt,
            genRequest.Style,
            genRequest.TargetParts,
            genRequest.Resolution,
            genRequest.Status,
            genRequest.OpenAiModel,
            null,
            null,
            genRequest.CreditsCost,
            genRequest.CreatedAtUtc,
            genRequest.CompletedAtUtc,
            new List<Guid> { generatedImage.Id }
        );

        return CreatedAtAction(nameof(GetRequestById), new { id = genRequest.Id }, responseDto);
    }
}
