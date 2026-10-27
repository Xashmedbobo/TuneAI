using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;

namespace TuneAI.Backend.Tests;

public class TestHostEnvironment : IHostEnvironment
{
    public string EnvironmentName { get; set; } = "Development";
    public string ApplicationName { get; set; } = "TuneAI.Tests";
    public string ContentRootPath { get; set; } = AppContext.BaseDirectory;
    public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
}
