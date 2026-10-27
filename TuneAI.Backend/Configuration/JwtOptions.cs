namespace TuneAI.Backend.Configuration;

public class JwtOptions
{
    public const string SectionName = "Jwt";

    /// <summary>
    /// Secret symmetric key for HMAC SHA256 signing (minimum 32 characters/256 bits).
    /// In production, supply via User Secrets, Key Vault, or Environment Variables.
    /// NEVER commit production secrets to Git.
    /// </summary>
    public string Secret { get; set; } = "TuneAI_Development_JWT_Secret_Key_Minimum_32_Characters_Long_For_Security_2026!";

    public string Issuer { get; set; } = "TuneAI";

    public string Audience { get; set; } = "TuneAI-App";

    public int AccessTokenExpirationMinutes { get; set; } = 120;

    public int RefreshTokenExpirationDays { get; set; } = 30;
}
