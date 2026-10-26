using Microsoft.AspNetCore.Mvc;

namespace TuneAI.Backend.Controllers;

[ApiController]
[Route("api/[controller]")]
public class HealthController : ControllerBase
{
    [HttpGet]
    public IActionResult Get()
    {
        return Ok(new
        {
            service = "TuneAI.Backend",
            status = "Healthy",
            timestampUtc = DateTime.UtcNow,
            version = "1.0.0"
        });
    }
}
