using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;
using TuneAI.Backend.Data.Entities;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class ProjectService : IProjectService
{
    private readonly TuneAIDbContext _dbContext;
    private readonly IMediaBlobStore _mediaBlobStore;
    private readonly ILogger<ProjectService> _logger;

    public ProjectService(
        TuneAIDbContext dbContext,
        IMediaBlobStore mediaBlobStore,
        ILogger<ProjectService> logger)
    {
        _dbContext = dbContext;
        _mediaBlobStore = mediaBlobStore;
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
                p.OriginalImageData != null || p.OriginalImageBlobKey != null,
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
                p.OriginalImageData != null || p.OriginalImageBlobKey != null,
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
            project.OriginalImageData != null || !string.IsNullOrWhiteSpace(project.OriginalImageBlobKey),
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
            .Include(p => p.GeneratedImages)
            .FirstOrDefaultAsync(p => p.Id == projectId && p.UserId == userId, ct);

        if (project == null)
        {
            return false;
        }

        if (!string.IsNullOrWhiteSpace(project.OriginalImageBlobKey))
        {
            await _mediaBlobStore.DeleteAsync(project.OriginalImageBlobKey, ct);
        }

        foreach (var key in project.GeneratedImages
                     .Select(img => img.BlobKey)
                     .Where(k => !string.IsNullOrWhiteSpace(k)))
        {
            await _mediaBlobStore.DeleteAsync(key, ct);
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

        // Validate image constraints (max 30MB, magic-byte sniff — do not trust client Content-Type alone)
        if (imageBytes.Length > 30 * 1024 * 1024)
        {
            throw new ArgumentException("Image size exceeds the maximum limit of 30 MB.");
        }

        var detectedContentType = DetectImageContentType(imageBytes);
        if (detectedContentType == null)
        {
            throw new ArgumentException("Unsupported or invalid image data. Allowed formats: PNG, JPEG, WebP.");
        }

        // Clients (e.g. Flutter http MultipartFile) often send application/octet-stream.
        // Trust magic-byte sniffing; only reject clearly wrong declared MIME types.
        var declared = (contentType ?? string.Empty).Trim().ToLowerInvariant();
        var semicolon = declared.IndexOf(';');
        if (semicolon >= 0)
        {
            declared = declared[..semicolon].Trim();
        }

        if (!string.IsNullOrEmpty(declared) &&
            declared is not ("image/jpeg" or "image/jpg" or "image/png" or "image/webp"
                or "application/octet-stream" or "binary/octet-stream"))
        {
            throw new ArgumentException("Unsupported image format. Allowed formats: PNG, JPEG, WebP.");
        }

        // Prefer sniffed type over client-declared MIME.
        var storedContentType = detectedContentType;

        if (!string.IsNullOrWhiteSpace(project.OriginalImageBlobKey))
        {
            await _mediaBlobStore.DeleteAsync(project.OriginalImageBlobKey, ct);
        }

        var blobKey = await _mediaBlobStore.PutAsync("projects", projectId, imageBytes, ct);
        if (_mediaBlobStore.PreferInlineDatabaseBytes || string.IsNullOrWhiteSpace(blobKey))
        {
            project.OriginalImageData = imageBytes;
            project.OriginalImageBlobKey = null;
        }
        else
        {
            project.OriginalImageData = null;
            project.OriginalImageBlobKey = blobKey;
        }

        project.OriginalImageContentType = storedContentType;
        project.OriginalImageSizeBytes = imageBytes.Length;
        project.UpdatedAtUtc = DateTime.UtcNow;

        await _dbContext.SaveChangesAsync(ct);
        _logger.LogInformation(
            "Saved vehicle original image for Project {ProjectId} ({SizeBytes} bytes) via {Provider}",
            projectId,
            imageBytes.Length,
            _mediaBlobStore.PreferInlineDatabaseBytes ? "Sql" : "Blob");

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
            .Select(p => new { p.OriginalImageData, p.OriginalImageBlobKey, p.OriginalImageContentType })
            .FirstOrDefaultAsync(ct);

        if (project == null)
        {
            throw new KeyNotFoundException("Image not found for this project.");
        }

        var bytes = await _mediaBlobStore.GetAsync(project.OriginalImageBlobKey, project.OriginalImageData, ct);
        if (bytes == null || bytes.Length == 0)
        {
            throw new KeyNotFoundException("Image not found for this project.");
        }

        var contentType = string.IsNullOrWhiteSpace(project.OriginalImageContentType)
            ? "image/png"
            : project.OriginalImageContentType;

        return (bytes, contentType);
    }

    /// <summary>
    /// Sniffs common image magic bytes. Returns null when the payload is not a recognized image.
    /// </summary>
    internal static string? DetectImageContentType(byte[] bytes)
    {
        if (bytes == null || bytes.Length < 3)
        {
            return null;
        }

        // JPEG: FF D8 FF
        if (bytes.Length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF)
        {
            return "image/jpeg";
        }

        // PNG: 89 50 4E 47 0D 0A 1A 0A
        if (bytes.Length >= 8 &&
            bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47 &&
            bytes[4] == 0x0D && bytes[5] == 0x0A && bytes[6] == 0x1A && bytes[7] == 0x0A)
        {
            return "image/png";
        }

        // WebP: RIFF....WEBP
        if (bytes.Length >= 12 &&
            bytes[0] == (byte)'R' && bytes[1] == (byte)'I' && bytes[2] == (byte)'F' && bytes[3] == (byte)'F' &&
            bytes[8] == (byte)'W' && bytes[9] == (byte)'E' && bytes[10] == (byte)'B' && bytes[11] == (byte)'P')
        {
            return "image/webp";
        }

        return null;
    }
}
