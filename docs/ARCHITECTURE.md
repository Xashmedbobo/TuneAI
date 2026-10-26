# TuneAI Architecture Specification

## 1. Executive Summary & System Overview

TuneAI is an AI-powered car tuning application designed to provide automotive enthusiasts with a visual tuning studio. Users can photograph or select their vehicles, choose tuning styles (widebody, aerodynamics, stance, cyberpunk, track-ready), specify custom modifications, and generate hyper-realistic concept renderings.

### System Architecture Diagram

```
+-------------------------------------------------------------+
|                     Flutter Mobile App                      |
| (Cross-platform Dart client: Android & iOS, Theme, UI/UX)   |
+------------------------------+------------------------------+
                               | HTTPS / JSON & Binary Streams
                               v
+-------------------------------------------------------------+
|                 ASP.NET Core Web API (C#)                   |
|  - Request Validation & Authentication Gateway              |
|  - Credit Ledger & Quotas Enforcement                       |
|  - AI Orchestration & Prompt Context Enrichment             |
|  - Binary Image Ingestion & Streaming Endpoints             |
+---------------+-----------------------------+---------------+
                |                             |
                | EF Core / TDS               | HTTPS / REST
                v                             v
+-------------------------------+  +--------------------------+
|     Microsoft SQL Server      |  |      OpenAI Image API    |
| - Users & Credit Transactions |  |  - DALL-E-3 Generations  |
| - CarProjects Metadata        |  |  - High-res B64 Images   |
| - GenerationRequests History  |  |  - Content Policy Engine |
| - GeneratedImages (VARBINARY) |  +--------------------------+
+-------------------------------+
```

---

## 2. Component Responsibilities

### 2.1 Responsibilities of the Flutter Application (`tuneai-mobile`)
The Flutter client is responsible for delivering a low-latency, responsive user interface and managing local presentation state:
- **Vehicle Presentation & Capture**: Camera integration and photo selection for user cars, along with client-side image compression and format normalization prior to backend upload.
- **Tuning Studio UX**: Interactive selector for styling presets (Widebody, Time-Attack, Stance, Cyberpunk, Restomod), body parts toggling (spoilers, fenders, wheels, diffusers), and custom prompt input.
- **Credit Balance & State Display**: Displaying available credits, estimated cost per generation, real-time generation progress indicators, and historical tuning galleries.
- **Secure Communication**: Interacting with the ASP.NET Core API via typed HTTP clients, handling client-side caching of images, offline state detection, and friendly error alerts.

### 2.2 Responsibilities of the ASP.NET Core Web API (`TuneAI.Backend`)
The ASP.NET Core Web API serves as the core system orchestrator, security perimeter, and transactional boundary:
- **API Surface & Validation**: Providing clean RESTful endpoints (`/api/carprojects`, `/api/generationrequests`, `/api/health`) with request validation.
- **Credit Ledger Transactions**: Atomically checking and deducting credits prior to calling upstream AI endpoints, and applying refunds if generations fail unexpectedly.
- **Context Enrichment**: Transforming simple user inputs into automotive-specific engineering prompts optimized for OpenAI Image generation.
- **OpenAI Integration & Isolation**: Shielding OpenAI API credentials and internal rate limits from client exposure, enforcing timeouts, and parsing JSON/Base64 payloads.
- **Database & Binary Management**: Managing Entity Framework Core entities, storing original photos and generated results into SQL Server, and streaming binary images directly to clients with caching headers.

---

## 3. Database & Image Binary Storage in SQL Server

### 3.1 Schema & Table Segregation
Image data and relational metadata are structured into five core tables:
1. `dbo.Users`: Account profile, status flag, and balance constraints (`CHECK (AvailableCredits >= 0)`).
2. `dbo.CarProjects`: Vehicle metadata (Make, Model, Year, Notes) and source photo binary (`OriginalImageData VARBINARY(MAX)`).
3. `dbo.GenerationRequests`: State machine tracking generation progress (`Pending` -> `Processing` -> `Completed` / `Failed`), prompt records, OpenAI request IDs, and error diagnostics.
4. `dbo.GeneratedImages`: AI output records, dimensions, mime type, revised prompt, and raw image bytes (`ImageData VARBINARY(MAX)`).
5. `dbo.CreditTransactions`: Double-entry audit ledger recording all credit acquisitions, usage, and refunds.

### 3.2 Binary Storage Strategy (`VARBINARY(MAX)`)
Storing image binaries directly in SQL Server satisfies strict consistency, unified transactional backups, and single-data-store simplicity:
- **Avoid Table Scan Overhead**: Non-clustered indexes on `CarProjects` and `GeneratedImages` include only foreign keys, IDs, and metadata columns (e.g. `Width`, `Height`, `ContentType`, `CreatedAtUtc`), excluding `VARBINARY(MAX)` from index pages.
- **Projection Queries**: Metadata queries (`GET /api/carprojects`) explicitly select metadata only (omitting `OriginalImageData` or using boolean indicators like `HasOriginalImage = ImageData != null`).
- **Dedicated Streaming Endpoints**: Dedicated endpoints (`GET /api/carprojects/{id}/image` and `GET /api/generationrequests/images/{id}`) query the binary column and return `File(bytes, contentType)`, ensuring API responses for lists remain lightweight (kilobytes instead of megabytes).

---

## 4. Backend Communication with OpenAI Image API

```
Flutter Client               TuneAI.Backend                 OpenAI Image API
     |                             |                               |
     | 1. POST /generationrequests |                               |
     |---------------------------->|                               |
     |                             | 2. Deduct credits & init req  |
     |                             | 3. Build enriched prompt      |
     |                             | 4. POST /v1/images/gen (B64)  |
     |                             |------------------------------>|
     |                             | 5. Process prompt & render    |
     |                             |<------------------------------|
     |                             | 6. Decode Base64 to byte[]    |
     |                             | 7. Save to SQL Server         |
     | 8. 201 Created (Metadata)   |    (GeneratedImages table)    |
     |<----------------------------|                               |
     |                             |                               |
     | 9. GET /images/{id}         |                               |
     |---------------------------->|                               |
     | 10. Stream PNG binary       |                               |
     |<----------------------------|                               |
```

1. **Prompt Engineering & Context Enrichment**: The backend combines vehicle details (`Make`, `Model`, `Year`), the selected style preset, target parts, and user prompt into an automotive concept generation prompt.
2. **Payload & Format Negotiation**: Requests are sent to OpenAI's `/v1/images/generations` using `model: "dall-e-3"`, specifying `response_format: "b64_json"`. This avoids external image URL expiration and eliminates secondary downloads.
3. **Binary Ingestion**: The backend decodes the Base64 response into a native `byte[]` array, records metadata (`SizeBytes`, `Width`, `Height`, `RevisedPrompt`), and writes it to `dbo.GeneratedImages`.

---

## 5. Secret Management

API keys and connection strings must never be stored in source code:
1. **Local Development**:
   - .NET Secret Manager (`dotnet user-secrets`) stores developer secrets on the local machine outside the repository path:
     ```bash
     dotnet user-secrets init --project TuneAI.Backend
     dotnet user-secrets set "OpenAI:ApiKey" "sk-your-openai-api-key" --project TuneAI.Backend
     dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=...;Database=TuneAIDb;..." --project TuneAI.Backend
     ```
2. **CI/CD & Production**:
   - Environment variables (`TUNEAI_OPENAI__APIKEY`, `ConnectionStrings__DefaultConnection`) or cloud vaults (Azure Key Vault, AWS Secrets Manager) inject secrets at startup.
3. **Mobile Client Protection**:
   - The Flutter application never receives the OpenAI API key. All AI operations are proxied through authenticated backend endpoints.

---

## 6. Error Handling Strategy for AI Generation

Image generation in AI pipelines involves network latency, content moderation, rate limiting, and model limits. The backend handles errors through structured resilience patterns:

### 6.1 Classification of Error States
- **Content Moderation / Policy Violations (`HTTP 400 - content_policy_violation`)**:
  - The backend catches OpenAI's safety trigger, sets `GenerationRequests.Status = 'Failed'`, logs the diagnostic code, and informs the user that the car design prompt violated safety guidelines.
- **Rate Limits & Quota Exhaustion (`HTTP 429 - rate_limit_exceeded`)**:
  - Transient 429 responses trigger exponential backoff. If max retries are exceeded, the request is marked `Failed` with code `RATE_LIMIT_EXCEEDED`.
- **Upstream Timeouts & Network Failures (`TaskCanceledException`, `HttpRequestException`)**:
  - Managed by `HttpClient.Timeout` (120 seconds). When a timeout occurs, the request status is updated to `Failed` with code `TIMEOUT`.
- **System or Unknown Errors**:
  - Captured by global exception filters; database state is updated to ensure requests do not hang in `Processing` indefinitely.

### 6.2 Transactional Credit Refund Policy
- If generation fails due to upstream API errors, rate limits, or network timeouts, the system records a `CreditTransaction` of type `Refund` and restores the user's `AvailableCredits` balance.
- If prompt validation fails prior to execution, no credits are deducted.
