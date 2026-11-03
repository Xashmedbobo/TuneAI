using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class NotificationsController : ControllerBase
{
    private readonly INotificationService _notificationService;
    private readonly IPushNotificationService _pushNotificationService;

    public NotificationsController(
        INotificationService notificationService,
        IPushNotificationService pushNotificationService)
    {
        _notificationService = notificationService;
        _pushNotificationService = pushNotificationService;
    }

    [HttpGet]
    public async Task<ActionResult<List<NotificationDto>>> GetNotifications([FromQuery] int limit = 30, CancellationToken ct = default)
    {
        var userId = GetCurrentUserId();
        var list = await _notificationService.GetUserNotificationsAsync(userId, limit, ct);
        return Ok(list);
    }

    [HttpGet("unread-count")]
    public async Task<ActionResult<object>> GetUnreadCount(CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var count = await _notificationService.GetUnreadCountAsync(userId, ct);
        return Ok(new { unreadCount = count });
    }

    [HttpPost("{id:guid}/read")]
    public async Task<IActionResult> MarkAsRead(Guid id, CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        var success = await _notificationService.MarkAsReadAsync(id, userId, ct);
        if (!success)
        {
            return NotFound(new { message = "Notification not found." });
        }
        return Ok(new { message = "Marked as read." });
    }

    [HttpPost("device-token")]
    public async Task<IActionResult> RegisterDeviceToken(
        [FromBody] RegisterPushDeviceDto dto,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            await _pushNotificationService.RegisterDeviceAsync(
                userId,
                dto.DeviceToken,
                dto.Platform ?? "unknown",
                ct);
            return Ok(new { message = "Device token registered." });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpDelete("device-token")]
    public async Task<IActionResult> UnregisterDeviceToken(
        [FromQuery] string deviceToken,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        await _pushNotificationService.UnregisterDeviceAsync(userId, deviceToken ?? string.Empty, ct);
        return Ok(new { message = "Device token removed." });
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
