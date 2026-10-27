using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[Authorize(Roles = "Admin")]
[ApiController]
[Route("api/[controller]")]
public class AdminController : ControllerBase
{
    private readonly IAdminService _adminService;

    public AdminController(IAdminService adminService)
    {
        _adminService = adminService;
    }

    [HttpGet("analytics")]
    public async Task<ActionResult<AdminAnalyticsDto>> GetAnalytics(CancellationToken ct)
    {
        var analytics = await _adminService.GetAnalyticsAsync(ct);
        return Ok(analytics);
    }

    [HttpGet("users")]
    public async Task<ActionResult<PagedResultDto<AdminUserListItemDto>>> GetUsers(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        var users = await _adminService.GetUsersAsync(page, pageSize, ct);
        return Ok(users);
    }

    [HttpPost("users/{id:guid}/credits")]
    public async Task<IActionResult> AdjustCredits(
        Guid id,
        [FromBody] AdminUpdateUserCreditsDto dto,
        CancellationToken ct)
    {
        var adminId = GetCurrentUserId();
        var success = await _adminService.AdjustUserCreditsAsync(id, dto, adminId, ct);
        if (!success)
        {
            return NotFound(new { message = $"User '{id}' was not found." });
        }
        return Ok(new { message = "User credits adjusted successfully." });
    }

    [HttpPost("users/{id:guid}/toggle-status")]
    public async Task<IActionResult> ToggleUserStatus(Guid id, CancellationToken ct)
    {
        var adminId = GetCurrentUserId();
        var newStatus = await _adminService.ToggleUserStatusAsync(id, adminId, ct);
        return Ok(new { userId = id, isActive = newStatus });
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
