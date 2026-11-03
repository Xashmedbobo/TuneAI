namespace TuneAI.Backend.Configuration;

public class MediaStorageOptions
{
    public const string SectionName = "MediaStorage";

    /// <summary>Sql (default) or FileSystem.</summary>
    public string Provider { get; set; } = "Sql";

    /// <summary>Root folder for FileSystem provider (relative to content root or absolute).</summary>
    public string RootPath { get; set; } = "App_Data/media";
}
