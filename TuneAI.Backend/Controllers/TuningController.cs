using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TuneAI.Backend.DTOs;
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
    public async Task<ActionResult<TuningRequestDto>> GenerateTuning(
        [FromBody] CreateTuningRequestDto dto,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var result = await _tuningService.CreateGenerationRequestAsync(userId, dto, ct);
            return CreatedAtAction(nameof(GetRequestById), new { id = result.Id }, result);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return StatusCode(StatusCodes.Status402PaymentRequired, new { message = ex.Message });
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
    [AllowAnonymous] // Allows image viewing via direct URI or auth token query
    public async Task<IActionResult> GetGeneratedImage(Guid imageId, [FromQuery] Guid? userId, CancellationToken ct)
    {
        Guid targetUserId;
        var claim = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!string.IsNullOrEmpty(claim) && Guid.TryParse(claim, out var cid))
        {
            targetUserId = cid;
        }
        else if (userId.HasValue)
        {
            targetUserId = userId.Value;
        }
        else
        {
            return Unauthorized(new { message = "Authentication or userId query parameter is required to access generated image." });
        }

        try
        {
            var (bytes, contentType) = await _tuningService.GetGeneratedImageBinaryAsync(imageId, targetUserId, ct);
            if (bytes == null) return NotFound(new { message = "Generated image not found." });

            Response.Headers.Append("Cache-Control", "public, max-age=604800"); // Cache AI render 7 days
            return File(bytes, contentType);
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
