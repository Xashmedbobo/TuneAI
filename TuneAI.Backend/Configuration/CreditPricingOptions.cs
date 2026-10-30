namespace TuneAI.Backend.Configuration;

public class CreditPricingOptions
{
    public const string SectionName = "CreditPricing";

    /// <summary>
    /// Credit cost per image-to-image or text-to-image tuning generation. Default is 1 credit.
    /// </summary>
    public int GenerationCostCredits { get; set; } = 1;

    /// <summary>
    /// When true, allows simulated purchases for local testing and developer environments.
    /// Strictly false by default in production.
    /// </summary>
    public bool AllowSimulatedPurchases { get; set; } = false;

    /// <summary>
    /// Configurable list of available credit packages (from appsettings).
    /// Keep empty by default so JSON binding does not append onto initializer items.
    /// </summary>
    public List<CreditPackageConfig> Packages { get; set; } = new();
}

public class CreditPackageConfig
{
    public string Id { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public int Credits { get; set; }
    public decimal Price { get; set; }
    public string Currency { get; set; } = "USD";
    public bool IsPopular { get; set; }
}
