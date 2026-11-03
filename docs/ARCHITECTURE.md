# TuneAI Comprehensive Architecture Specification

## 1. Executive Summary & System Overview

**TuneAI** is an AI-powered car tuning mobile platform engineered for automotive enthusiasts and digital creators. The platform enables users to capture or upload high-resolution photographs of their vehicles, apply specialized automotive tuning styles (Sport, Luxury, Black Edition, Racing, JDM, Stance, Off-road, Vintage Restomod, Cyberpunk, Custom), toggle granular aero/chassis components, and generate photo-realistic concept renderings.

The technical architecture is strictly standardized on:
- **Mobile Client**: Flutter & Dart (Cross-platform Android & iOS)
- **Backend API**: ASP.NET Core 8.0 Web API (C#)
- **Database Engine**: Microsoft SQL Server with non-clustered indexing and dedicated binary streaming endpoints for `VARBINARY(MAX)` image persistence
- **AI Synthesis**: OpenAI Image Editing API (`/v1/images/edits` with `multipart/form-data`) using modern GPT Image models (`gpt-image-2.5-sunburst`, `gpt-image-2`)
- **Security & Authorization**: JWT Bearer token authentication with BCrypt password hashing and role-based access control (Admin / User)
- **Financial & Monetization Ledger**: Double-entry credit ledger, atomic reservation/refund state machine, configurable package tiers, and idempotent purchase processing

```
+-------------------------------------------------------------------------+
|                           Flutter Mobile Client                         |
|  - 22 Responsive Screens (Studio, Compare, Garage, History, Store, etc) |
|  - State Management: Provider (Auth, Garage, Tuning, Credits, Theme, Net)|
|  - Light/dark theme + offline banner; tokens in flutter_secure_storage   |
|  - Dynamic Base URL persistence; grid loads JPEG thumbnails             |
+------------------------------------+------------------------------------+
                                     | HTTPS (REST / JSON & Binary Streams)
                                     v
+-------------------------------------------------------------------------+
|                       ASP.NET Core 8.0 Web API                          |
|  - JWT Bearer Authentication & Role-Based Access Control (RBAC)         |
|  - Global Exception Handling, Model Validation & Request Auditing       |
|  - Atomic Credit Deduction & Automatic Failure Refund Engine            |
|  - Configurable Pricing Options (CreditPricingOptions) via Settings     |
|  - Async generation queue (Channel + BackgroundService) → 202 + poll    |
|  - OpenAI Image-to-Image Multipart/Form-Data Orchestrator (b64_json)   |
|  - Static Admin SPA at /admin; health checks (DB + OpenAI key present) |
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

## 2. Component Responsibilities & Screen Audit

### 2.1 Flutter Mobile Client (`tuneai-mobile`)
The Flutter client uses a light-first TuneAI design system with optional dark mode (`ThemeProvider`), EN/UZ localization, and offline reachability UX. Core screens are implemented and wired to backend contracts:

| # | Screen File | Status | Verification & Functional Path |
| :--- | :--- | :--- | :--- |
| 1 | `splash_screen.dart` | **Fully Implemented** | Cold-boot branding, token verification via `AuthStorage`, intelligent route dispatch. |
| 2 | `onboarding_screen.dart` | **Fully Implemented** | 3-step feature walkthrough, marks onboarding completed in `AuthStorage`, routes to auth. |
| 3 | `auth_screen.dart` | **Fully Implemented** | Login/register, forgot/reset password (dev token when SMTP absent), JWT + refresh. |
| 4 | `home_screen.dart` | **Fully Implemented** | Studio quick-launcher, live credit pill, active vehicle list, bottom navigation. |
| 5 | `tuning_studio_screen.dart` | **Fully Implemented** | Studio workflow connecting car photo preview, style selection, aero parts toggles, and prompt. |
| 6 | `image_picker_screen.dart` | **Fully Implemented** | Camera capture and gallery selection, pre-flight 30MB check, multipart upload to API. |
| 7 | `style_selection_screen.dart` | **Fully Implemented** | Visual selection across 10 specialized automotive tuning presets. |
| 8 | `tuning_options_screen.dart` | **Fully Implemented** | Granular aero component toggles (widebody, GT wing, diffusers, custom wheels, exhaust). |
| 9 | `prompt_input_screen.dart` | **Fully Implemented** | Text input with quick automotive descriptor chips, updates `TuningProvider`. |
| 10 | `generation_progress_screen.dart` | **Fully Implemented** | Progress UI while client polls async generate (`202` → `GET requests/{id}`). |
| 11 | `generated_result_screen.dart` | **Fully Implemented** | High-definition display of generated output, favorite toggling, navigation to compare/share. |
| 12 | `before_after_screen.dart` | **Fully Implemented** | Interactive split comparison between original stock photo and AI concept rendering. |
| 13 | `save_share_screen.dart` | **Fully Implemented** | Real image binary download via `ApiService.downloadImageBytes`, size reporting, URL copying. |
| 14 | `garage_screen.dart` | **Fully Implemented** | User vehicle portfolio, active vs archived filter, add vehicle modal, project deletion. |
| 15 | `project_detail_screen.dart` | **Fully Implemented** | Vehicle specifications, photo upload trigger, edit name/make/model/year/notes, delete vehicle. |
| 16 | `generation_history_screen.dart` | **Fully Implemented** | Paginated timeline of historical prompts, styles, costs, and statuses (`GET /api/tuning/history`). |
| 17 | `credit_history_screen.dart` | **Fully Implemented** | Real double-entry audit ledger displaying deposits, debits, and automatic failure refunds. |
| 18 | `purchase_credits_screen.dart` | **Fully Implemented** | Tiered credit package store, provider selection, idempotent purchase processing. |
| 19 | `profile_screen.dart` | **Fully Implemented** | User stats (credits, cars), edit display name and password (`PUT /api/auth/profile`), delete account. |
| 20 | `settings_screen.dart` | **Fully Implemented** | API URL, `GET /api/health` probe (DB/OpenAI status), theme mode, language, cache clear. |
| 21 | `help_support_screen.dart` | **Fully Implemented** | Automotive tuning FAQ accordion, refund explanation, customer support contact sheet. |
| 22 | `legal_terms_screen.dart` | **Fully Implemented** | Privacy policy, terms of service, AI image copyright, and account deletion disclosures. |

---

## 3. Real AI Image Generation: Image-to-Image Workflow

Modern OpenAI image-to-image editing uses `/v1/images/edits`:
1. **Request Validation**:
   - Validates user ownership of `carProjectId`.
   - Validates image presence and MIME type (`image/png`, `image/jpeg`, `image/webp`) with maximum file size of 30MB.
   - Enforces positive credit balance.
2. **Enqueue (async path — production client)**:
   - `POST /api/tuning/generate` enqueues work and returns **HTTP 202** with `Processing` status after credit reservation and concurrent-job guard (one active Pending/Processing per user; stale jobs timed out).
   - `GenerationBackgroundService` drains an in-process `Channel` queue and calls OpenAI off the HTTP request thread.
   - Clients poll `GET /api/tuning/requests/{id}` until `Completed` / `Failed`.
3. **Multipart Request Construction** (worker):
   - `image`: Raw binary of original vehicle image.
   - `prompt`: Style + parts conditioned automotive edit instructions.
   - `model`: `OpenAIOptions.DefaultModel` (allowlisted GPT Image / DALL·E edit models).
   - `size`: Configured default (commonly `1024x1024`; not hard-coded exclusively).
   - Response decoded as image bytes (`b64_json` / binary depending on model path).
4. **Resilience & Refunds**:
   - OpenAI HTTP client timeout from `OpenAIOptions.TimeoutSeconds` (default 120s).
   - ASP.NET rate limiting returns HTTP 429 on abuse (`auth` / `generate` policies) — not an OpenAI exponential-backoff loop inside the client.
   - On AI failure / missing key / timeout: request → `Failed`, atomic `Refund` (exactly-once per `GenerationRequestId`).
5. **Persistence & thumbs**:
   - Media via `IMediaBlobStore`: default **Sql** (`VARBINARY(MAX)` + null blob keys) or **FileSystem** (`MediaStorage:RootPath`, keys on `CarProjects.OriginalImageBlobKey` / `GeneratedImages.BlobKey`).
   - Full: `GET /api/tuning/images/{id}`; list/grid: `.../thumb?size=` (SkiaSharp JPEG, max edge 64–512).
   - Project originals: `GET /api/carprojects/{id}/image` and `.../image/thumb`.

---

## 4. Monetization & Credit System

1. **Configurable Pricing (`CreditPricingOptions`)**:
   - Generation cost per render is configured in `appsettings.json` (`CreditPricing:GenerationCostCredits`).
   - Package pricing is configurable (`CreditPricing:Packages`) with tiered entries:
     * Starter Pack: 10 credits / $4.99
     * Tuner Pro (Popular): 30 credits / $9.99
     * Garage Master: 100 credits / $24.99
2. **Ledger & Audit Trail**:
   - Every balance mutation generates a permanent row in `dbo.CreditTransactions`.
   - Supported transaction types: `InitialGrant`, `Purchase`, `GenerationUsage`, `Refund`, `AdminAdjustment`.
3. **Idempotent Purchase Processing**:
   - Unique non-clustered index on `Purchases.IdempotencyKey` prevents duplicate credit delivery from repeated user clicks or duplicated store webhook notifications.
4. **Store Billing Separation & Production Security**:
   - The platform provides a production-grade double-entry ledger.
   - `AllowSimulatedPurchases` is strictly `false` by default in production; simulated purchases are gated to local development and test environments.
   - In production, real store billing (Google Play Billing / Apple App Store) requires server-to-server receipt verification; unverified client claims are rejected with an explicit operational error.
   - External transaction IDs (`ExternalTransactionId`) are deduplicated to protect against replay attacks.

---

## 5. Administration, Bootstrap & Analytics

Protected under `[Authorize(Roles = "Admin")]`:
- **Secure Initial Admin Bootstrap (`POST /api/auth/setup-admin`)**: Open only when no administrator account exists. Strict password rules; locks after first Admin.
- **Web Admin SPA**: Served at `http://<api-host>/admin/` (same origin as API). Login requires Admin role JWT; Overview analytics + Users (credits / enable-disable).
- **Analytics** `GET /api/admin/analytics`, **Users** `GET /api/admin/users`, **Credits** `POST /api/admin/users/{id}/credits`, **Status** `POST /api/admin/users/{id}/toggle-status`.

### Auth extras
- **Forgot / reset password**: `POST /api/auth/forgot-password`, `POST /api/auth/reset-password`. Token stored as SHA-256 hash on `Users` (see `database/05_password_reset.sql`). Development may return `developmentResetToken` (no SMTP yet).
- **Health**: `GET /api/health` reports process liveness plus DB connectivity and whether OpenAI API key is configured (does not call OpenAI).

---

## 6. Automated Testing Verification

`TuneAI.Backend.Tests` covers core business rules (50+ tests as of 2026-11; run `dotnet test` for current count):
- **`AuthServiceTests`**: Register/login/refresh/logout, admin bootstrap, **forgot/reset password**.
- **`ProjectServiceTests`**: Ownership, image validation.
- **`CreditServiceTests`**: Deduction/refund/idempotent purchase / simulated gating.
- **`TuningServiceTests`**: Sync generate (unit path), async enqueue, concurrent guard, favorites, image access.
- **`ImageThumbnailerTests`**: Thumb clamp + JPEG downscale.
- **`MediaBlobStoreTests`**: Sql inline + FileSystem put/get/delete.
- **`AdminServiceTests`**: Analytics, credit adjust, status toggle.
- **Flutter**: `widget_test`, model/unit tests under `tuneai-mobile/test/`.

---

## 7. Known production gaps (docs honesty)

Still incomplete for store launch: real **IAP receipt verification**, **FCM/APNs provider HTTP** (device tokens + stub sender are in place; `Push:Enabled` stays false until credentials), cloud **S3/Azure Blob** provider (FileSystem offload is ready via `MediaStorage:Provider`), live SMTP credentials (`Email:Enabled` + host — stub logs until then; Development still returns `developmentResetToken`), and iOS device QA on non-Windows hosts. Simulated purchases remain the local default.

### Content moderation
Local pre-flight checks run in `ContentModerationService` before credit deduction (`CONTENT_POLICY` / `PROMPT_TOO_LONG` → HTTP 422). OpenAI may still reject unsafe generations afterward with refund.
