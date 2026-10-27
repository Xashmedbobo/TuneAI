using TuneAI.Backend.DTOs;

namespace TuneAI.Backend.Services.Interfaces;

public interface IProjectService
{
    Task<PagedResultDto<CarProjectDto>> GetUserProjectsAsync(
        Guid userId,
        int pageNumber = 1,
        int pageSize = 20,
        bool includeArchived = false,
        CancellationToken ct = default);

    Task<CarProjectDto> GetProjectByIdAsync(Guid projectId, Guid userId, CancellationToken ct = default);

    Task<CarProjectDto> CreateProjectAsync(Guid userId, CreateCarProjectDto dto, CancellationToken ct = default);

    Task<CarProjectDto> UpdateProjectAsync(Guid projectId, Guid userId, UpdateCarProjectDto dto, CancellationToken ct = default);

    Task<bool> DeleteProjectAsync(Guid projectId, Guid userId, CancellationToken ct = default);

    Task<bool> SaveOriginalImageAsync(Guid projectId, Guid userId, byte[] imageBytes, string contentType, CancellationToken ct = default);

    Task<(byte[]? Bytes, string ContentType)> GetOriginalImageAsync(Guid projectId, Guid userId, CancellationToken ct = default);
}
