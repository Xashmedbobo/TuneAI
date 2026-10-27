using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class ProjectService : IProjectService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly ILogger<ProjectService> _logger;

    public ProjectService(TuneAIDbContext dbContext, ILogger<ProjectService> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    public async Task<PagedResultDto<CarProjectDto>> GetUserProjectsAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        bool includeArchived = false,
        CancellationToken ct = default)
    {
        if (pageNumber < 1) pageNumber = 1;
        if (pageSize < 1 || pageSize > 100) pageSize = 20;

        var query = _dbContext.CarProjects
            .AsNoTracking()
            .Where(p => p.UserId == userId);

        if (!includeArchived)
        {
            query = query.Where(p => !p.IsArchived);
        }

        var totalCount = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(p => p.UpdatedAtUtc)
            .Skip((pageNumber - 1) * pageSize)
            .Take(pageSize)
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
                p.IsArchived,
                p.CreatedAtUtc,
                p.UpdatedAtUtc
            ))
            .ToListAsync(ct);

        var totalPages = (int)Math.Ceiling(totalCount / (double)pageSize);

        return new PagedResultDto<CarProjectDto>(
            Items: items,
            TotalCount: totalCount,
            PageNumber: pageNumber,
            PageSize: pageSize,
            TotalPages: totalPages
        );
    }

    public async Task<CarProjectDto> GetProjectByIdAsync(Guid projectId, Guid userId, CancellationToken ct = default)
    {
        var project = await _dbContext.CarProjects
            .AsNoTracking()
            .Where(p => p.Id == projectId && p.UserId == userId)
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
                p.IsArchived,
                p.CreatedAtUtc,
                p.UpdatedAtUtc
            ))
            .FirstOrDefaultAsync(ct);

        if (project == null)
        {
            throw new KeyNotFoundException($"Project '{projectId}' was not found or access is denied.");
        }

        return project;
    }

    public async Task<CarProjectDto> CreateProjectAsync(Guid userId, CreateCarProjectDto dto, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(dto.Title) || string.IsNullOrWhiteSpace(dto.Make) || string.IsNullOrWhiteSpace(dto.Model))
        {
            throw new ArgumentException("Title, Make, and Model are required.");
        }

        var project = new CarProject
        {
            UserId = userId,
            Title = dto.Title.Trim(),
            Make = dto.Make.Trim(),
            Model = dto.Model.Trim(),
            Year = dto.Year,
            Notes = dto.Notes?.Trim(),
            IsArchived = false,
            CreatedAtUtc = DateTime.UtcNow,
            UpdatedAtUtc = DateTime.UtcNow
        };

        _dbContext.CarProjects.Add(project);
        await _dbContext.SaveChangesAsync(ct);

        _logger.LogInformation("Created new car project {ProjectId} for user {UserId}", project.Id, userId);

        return new CarProjectDto(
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
            project.IsArchived,
            project.CreatedAtUtc,
            project.UpdatedAtUtc
        );
    }

    public async Task<CarProjectDto> UpdateProjectAsync(Guid projectId, Guid userId, UpdateCarProjectDto dto, CancellationToken ct = default)
    {
        var project = await _dbContext.CarProjects
            .FirstOrDefaultAsync(p => p.Id == projectId && p.UserId == userId, ct);

        if (project == null)
        {
            throw new KeyNotFoundException($"Project '{projectId}' was not found or access is denied.");
        }

        if (!string.IsNullOrWhiteSpace(dto.Title)) project.Title = dto.Title.Trim();
        if (!string.IsNullOrWhiteSpace(dto.Make)) project.Make = dto.Make.Trim();
        if (!string.IsNullOrWhiteSpace(dto.Model)) project.Model = dto.Model.Trim();
        if (dto.Year.HasValue) project.Year = dto.Year.Value;
        if (dto.Notes != null) project.Notes = dto.Notes.Trim();
        if (dto.IsArchived.HasValue) project.IsArchived = dto.IsArchived.Value;

        project.UpdatedAtUtc = DateTime.UtcNow;
        await _dbContext.SaveChangesAsync(ct);

        _logger.LogInformation("Updated car project {ProjectId} for user {UserId}", projectId, userId);

        return new CarProjectDto(
            project.Id,
            project.UserId,
            project.Title,
            project.Make,
            project.Model,
            project.Year,
            project.OriginalImageData != null,
            project.OriginalImageContentType,
            project.OriginalImageSizeBytes,
            project.Notes,
            project.IsArchived,
            project.CreatedAtUtc,
            project.UpdatedAtUtc
        );
    }

    public async Task<bool> DeleteProjectAsync(Guid projectId, Guid userId, CancellationToken ct = default)
    {
        var project = await _dbContext.CarProjects
            .FirstOrDefaultAsync(p => p.Id == projectId && p.UserId == userId, ct);

        if (project == null)
        {
            return false;
        }

        _dbContext.CarProjects.Remove(project);
        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Deleted car project {ProjectId} by user {UserId}", projectId, userId);
        return true;
    }

    public async Task<bool> SaveOriginalImageAsync(
        Guid projectId,
        Guid userId,
        byte[] imageBytes,
        string contentType,
        CancellationToken ct = default)
    {
        var project = await _dbContext.CarProjects
            .FirstOrDefaultAsync(p => p.Id == projectId && p.UserId == userId, ct);

        if (project == null)
        {
            throw new KeyNotFoundException($"Project '{projectId}' was not found or access is denied.");
        }

        // Validate image constraints (max 30MB, valid mime)
        if (imageBytes.Length > 30 * 1024 * 1024)
        {
            throw new ArgumentException("Image size exceeds the maximum limit of 30 MB.");
        }

        var validContentTypes = new[] { "image/jpeg", "image/png", "image/webp", "image/jpg" };
        if (!validContentTypes.Contains(contentType.ToLowerInvariant()))
        {
            throw new ArgumentException("Unsupported image format. Allowed formats: PNG, JPEG, WebP.");
        }

        project.OriginalImageData = imageBytes;
        project.OriginalImageContentType = contentType;
        project.OriginalImageSizeBytes = imageBytes.Length;
        project.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation("Saved vehicle original image for Project {ProjectId} ({SizeBytes} bytes) into SQL Server", projectId, imageBytes.Length);

        return true;
    }

    public async Task<(byte[]? Bytes, string ContentType)> GetOriginalImageAsync(
        Guid projectId,
        Guid userId,
        CancellationToken ct = default)
    {
        var project = await _dbContext.CarProjects
            .AsNoTracking()
            .Where(p => p.Id == projectId && p.UserId == userId)
            .Select(p => new { p.OriginalImageData, p.OriginalImageContentType })
            .FirstOrDefaultAsync(ct);

        if (project == null || project.OriginalImageData == null)
        {
            throw new KeyNotFoundException("Image not found for this project.");
        }

        var contentType = string.IsNullOrWhiteSpace(project.OriginalImageContentType)
            ? "image/png"
            : project.OriginalImageContentType;

        return (project.OriginalImageData, contentType);
    }
}
