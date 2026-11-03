namespace TuneAI.Backend.Configuration;

public class JwtOptions
{
    public const string SectionName = "Jwt";

    /// <summary>
    /// Secret symmetric key for HMAC SHA256 signing (minimum 32 characters/256 bits).
    /// Supply via User Secrets, environment variable Jwt__Secret, or Key Vault.
    /// NEVER commit production secrets to Git.
    /// </summary>
    public string Secret { get; set; } = string.Empty;

    public string Issuer { get; set; } = "TuneAI";

    public string Audience { get; set; } = "TuneAI-App";

    public int AccessTokenExpirationMinutes { get; set; } = 120;

    public int RefreshTokenExpirationDays { get; set; } = 30;
}
