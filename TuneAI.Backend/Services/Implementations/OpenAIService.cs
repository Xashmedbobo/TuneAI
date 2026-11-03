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

    /// <summary>
    /// Executes image-to-image editing using OpenAI Images Edits API (/v1/images/edits).
    /// Sends multipart/form-data containing source vehicle image and tuning instructions.
    /// </summary>
    public async Task<OpenAIGenerationResult> EditImageAsync(
        OpenAIImageEditRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
        {
            if (_options.UseLocalMockWhenApiKeyMissing)
            {
                // Keep the uploaded photo dimensions (demo mock files are often smaller).
                return await CreateLocalMockResultAsync(
                    request.ImageBytes,
                    request.Prompt,
                    "Image-to-Image Edits (local mock)",
                    cancellationToken);
            }

            _logger.LogError("OpenAI API key is missing or not configured.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "API_KEY_MISSING",
                ErrorMessage: "OpenAI API key is not configured on the server. Please configure 'OpenAI:ApiKey' in server user-secrets or environment variables."
            );
        }

        var endpoint = new Uri(new Uri(_options.BaseUrl), "images/edits");
        var model = request.Model ?? _options.DefaultModel;
        var size = request.Size ?? _options.DefaultSize;

        // Model validation against officially supported image-editing models
        if (!OpenAIOptions.IsModelSupported(model))
        {
            _logger.LogWarning("Configured AI model '{Model}' is not supported for image editing.", model);
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "UNSUPPORTED_MODEL",
                ErrorMessage: $"The configured AI model '{model}' is not supported for image editing. Supported models: {string.Join(", ", OpenAIOptions.DocumentedEditModels)}."
            );
        }

        using var form = new MultipartFormDataContent();

        // 1. Image binary content
        var imageContent = new ByteArrayContent(request.ImageBytes);
        var mediaType = string.IsNullOrWhiteSpace(request.ImageContentType) ? "image/png" : request.ImageContentType;
        var fileName = mediaType.ToLowerInvariant() switch
        {
            "image/jpeg" or "image/jpg" => "car_source.jpg",
            "image/webp" => "car_source.webp",
            _ => "car_source.png"
        };
        imageContent.Headers.ContentType = new MediaTypeHeaderValue(mediaType);
        form.Add(imageContent, "image", fileName);

        // 2. Prompt content
        form.Add(new StringContent(request.Prompt, Encoding.UTF8), "prompt");

        // 3. Model parameter (e.g. gpt-image-2.5-sunburst)
        form.Add(new StringContent(model, Encoding.UTF8), "model");

        // 4. Size parameter
        form.Add(new StringContent(size, Encoding.UTF8), "size");

        // 5. Response format — DALL·E only. GPT image models always return b64_json and reject this field.
        if (OpenAIOptions.SupportsResponseFormat(model))
        {
            form.Add(new StringContent("b64_json", Encoding.UTF8), "response_format");
        }

        using var httpRequest = new HttpRequestMessage(HttpMethod.Post, endpoint)
        {
            Content = form
        };
        httpRequest.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);

        return await ExecuteAndParseResponseAsync(httpRequest, "Image-to-Image Edits", cancellationToken);
    }

    /// <summary>
    /// Executes text-to-image concept generation (/v1/images/generations) as a fallback for projects without photos.
    /// </summary>
    public async Task<OpenAIGenerationResult> GenerateImageAsync(
        OpenAIGenerationRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_options.ApiKey))
        {
            if (_options.UseLocalMockWhenApiKeyMissing)
            {
                var mockBytes = await LoadLocalMockImageAsync(cancellationToken)
                    ?? Convert.FromBase64String(
                        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO5nN9kAAAAASUVORK5CYII=");
                return await CreateLocalMockResultAsync(
                    mockBytes,
                    request.Prompt,
                    "Text-to-Image Generation (local mock)",
                    cancellationToken);
            }

            _logger.LogError("OpenAI API key is missing or not configured.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "API_KEY_MISSING",
                ErrorMessage: "OpenAI API key is not configured on the server. Please configure 'OpenAI:ApiKey' in server user-secrets or environment variables."
            );
        }

        var endpoint = new Uri(new Uri(_options.BaseUrl), "images/generations");
        var model = request.Model ?? _options.DefaultModel;

        if (!OpenAIOptions.IsModelSupported(model))
        {
            _logger.LogWarning("Configured AI model '{Model}' is not supported.", model);
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "UNSUPPORTED_MODEL",
                ErrorMessage: $"The configured AI model '{model}' is not supported. Supported models: {string.Join(", ", OpenAIOptions.DocumentedEditModels)}."
            );
        }

        var quality = OpenAIOptions.ResolveQuality(model, request.Quality, _options.DefaultQuality);
        var payload = new Dictionary<string, object?>
        {
            ["model"] = model,
            ["prompt"] = request.Prompt,
            ["n"] = 1,
            ["size"] = request.Size ?? _options.DefaultSize,
            ["quality"] = quality
        };

        // GPT image models always return b64_json and reject response_format with unknown_parameter.
        if (OpenAIOptions.SupportsResponseFormat(model))
        {
            payload["response_format"] = "b64_json";
        }

        var json = JsonSerializer.Serialize(payload);
        using var httpRequest = new HttpRequestMessage(HttpMethod.Post, endpoint)
        {
            Content = new StringContent(json, Encoding.UTF8, "application/json")
        };
        httpRequest.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);

        return await ExecuteAndParseResponseAsync(httpRequest, "Text-to-Image Generation", cancellationToken);
    }

    private Task<OpenAIGenerationResult> CreateLocalMockResultAsync(
        byte[] imageBytes,
        string prompt,
        string operationName,
        CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();
        _logger.LogWarning(
            "OpenAI ApiKey missing — serving {OperationName} mock payload for local Development ({ByteCount} bytes).",
            operationName,
            imageBytes.Length);

        return Task.FromResult(new OpenAIGenerationResult(
            IsSuccess: true,
            ImageBytes: imageBytes,
            RevisedPrompt: $"[LOCAL MOCK] {prompt}"
        ));
    }

    private static readonly string[] LocalMockCandidates =
    [
        Path.Combine("Assets", "Examples", "mock_generated.jpg"),
        Path.Combine("Assets", "Examples", "sample_car_tuned_mock.jpg"),
        Path.Combine("Assets", "Examples", "sample_car_01.jpg"),
    ];

    private async Task<byte[]?> LoadLocalMockImageAsync(CancellationToken cancellationToken)
    {
        foreach (var relative in LocalMockCandidates)
        {
            var path = Path.Combine(AppContext.BaseDirectory, relative);
            if (!File.Exists(path))
            {
                continue;
            }

            try
            {
                return await File.ReadAllBytesAsync(path, cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Failed to read local mock image at {Path}.", path);
            }
        }

        _logger.LogWarning("No local mock example images found under Assets/Examples.");
        return null;
    }

    private async Task<OpenAIGenerationResult> ExecuteAndParseResponseAsync(
        HttpRequestMessage httpRequest,
        string operationName,
        CancellationToken cancellationToken)
    {
        try
        {
            _logger.LogInformation("Submitting request to OpenAI API: {OperationName}", operationName);
            using var response = await _httpClient.SendAsync(httpRequest, cancellationToken);
            var responseBody = await response.Content.ReadAsStringAsync(cancellationToken);

            if (!response.IsSuccessStatusCode)
            {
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
                    // If response is not JSON, retain generic error message
                }

                var sanitizedError = OpenAIOptions.SanitizeErrorMessage(errorMessage);
                _logger.LogWarning("OpenAI API returned HTTP {StatusCode}: Code={ErrorCode}, Message={ErrorMessage}",
                    response.StatusCode, errorCode, sanitizedError);

                return new OpenAIGenerationResult(
                    IsSuccess: false,
                    ErrorCode: errorCode,
                    ErrorMessage: sanitizedError
                );
            }

            var apiResponse = JsonSerializer.Deserialize<OpenAIImageResponse>(responseBody, new JsonSerializerOptions
            {
                PropertyNameCaseInsensitive = true
            });

            var firstImage = apiResponse?.Data?.FirstOrDefault();
            if (firstImage == null)
            {
                return new OpenAIGenerationResult(
                    IsSuccess: false,
                    ErrorCode: "EMPTY_PAYLOAD",
                    ErrorMessage: "OpenAI returned an empty image payload."
                );
            }

            byte[]? imageBytes = null;

            // Scenario A: Base64 JSON returned
            if (!string.IsNullOrEmpty(firstImage.B64Json))
            {
                imageBytes = Convert.FromBase64String(firstImage.B64Json);
            }
            // Scenario B: Temporary URL returned -> download into byte array immediately
            else if (!string.IsNullOrEmpty(firstImage.Url))
            {
                _logger.LogInformation("Downloading generated image bytes from temporary OpenAI URL: {Url}", firstImage.Url);
                using var imageDownloadResponse = await _httpClient.GetAsync(firstImage.Url, cancellationToken);
                if (imageDownloadResponse.IsSuccessStatusCode)
                {
                    imageBytes = await imageDownloadResponse.Content.ReadAsByteArrayAsync(cancellationToken);
                }
                else
                {
                    return new OpenAIGenerationResult(
                        IsSuccess: false,
                        ErrorCode: "IMAGE_DOWNLOAD_FAILED",
                        ErrorMessage: "Failed to download generated image payload from temporary storage URL."
                    );
                }
            }

            if (imageBytes == null || imageBytes.Length == 0)
            {
                return new OpenAIGenerationResult(
                    IsSuccess: false,
                    ErrorCode: "EMPTY_IMAGE_BYTES",
                    ErrorMessage: "Could not extract valid image bytes from OpenAI API response."
                );
            }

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
                ErrorMessage: "Failed to communicate with OpenAI API due to network connectivity issues."
            );
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled exception during OpenAI image generation.");
            return new OpenAIGenerationResult(
                IsSuccess: false,
                ErrorCode: "UNEXPECTED_ERROR",
                ErrorMessage: OpenAIOptions.SanitizeErrorMessage(ex.Message)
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

        [JsonPropertyName("url")]
        public string? Url { get; set; }

        [JsonPropertyName("revised_prompt")]
        public string? RevisedPrompt { get; set; }
    }
}
