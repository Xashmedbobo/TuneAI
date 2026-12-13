using System.Text;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Data;
using TuneAI.Backend.Middleware;
using TuneAI.Backend.Services.Generation;
using TuneAI.Backend.Services.Implementations;
using TuneAI.Backend.Services.Interfaces;
using CorsOptions = TuneAI.Backend.Configuration.CorsOptions;

var builder = WebApplication.CreateBuilder(args);

// 1. Database Configuration (SQL Server)
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? "Server=(localdb)\\mssqllocaldb;Database=TuneAIDb;Trusted_Connection=True;TrustServerCertificate=True";

builder.Services.AddDbContext<TuneAIDbContext>(options =>
{
    options.UseSqlServer(connectionString, sqlOptions =>
    {
        sqlOptions.EnableRetryOnFailure(
            maxRetryCount: 3,
            maxRetryDelay: TimeSpan.FromSeconds(5),
            errorNumbersToAdd: null);
    });
});

// 2. Options Registration
builder.Services.Configure<JwtOptions>(
    builder.Configuration.GetSection(JwtOptions.SectionName));
builder.Services.Configure<AdminSetupOptions>(
    builder.Configuration.GetSection(AdminSetupOptions.SectionName));
builder.Services.Configure<OpenAIOptions>(
    builder.Configuration.GetSection(OpenAIOptions.SectionName));
builder.Services.Configure<CreditPricingOptions>(
    builder.Configuration.GetSection(CreditPricingOptions.SectionName));
builder.Services.Configure<CorsOptions>(
    builder.Configuration.GetSection(CorsOptions.SectionName));
builder.Services.Configure<RateLimitingOptions>(
    builder.Configuration.GetSection(RateLimitingOptions.SectionName));
builder.Services.Configure<PushOptions>(
    builder.Configuration.GetSection(PushOptions.SectionName));
builder.Services.Configure<MediaStorageOptions>(
    builder.Configuration.GetSection(MediaStorageOptions.SectionName));
builder.Services.Configure<EmailOptions>(
    builder.Configuration.GetSection(EmailOptions.SectionName));

var jwtOptions = builder.Configuration.GetSection(JwtOptions.SectionName).Get<JwtOptions>() ?? new JwtOptions();
var openAiOptions = builder.Configuration.GetSection(OpenAIOptions.SectionName).Get<OpenAIOptions>() ?? new OpenAIOptions();
var corsOptions = builder.Configuration.GetSection(CorsOptions.SectionName).Get<CorsOptions>() ?? new CorsOptions();
var rateLimitOptions = builder.Configuration.GetSection(RateLimitingOptions.SectionName).Get<RateLimitingOptions>()
    ?? new RateLimitingOptions();

ValidateJwtSecretForEnvironment(builder.Environment, jwtOptions);

// 3. JWT Authentication & Authorization
builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    // Enforce HTTPS metadata validation outside Development.
    options.RequireHttpsMetadata = !builder.Environment.IsDevelopment();
    options.SaveToken = true;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtOptions.Secret)),
        ValidateIssuer = true,
        ValidIssuer = jwtOptions.Issuer,
        ValidateAudience = true,
        ValidAudience = jwtOptions.Audience,
        ValidateLifetime = true,
        ClockSkew = TimeSpan.FromSeconds(30)
    };
    // Query-string JWTs can leak via logs/Referer — Development-only for local tooling.
    if (builder.Environment.IsDevelopment())
    {
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var accessToken = context.Request.Query["access_token"];
                if (!string.IsNullOrEmpty(accessToken))
                {
                    context.Token = accessToken;
                }
                return Task.CompletedTask;
            }
        };
    }
});

builder.Services.AddAuthorization();

// 4. HTTP Client for OpenAI Services
builder.Services.AddHttpClient<IOpenAIService, OpenAIService>(client =>
{
    client.BaseAddress = new Uri(openAiOptions.BaseUrl);
    client.Timeout = TimeSpan.FromSeconds(openAiOptions.TimeoutSeconds > 0 ? openAiOptions.TimeoutSeconds : 120);
});

// 5. Dependency Injection for Business Services
builder.Services.AddSingleton<IEmailSender, EmailSender>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IProjectService, ProjectService>();
builder.Services.AddScoped<ICreditService, CreditService>();
builder.Services.AddScoped<ITuningService, TuningService>();
builder.Services.AddScoped<IContentModerationService, ContentModerationService>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<IPushNotificationService, PushNotificationService>();
builder.Services.AddScoped<IAdminService, AdminService>();
builder.Services.AddSingleton<IMediaBlobStore>(sp =>
{
    var opts = sp.GetRequiredService<Microsoft.Extensions.Options.IOptions<MediaStorageOptions>>().Value
               ?? new MediaStorageOptions();
    var provider = (opts.Provider ?? "Sql").Trim();
    if (provider.Equals("FileSystem", StringComparison.OrdinalIgnoreCase))
    {
        return ActivatorUtilities.CreateInstance<FileSystemMediaBlobStore>(sp);
    }

    return ActivatorUtilities.CreateInstance<SqlMediaBlobStore>(sp);
});
builder.Services.AddSingleton<IGenerationJobQueue, GenerationJobQueue>();
builder.Services.AddHostedService<GenerationBackgroundService>();

// 6. Controllers and Swagger/OpenAPI with JWT Support
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "TuneAI API",
        Version = "v1",
        Description = "TuneAI - AI-Powered Car Tuning Platform with SQL Server image binary persistence and OpenAI Image-to-Image editing"
    });

    // Add JWT Bearer definition to Swagger
    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Description = "JWT Authorization header using the Bearer scheme. Example: \"Authorization: Bearer {token}\"",
        Name = "Authorization",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.ApiKey,
        Scheme = "Bearer"
    });

    c.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

// 7. CORS — permissive in Development; explicit origins only outside Development
const string CorsPolicyName = "TuneAICors";
builder.Services.AddCors(options =>
{
    options.AddPolicy(CorsPolicyName, policy =>
    {
        if (builder.Environment.IsDevelopment())
        {
            policy.AllowAnyOrigin()
                  .AllowAnyMethod()
                  .AllowAnyHeader();
            return;
        }

        var origins = (corsOptions.AllowedOrigins ?? Array.Empty<string>())
            .Where(o => !string.IsNullOrWhiteSpace(o))
            .Select(o => o.Trim())
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToArray();

        if (origins.Length == 0)
        {
            // No browser cross-origin access; native mobile clients are unaffected.
            policy.SetIsOriginAllowed(_ => false);
            return;
        }

        policy.WithOrigins(origins)
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});

// 8. Rate limiting — global + named policies for auth and AI generate
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.OnRejected = async (context, cancellationToken) =>
    {
        context.HttpContext.Response.ContentType = "application/json";
        await context.HttpContext.Response.WriteAsync(
            """{"message":"Too many requests. Please slow down and try again shortly."}""",
            cancellationToken);
    };

    options.GlobalLimiter = PartitionedRateLimiter.Create<HttpContext, string>(httpContext =>
    {
        var key = ResolveClientKey(httpContext);
        return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = Math.Max(1, rateLimitOptions.GlobalPermitLimit),
            Window = TimeSpan.FromSeconds(Math.Max(1, rateLimitOptions.GlobalWindowSeconds)),
            QueueLimit = 0,
            AutoReplenishment = true
        });
    });

    options.AddPolicy("auth", httpContext =>
    {
        var key = "auth:" + ResolveClientKey(httpContext);
        return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = Math.Max(1, rateLimitOptions.AuthPermitLimit),
            Window = TimeSpan.FromSeconds(Math.Max(1, rateLimitOptions.AuthWindowSeconds)),
            QueueLimit = 0,
            AutoReplenishment = true
        });
    });

    options.AddPolicy("generate", httpContext =>
    {
        var userId = httpContext.User?.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value
                     ?? httpContext.User?.FindFirst("sub")?.Value;
        var key = "generate:" + (!string.IsNullOrWhiteSpace(userId) ? userId : ResolveClientKey(httpContext));
        return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = Math.Max(1, rateLimitOptions.GeneratePermitLimit),
            Window = TimeSpan.FromSeconds(Math.Max(1, rateLimitOptions.GenerateWindowSeconds)),
            QueueLimit = 0,
            AutoReplenishment = true
        });
    });
});

var app = builder.Build();

if (!string.IsNullOrWhiteSpace(openAiOptions.ApiKey))
{
    app.Logger.LogInformation("OpenAI ApiKey is configured — real image generation is enabled.");
}
else if (openAiOptions.UseLocalMockWhenApiKeyMissing && app.Environment.IsDevelopment())
{
    app.Logger.LogWarning("OpenAI ApiKey missing — Development local mock images are enabled.");
}
else
{
    app.Logger.LogWarning("OpenAI ApiKey is not configured. Generation endpoints will return API_KEY_MISSING.");
}

// Swagger available in all environments (useful for ACI / staging HTTP endpoints).
app.UseSwagger();
app.UseSwaggerUI(c =>
{
    c.SwaggerEndpoint("/swagger/v1/swagger.json", "TuneAI API v1");
});

app.UseCors(CorsPolicyName);

// HTTPS redirection is opt-in: ACI and mobile clients often use plain HTTP.
// Enable via Hosting:EnableHttpsRedirection=true when TLS terminates on this host.
var enableHttpsRedirect = app.Configuration.GetValue("Hosting:EnableHttpsRedirection", false);
if (enableHttpsRedirect)
{
    app.UseHsts();
    app.UseHttpsRedirection();
}

// Static files (wwwroot). /admin redirects into the unified Studio admin panel.
app.UseDefaultFiles();
app.UseStaticFiles();

// Auth before rate limiting so "generate" can partition by user id.
app.UseAuthentication();
app.UseMiddleware<ActiveUserMiddleware>();
app.UseAuthorization();
app.UseRateLimiter();

app.MapControllers();

app.MapGet("/admin", () => Results.Redirect("/admin/"));

app.Run();

static string ResolveClientKey(HttpContext httpContext)
{
    var forwarded = httpContext.Request.Headers["X-Forwarded-For"].FirstOrDefault();
    if (!string.IsNullOrWhiteSpace(forwarded))
    {
        return forwarded.Split(',')[0].Trim();
    }

    return httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
}

static void ValidateJwtSecretForEnvironment(IHostEnvironment environment, JwtOptions jwtOptions)
{
    // Known insecure / committed / documentation placeholders — never allow outside Development.
    string[] blockedSecrets =
    [
        "TuneAI_Development_JWT_Secret_Key_Minimum_32_Characters_Long_For_Security_2026!",
        "REPLACE_WITH_YOUR_32_CHAR_OR_LONGER_SECURE_RANDOM_KEY_HERE_2026!",
        "TuneAI-Production-Grade-Super-Secret-Key-Must-Be-32-Bytes-Long"
    ];

    if (string.IsNullOrWhiteSpace(jwtOptions.Secret) || jwtOptions.Secret.Length < 32)
    {
        throw new InvalidOperationException(
            "Jwt:Secret must be configured and at least 32 characters. " +
            "Set it via user-secrets, environment variable Jwt__Secret, or Key Vault.");
    }

    if (!environment.IsDevelopment() &&
        blockedSecrets.Any(s => string.Equals(jwtOptions.Secret, s, StringComparison.Ordinal)))
    {
        throw new InvalidOperationException(
            "Jwt:Secret must not use a committed Development/docs placeholder outside Development. " +
            "Configure a unique production secret via environment / Key Vault.");
    }
}
