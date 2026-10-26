using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
public class CarProjectsController : ControllerBase
{
    private readonly TuneAIDbContext _dbContext;
    private readonly ILogger<CarProjectsController> _logger;

    public CarProjectsController(TuneAIDbContext dbContext, ILogger<CarProjectsController> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<CarProjectDto>>> GetProjects([FromQuery] Guid? userId, CancellationToken ct)
    {
        var query = _dbContext.CarProjects.AsNoTracking();

        if (userId.HasValue)
        {
            query = query.Where(p => p.UserId == userId.Value);
        }

        var projects = await query
            .OrderByDescending(p => p.UpdatedAtUtc)
            .Select(p => new CarProjectDto(
                p.Id,
                p.UserId,
                p.Title,
                p.Make,
                p.Model,
                p.Year,
                p.OriginalImageData != null,
                p.OriginalImageContentType,
                p.OriginalImageSizeBytes,
                p.Notes,
                p.CreatedAtUtc,
                p.UpdatedAtUtc
            ))
            .ToListAsync(ct);

        return Ok(projects);
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<CarProjectDto>> GetProjectById(Guid id, CancellationToken ct)
    {
        var project = await _dbContext.CarProjects
            .AsNoTracking()
            .Where(p => p.Id == id)
            .Select(p => new CarProjectDto(
                p.Id,
                p.UserId,
                p.Title,
                p.Make,
                p.Model,
                p.Year,
                p.OriginalImageData != null,
                p.OriginalImageContentType,
                p.OriginalImageSizeBytes,
                p.Notes,
                p.CreatedAtUtc,
                p.UpdatedAtUtc
            ))
            .FirstOrDefaultAsync(ct);

        if (project == null)
        {
            return NotFound(new { message = $"Project with ID '{id}' was not found." });
        }

        return Ok(project);
    }

    [HttpGet("{id:guid}/image")]
    public async Task<IActionResult> GetProjectImage(Guid id, CancellationToken ct)
    {
        var project = await _dbContext.CarProjects
            .AsNoTracking()
            .Where(p => p.Id == id)
            .Select(p => new { p.OriginalImageData, p.OriginalImageContentType })
            .FirstOrDefaultAsync(ct);

        if (project == null || project.OriginalImageData == null)
        {
            return NotFound(new { message = "Image not found for this project." });
        }

        var contentType = string.IsNullOrWhiteSpace(project.OriginalImageContentType)
            ? "image/jpeg"
            : project.OriginalImageContentType;

        return File(project.OriginalImageData, contentType);
    }

    [HttpPost]
    public async Task<ActionResult<CarProjectDto>> CreateProject([FromBody] CreateCarProjectDto dto, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(dto.Title) || string.IsNullOrWhiteSpace(dto.Make) || string.IsNullOrWhiteSpace(dto.Model))
        {
            return BadRequest(new { message = "Title, Make, and Model are required fields." });
        }

        var project = new CarProject
        {
            UserId = dto.UserId,
            Title = dto.Title,
            Make = dto.Make,
            Model = dto.Model,
            Year = dto.Year,
            Notes = dto.Notes,
            CreatedAtUtc = DateTime.UtcNow,
            UpdatedAtUtc = DateTime.UtcNow
        };

        _dbContext.CarProjects.Add(project);
        await _dbContext.SaveChangesAsync(ct);

        var resultDto = new CarProjectDto(
            project.Id,
            project.UserId,
            project.Title,
            project.Make,
            project.Model,
            project.Year,
            false,
            null,
            null,
            project.Notes,
            project.CreatedAtUtc,
            project.UpdatedAtUtc
        );

        return CreatedAtAction(nameof(GetProjectById), new { id = project.Id }, resultDto);
    }

    [HttpPost("{id:guid}/image")]
    [RequestSizeLimit(30 * 1024 * 1024)] // 30 MB maximum vehicle photo limit
    public async Task<IActionResult> UploadProjectImage(Guid id, IFormFile file, CancellationToken ct)
    {
        if (file == null || file.Length == 0)
        {
            return BadRequest(new { message = "A valid image file is required." });
        }

        var project = await _dbContext.CarProjects.FirstOrDefaultAsync(p => p.Id == id, ct);
        if (project == null)
        {
            return NotFound(new { message = $"Project with ID '{id}' was not found." });
        }

        using var memoryStream = new MemoryStream();
        await file.CopyToAsync(memoryStream, ct);
        var bytes = memoryStream.ToArray();

        project.OriginalImageData = bytes;
        project.OriginalImageContentType = file.ContentType;
        project.OriginalImageSizeBytes = file.Length;
        project.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);

        _logger.LogInformation("Saved original vehicle image for Project {ProjectId} ({SizeBytes} bytes) into SQL Server", id, file.Length);

        return Ok(new
        {
            message = "Vehicle image uploaded and stored in database successfully.",
            projectId = id,
            sizeBytes = file.Length,
            contentType = file.ContentType
        });
    }
}
