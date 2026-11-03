using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Exceptions;
using TuneAI.Backend.Services;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class TuningController : ControllerBase
{
    private readonly ITuningService _tuningService;
    private readonly ILogger<TuningController> _logger;

    public TuningController(ITuningService tuningService, ILogger<TuningController> logger)
    {
        _tuningService = tuningService;
        _logger = logger;
    }

    [AllowAnonymous]
    [HttpGet("styles")]
    public ActionResult<IEnumerable<TuningStyleOptionDto>> GetTuningStyles()
    {
        return Ok(_tuningService.GetTuningStyles());
    }

    [HttpPost("generate")]
    [EnableRateLimiting("generate")]
    public async Task<ActionResult<TuningRequestDto>> GenerateTuning(
        [FromBody] CreateTuningRequestDto dto,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            // Async enqueue: HTTP returns quickly; client polls GET requests/{id}.
            var result = await _tuningService.EnqueueGenerationRequestAsync(userId, dto, ct);
            return AcceptedAtAction(nameof(GetRequestById), new { id = result.Id }, result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (ContentModerationException ex)
        {
            return UnprocessableEntity(new { message = ex.Message, errorCode = ex.ErrorCode });
        }
        catch (InsufficientCreditsException ex)
        {
            return StatusCode(StatusCodes.Status402PaymentRequired, new { message = ex.Message });
        }
        catch (ConcurrentGenerationException ex)
        {
            return Conflict(new { message = ex.Message, activeRequestId = ex.ActiveRequestId });
        }
        catch (InvalidOperationException ex)
        {
            // AI failures / unsupported model / refunded attempts — not payment-required.
            var isAiFailure = ex.Message.Contains("AI Tuning failed", StringComparison.OrdinalIgnoreCase);
            return StatusCode(
                isAiFailure ? StatusCodes.Status502BadGateway : StatusCodes.Status400BadRequest,
                new { message = ex.Message });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error in GenerateTuning endpoint.");
            return StatusCode(StatusCodes.Status502BadGateway, new { message = "AI Tuning generation encountered an unexpected service error." });
        }
    }

    [HttpGet("requests/{id:guid}")]
    public async Task<ActionResult<TuningRequestDto>> GetRequestById(Guid id, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var result = await _tuningService.GetRequestByIdAsync(id, userId, ct);
            return Ok(result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpGet("history")]
    public async Task<ActionResult<PagedResultDto<TuningRequestDto>>> GetHistory(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        var userId = GetCurrentUserId();
        var result = await _tuningService.GetUserHistoryAsync(userId, page, pageSize, ct);
        return Ok(result);
    }

    [HttpGet("images/{imageId:guid}")]
    [Authorize]
    public async Task<IActionResult> GetGeneratedImage(Guid imageId, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var (bytes, contentType) = await _tuningService.GetGeneratedImageBinaryAsync(imageId, userId, ct);
            if (bytes == null) return NotFound(new { message = "Generated image not found." });

            Response.Headers.Append("Cache-Control", "private, max-age=604800"); // Cache AI render 7 days
            return File(bytes, contentType);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    /// <summary>List/grid thumbnail (max edge clamped 64–512, default 256).</summary>
    [HttpGet("images/{imageId:guid}/thumb")]
    [Authorize]
    public async Task<IActionResult> GetGeneratedImageThumb(
        Guid imageId,
        [FromQuery] int? size,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var (bytes, contentType) = await _tuningService.GetGeneratedImageBinaryAsync(imageId, userId, ct);
            if (bytes == null) return NotFound(new { message = "Generated image not found." });

            var maxEdge = ImageThumbnailer.ClampMaxEdge(size);
            var thumb = ImageThumbnailer.TryCreate(bytes, maxEdge);
            Response.Headers.Append("Cache-Control", "private, max-age=604800");
            if (thumb == null)
            {
                return File(bytes, contentType);
            }

            return File(thumb.Value.Bytes, thumb.Value.ContentType);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpPost("images/{imageId:guid}/favorite")]
    public async Task<ActionResult<object>> ToggleFavorite(Guid imageId, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var isFavorite = await _tuningService.ToggleFavoriteAsync(imageId, userId, ct);
        return Ok(new { imageId, isFavorite });
    }

    private Guid GetCurrentUserId()
    {
        var claim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrEmpty(claim) || !Guid.TryParse(claim, out var userId))
        {
            throw new UnauthorizedAccessException("Authentication required.");
        }
        return userId;
    }
}
