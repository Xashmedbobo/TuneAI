using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using TuneAI.Backend.DTOs;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Controllers;

[Authorize]
[ApiController]
[Route("api/[controller]")]
public class CreditsController : ControllerBase
{
    private readonly ICreditService _creditService;

    public CreditsController(ICreditService creditService)
    {
        _creditService = creditService;
    }

    [HttpGet("balance")]
    public async Task<ActionResult<CreditBalanceDto>> GetBalance(CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var balance = await _creditService.GetBalanceAsync(userId, ct);
            return Ok(balance);
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpGet("transactions")]
    public async Task<ActionResult<PagedResultDto<CreditTransactionDto>>> GetTransactions(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        var userId = GetCurrentUserId();
        var result = await _creditService.GetTransactionHistoryAsync(userId, page, pageSize, ct);
        return Ok(result);
    }

    [AllowAnonymous]
    [HttpGet("packages")]
    public ActionResult<IEnumerable<CreditPackageDto>> GetPackages()
    {
        return Ok(_creditService.GetAvailablePackages());
    }

    [HttpPost("purchase")]
    [EnableRateLimiting("auth")]
    public async Task<ActionResult<PurchaseResultDto>> PurchaseCredits(
        [FromBody] PurchaseCreditsRequestDto dto,
        CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        try
        {
            var result = await _creditService.ProcessPurchaseAsync(userId, dto, ct);
            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            // Simulated / unverified purchase rejected in production.
            return StatusCode(StatusCodes.Status403Forbidden, new { message = ex.Message });
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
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
