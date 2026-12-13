using System.Security.Claims;
using Microsoft.EntityFrameworkCore;
using TuneAI.Backend.Data;

namespace TuneAI.Backend.Middleware;

/// <summary>
/// Rejects authenticated requests whose user is deactivated (JWT may still be unexpired).
/// </summary>
public sealed class ActiveUserMiddleware
{
    private readonly RequestDelegate _next;

    public ActiveUserMiddleware(RequestDelegate next)
    {
        _next = next;
    }

    public async Task InvokeAsync(HttpContext context, TuneAIDbContext db)
    {
        if (context.User?.Identity?.IsAuthenticated == true)
        {
            var claim = context.User.FindFirstValue(ClaimTypes.NameIdentifier);
            if (Guid.TryParse(claim, out var userId))
            {
                var isActive = await db.Users.AsNoTracking()
                    .Where(u => u.Id == userId)
                    .Select(u => (bool?)u.IsActive)
                    .FirstOrDefaultAsync(context.RequestAborted);

                if (isActive != true)
                {
                    context.Response.StatusCode = StatusCodes.Status401Unauthorized;
                    context.Response.ContentType = "application/json";
                    await context.Response.WriteAsync(
                        """{"message":"Account is inactive or no longer available."}""",
                        context.RequestAborted);
                    return;
                }
            }
        }

        await _next(context);
    }
}
