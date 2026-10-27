# TuneAI Comprehensive Architecture Specification

## 1. Executive Summary & System Overview

**TuneAI** is an AI-powered car tuning mobile platform engineered for automotive enthusiasts and digital creators. The platform enables users to capture or upload high-resolution photographs of their vehicles, apply specialized automotive tuning styles (Sport, Luxury, Black Edition, Racing, JDM, Stance, Off-road, Vintage Restomod, Cyberpunk, Custom), toggle granular aero/chassis components, and generate photo-realistic concept renderings.

The technical architecture is strictly standardized on:
- **Mobile Client**: Flutter & Dart (Cross-platform Android & iOS)
- **Backend API**: ASP.NET Core 8.0 Web API (C#)
- **Database Engine**: Microsoft SQL Server with non-clustered indexing and dedicated binary streaming endpoints for `VARBINARY(MAX)` image persistence
- **AI Synthesis**: OpenAI Image Editing API (`/v1/images/edits` with `multipart/form-data`) using modern GPT Image models (`gpt-image-2.5-sunburst`, `gpt-image-2`)
- **Security & Authorization**: JWT Bearer token authentication with BCrypt password hashing and role-based access control (Admin / Member)
- **Financial & Monetization Ledger**: Double-entry credit ledger, atomic reservation/refund state machine, and idempotent purchase processing

```
+-------------------------------------------------------------------------+
|                           Flutter Mobile Client                         |
|  - 22 Responsive Screens (Studio, Compare, Garage, History, Store, etc) |
|  - State Management: Provider Pattern (Auth, Garage, Tuning, Credits)    |
|  - Persistence: SharedPreferences Token Storage & Cache                 |
+------------------------------------+------------------------------------+
                                     | HTTPS (REST / JSON & Binary Streams)
                                     v
+-------------------------------------------------------------------------+
|                       ASP.NET Core 8.0 Web API                          |
|  - JWT Bearer Authentication & Role-Based Access Control (RBAC)         |
|  - Global Exception Handling, Model Validation & Request Auditing       |
|  - Atomic Credit Deduction & Automatic Failure Refund Engine            |
|  - OpenAI Image-to-Image Multipart/Form-Data Orchestrator              |
+-------------------+---------------------------------+-------------------+
                    |                                 |
                    | Entity Framework Core / TDS     | HTTPS / REST (Multipart)
                    v                                 v
+--------------------------------------+   +------------------------------+
|         Microsoft SQL Server         |   |       OpenAI Image API       |
|  - Users & Roles (BCrypt Hashes)     |   |  - POST /v1/images/edits     |
|  - CarProjects (Original Binary)     |   |  - Image-to-Image Transforms |
|  - GenerationRequests & Status Audit |   |  - Prompt Conditioning       |
|  - GeneratedImages (Output Binary)   |   |  - Content Policy Validation |
|  - CreditTransactions & Purchases    |   +------------------------------+
|  - Notifications & AuditLogs         |
+--------------------------------------+
```

---

## 2. Component Responsibilities

### 2.1 Flutter Mobile Client (`tuneai-mobile`)
The Flutter client delivers an automotive-grade dark-themed UI adhering to reactive architectural principles:
- **Presentation Layer (22 Dedicated Screens)**:
  1. `SplashScreen`: Cold-boot branding, session validation, and intelligent routing.
  2. `OnboardingScreen`: 3-stage visual introduction highlighting AI car tuning, garage management, and custom style controls.
  3. `AuthScreen`: Dual-mode Login / Registration with BCrypt credential validation on the backend.
  4. `HomeScreen`: Quick studio launch, real-time credit status pill, recent projects carousel, and style inspiration grid.
  5. `TuningStudioScreen`: Central workspace integrating vehicle selection, style cards, part options, prompt input, and generation triggers.
  6. `ImagePickerScreen`: High-resolution gallery selection or live camera capture with pre-flight format validation.
  7. `StyleSelectionScreen`: Visual grid of all 10 tuning styles with detailed automotive modifiers.
  8. `TuningOptionsScreen`: Granular part toggles (widebody kits, rear wings, carbon diffusers, forged wheels, exhaust tips).
  9. `PromptInputScreen`: Natural language design conditioning with automotive keyword shortcuts.
  10. `GenerationProgressScreen`: Multi-phase visual rendering progress indicator with real-time status polling.
  11. `GeneratedResultScreen`: High-definition display of generated output with generation metrics.
  12. `BeforeAfterScreen`: Interactive split-screen slider for instantaneous original vs. tuned comparisons.
  13. `SaveShareScreen`: Export rendered concepts, download to device, or share via native system sheets.
  14. `GarageScreen`: User vehicle portfolio, project renaming, deletion, and quick retune options.
  15. `ProjectDetailScreen`: Detailed breakdown of vehicle specifications, modifications, and generation history.
  16. `GenerationHistoryScreen`: Chronological timeline of all historical prompts, styles, costs, and statuses.
  17. `CreditHistoryScreen`: Real-time transaction ledger displaying deposits, deductions, and refunds.
  18. `PurchaseCreditsScreen`: Tiered credit package store with instant checkout and balance updates.
  19. `ProfileScreen`: User avatar, statistics summary (projects, renders, credits spent), and profile editing.
  20. `SettingsScreen`: Theme preferences, API server address overrides, cache clearing, and account deletion workflow.
  21. `HelpSupportScreen`: Automotive FAQ accordion, support ticketing, and contact channels.
  22. `LegalTermsScreen`: Privacy policy, terms of service, and AI content generation disclaimers.

- **State Management & Architecture**:
  - `AuthProvider`: Manages JWT tokens, session lifecycle, and authenticated user profiles.
  - `GarageProvider`: Manages car projects, vehicle photo uploads, and project mutations.
  - `TuningProvider`: Manages tuning studio state, style presets, custom prompts, and AI execution.
  - `CreditsProvider`: Tracks live balance, available packages, purchase flows, and ledger logs.
  - `NotificationsProvider`: Polls unread alerts and coordinates in-app notifications.

### 2.2 ASP.NET Core Web API (`TuneAI.Backend`)
The backend orchestrates all security, business rules, transactional guarantees, and external AI integrations:
- **Authentication & Authorization**: Issues HMAC-SHA256 signed JWT tokens (configurable lifetime) and refresh tokens. Role-based policies restrict administration endpoints to `Admin` users.
- **Credit Engine**: Guarantees atomic credit deductions via SQL Server transactional updates (`AvailableCredits >= cost`). Employs a non-reentrant refund mechanism when upstream AI calls fail.
- **Prompt Engineering & Context Enrichment**: Blends vehicle make/model/year with tuning style parameters, aero components, and user prompt instructions to produce photorealistic automotive prompts.
- **OpenAI Proxy & Image Transformation**: Transmits original vehicle images and conditioning prompts via `multipart/form-data` to `/v1/images/edits`. Handles Base64 or URL responses, image byte extraction, and error code normalization.
- **Streaming Endpoints**: Serves raw image payloads (`image/png`, `image/jpeg`) with cache control headers, preventing binary bloat in standard REST JSON listings.

---

## 3. Database Architecture & Binary Storage

### 3.1 SQL Server Entity Model
The schema comprises 8 core relational entities designed for ACID compliance and performance:
1. `Users`: Identity, email uniqueness, BCrypt password hash, role (`Member`/`Admin`), available credits constraint (`CHECK (AvailableCredits >= 0)`), and refresh token data.
2. `CarProjects`: Vehicle metadata (Make, Model, Year, Notes), ownership link (`UserId`), archive state (`IsArchived`), and original vehicle binary (`OriginalImageData VARBINARY(MAX)`).
3. `GenerationRequests`: Tracks request lifecycle (`Pending` -> `Processing` -> `Completed` / `Failed`), execution mode (`ImageToImage` / `TextToImage`), style preset, enriched prompt, OpenAI request ID, credit cost, and failure diagnostics.
4. `GeneratedImages`: Output image binary (`ImageData VARBINARY(MAX)`), revised prompt, file size, dimensions (`Width`, `Height`), and MIME type.
5. `CreditTransactions`: Double-entry audit ledger recording every credit debit, purchase deposit, bonus, or failed-generation refund.
6. `Purchases`: Commercial store purchase ledger with unique `PaymentReference` constraints ensuring idempotent store billing.
7. `Notifications`: In-app notification center tracking user notifications, status, and read receipts.
8. `AuditLogs`: Security and administrative audit trail recording critical actions, IP addresses, and actors.

### 3.2 Binary Optimization Strategy
- **Index Segregation**: `VARBINARY(MAX)` columns are strictly excluded from all non-clustered indexes. Only keys, timestamps, and filter fields are indexed.
- **DTO Projection**: Listing queries (`GET /api/carprojects`, `GET /api/tuning/history`) project lightweight records without image byte arrays.
- **Dedicated Streams**: `GET /api/carprojects/{id}/image` and `GET /api/tuning/images/{id}` stream raw image bytes directly using HTTP 200 File responses.

---

## 4. Real AI Image Generation: Image-to-Image Workflow

Modern OpenAI image-to-image editing uses `/v1/images/edits`:
1. **Request Validation**: Validates user ownership, image MIME types (PNG, JPEG, WebP), file size (< 30MB), and available credits.
2. **Credit Reservation**: Atomic credit deduction is committed to the database before invoking OpenAI.
3. **Payload Construction**:
   - Original car image bytes formatted as `multipart/form-data` form field `image`.
   - Prompt conditioned with automotive terminology, camera perspective retention, and lighting cues.
   - Model parameter configured to supported editing models (e.g., `gpt-image-2.5-sunburst` or `gpt-image-2`).
4. **Execution & Resiliency**:
   - Upstream HTTP timeouts set to 120 seconds.
   - Transient 429 rate limits handled with backoff.
5. **Persistence or Refund**:
   - **Success**: Generated bytes parsed, stored in `dbo.GeneratedImages`, and request marked `Completed`.
   - **Failure**: Upstream errors caught, request marked `Failed`, and a credit `Refund` transaction is issued immediately to restore user balance.

---

## 5. Security & Secret Management

- **Zero Client Secret Exposure**: Flutter application contains no private API keys or database connection strings.
- **Local Development**: Managed using .NET User Secrets (`dotnet user-secrets set "OpenAI:ApiKey"`).
- **Production Deployments**: Configured via environment variables (`TUNEAI_OPENAI__APIKEY`, `TUNEAI_JWT__SECRETKEY`, `ConnectionStrings__DefaultConnection`).
- **Cryptographic Storage**: User passwords hashed using BCrypt with individual salts.
- **Ownership Verification**: All project, image, and credit endpoints enforce explicit ownership checks comparing the authenticated `ClaimTypes.NameIdentifier` against the resource's `UserId`.
