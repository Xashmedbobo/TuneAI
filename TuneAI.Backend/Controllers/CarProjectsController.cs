using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class CarProjectsController : ControllerBase
{
    private readonly IProjectService _projectService;
    private readonly ILogger<CarProjectsController> _logger;

    public CarProjectsController(IProjectService projectService, ILogger<CarProjectsController> logger)
    {
        _projectService = projectService;
        _logger = logger;
    }

    [HttpGet]
    public async Task<ActionResult<PagedResultDto<CarProjectDto>>> GetProjects(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] bool includeArchived = false,
        CancellationToken ct = default)
    {
        var userId = GetCurrentUserId();
        var result = await _projectService.GetUserProjectsAsync(userId, page, pageSize, includeArchived, ct);
        return Ok(result);
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<CarProjectDto>> GetProjectById(Guid id, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var project = await _projectService.GetProjectByIdAsync(id, userId, ct);
            return Ok(project);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpGet("{id:guid}/image")]
    [Authorize]
    public async Task<IActionResult> GetProjectImage(Guid id, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var (bytes, contentType) = await _projectService.GetOriginalImageAsync(id, userId, ct);
            if (bytes == null) return NotFound(new { message = "Image not found." });

            Response.Headers.Append("Cache-Control", "private, max-age=86400"); // Cache image 24 hours
            return File(bytes, contentType);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    /// <summary>List/grid thumbnail (max edge clamped 64–512, default 256).</summary>
    [HttpGet("{id:guid}/image/thumb")]
    [Authorize]
    public async Task<IActionResult> GetProjectImageThumb(
        Guid id,
        [FromQuery] int? size,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var (bytes, contentType) = await _projectService.GetOriginalImageAsync(id, userId, ct);
            if (bytes == null) return NotFound(new { message = "Image not found." });

            var maxEdge = ImageThumbnailer.ClampMaxEdge(size);
            var thumb = ImageThumbnailer.TryCreate(bytes, maxEdge);
            Response.Headers.Append("Cache-Control", "private, max-age=86400");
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

    [HttpPost]
    public async Task<ActionResult<CarProjectDto>> CreateProject([FromBody] CreateCarProjectDto dto, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var created = await _projectService.CreateProjectAsync(userId, dto, ct);
            return CreatedAtAction(nameof(GetProjectById), new { id = created.Id }, created);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpPut("{id:guid}")]
    public async Task<ActionResult<CarProjectDto>> UpdateProject(Guid id, [FromBody] UpdateCarProjectDto dto, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var updated = await _projectService.UpdateProjectAsync(id, userId, dto, ct);
            return Ok(updated);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteProject(Guid id, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var deleted = await _projectService.DeleteProjectAsync(id, userId, ct);
        if (!deleted)
        {
            return NotFound(new { message = $"Project '{id}' not found or access denied." });
        }
        return NoContent();
    }

    [HttpPost("{id:guid}/image")]
    [RequestSizeLimit(30 * 1024 * 1024)] // 30 MB maximum vehicle photo limit
    public async Task<IActionResult> UploadProjectImage(Guid id, IFormFile file, CancellationToken ct)
    {
        if (file == null || file.Length == 0)
        {
            return BadRequest(new { message = "A valid image file is required." });
        }

        var userId = GetCurrentUserId();

        using var memoryStream = new MemoryStream();
        await file.CopyToAsync(memoryStream, ct);
        var bytes = memoryStream.ToArray();

        try
        {
            await _projectService.SaveOriginalImageAsync(id, userId, bytes, file.ContentType, ct);
            return Ok(new
            {
                message = "Vehicle photo uploaded and saved into SQL Server successfully.",
                projectId = id,
                sizeBytes = file.Length,
                contentType = file.ContentType
            });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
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
