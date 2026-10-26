using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.Options;
using TuneAI.Backend.Configuration;
using TuneAI.Backend.Services.Interfaces;

namespace TuneAI.Backend.Services.Implementations;

public class OpenAIService : IOpenAIService
{
    private readonly HttpClient _httpClient;
    private readonly OpenAIOptions _options;
    private readonly ILogger<OpenAIService> _logger;

    public OpenAIService(
        HttpClient httpClient,
        IOptions<OpenAIOptions> options,
        ILogger<OpenAIService> logger)
    {
        _httpClient = httpClient;
        _options = options.Value;
        _logger = logger;
    }

    public async Task<OpenAIGenerationResult> GenerateImageAsync(
        OpenAIGenerationRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
        {
            _logger.LogError("OpenAI API key is missing or not configured.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "API_KEY_MISSING",
                ErrorMessage: "OpenAI API key is not configured on the server."
            );
        }

        var endpoint = new Uri(new Uri(_options.BaseUrl), "images/generations");

        var payload = new
        {
            model = request.Model ?? _options.DefaultModel,
            prompt = request.Prompt,
            n = 1,
            size = request.Size ?? _options.DefaultSize,
            quality = request.Quality ?? _options.DefaultQuality,
            response_format = "b64_json"
        };

        var json = JsonSerializer.Serialize(payload);
        using var httpRequest = new HttpRequestMessage(HttpMethod.Post, endpoint)
        {
            Content = new StringContent(json, Encoding.UTF8, "application/json")
        };
        httpRequest.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);

        try
        {
            _logger.LogInformation("Sending generation request to OpenAI Images API. Model: {Model}", payload.model);
            using var response = await _httpClient.SendAsync(httpRequest, cancellationToken);

            var responseBody = await response.Content.ReadAsStringAsync(cancellationToken);

            if (!response.IsSuccessStatusCode)
            {
                _logger.LogWarning("OpenAI Images API responded with HTTP {StatusCode}: {Response}", response.StatusCode, responseBody);

                string errorCode = $"HTTP_{(int)response.StatusCode}";
                string errorMessage = "OpenAI service returned an error.";

                try
                {
                    using var doc = JsonDocument.Parse(responseBody);
                    if (doc.RootElement.TryGetProperty("error", out var errorElement))
                    {
                        if (errorElement.TryGetProperty("code", out var codeProp))
                        {
                            errorCode = codeProp.GetString() ?? errorCode;
                        }
                        if (errorElement.TryGetProperty("message", out var msgProp))
                        {
                            errorMessage = msgProp.GetString() ?? errorMessage;
                        }
                    }
                }
                catch
                {
                    // If response is not JSON, fallback to generic error message
                }

                return new OpenAIGenerationResult(
                    IsSuccess: false,
                    ErrorCode: errorCode,
                    ErrorMessage: errorMessage
                );
            }

            var apiResponse = JsonSerializer.Deserialize<OpenAIImageResponse>(responseBody, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });

            var firstImage = apiResponse?.Data?.FirstOrDefault();
            if (firstImage == null || string.IsNullOrEmpty(firstImage.B64Json))
            {
                return new OpenAIGenerationResult(
                    IsSuccess: false,
                    ErrorCode: "EMPTY_PAYLOAD",
                    ErrorMessage: "OpenAI returned an empty image payload."
                );
            }

            byte[] imageBytes = Convert.FromBase64String(firstImage.B64Json);

            return new OpenAIGenerationResult(
                IsSuccess: true,
                ImageBytes: imageBytes,
                RevisedPrompt: firstImage.RevisedPrompt
            );
        }
        catch (TaskCanceledException ex) when (cancellationToken.IsCancellationRequested)
        {
            _logger.LogWarning(ex, "OpenAI generation request was canceled by client.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "CLIENT_CANCELED",
                ErrorMessage: "The image generation request was canceled."
            );
        }
        catch (TaskCanceledException ex)
        {
            _logger.LogError(ex, "OpenAI generation request timed out after configured timeout.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "TIMEOUT",
                ErrorMessage: "The request to OpenAI timed out."
            );
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex, "Network connectivity error while reaching OpenAI Images API.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "NETWORK_ERROR",
                ErrorMessage: "Failed to communicate with OpenAI API due to a network error."
            );
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled exception during OpenAI image generation.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "UNEXPECTED_ERROR",
                ErrorMessage: ex.Message
            );
        }
    }

    private class OpenAIImageResponse
    {
        [JsonPropertyName("created")]
        public long Created { get; set; }

        [JsonPropertyName("data")]
        public List<OpenAIImageData>? Data { get; set; }
    }

    private class OpenAIImageData
    {
        [JsonPropertyName("b64_json")]
        public string? B64Json { get; set; }

        [JsonPropertyName("revised_prompt")]
        public string? RevisedPrompt { get; set; }
    }
}
