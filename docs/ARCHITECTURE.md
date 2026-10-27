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
|  - State Management: Provider Pattern (Auth, Garage, Tuning, Credits)    |
|  - Dynamic Base URL switching with local persistence in AuthStorage     |
|  - Native image byte downloading & local caching                        |
+------------------------------------+------------------------------------+
                                     | HTTPS (REST / JSON & Binary Streams)
                                     v
+-------------------------------------------------------------------------+
|                       ASP.NET Core 8.0 Web API                          |
|  - JWT Bearer Authentication & Role-Based Access Control (RBAC)         |
|  - Global Exception Handling, Model Validation & Request Auditing       |
|  - Atomic Credit Deduction & Automatic Failure Refund Engine            |
|  - Configurable Pricing Options (CreditPricingOptions) via Settings     |
|  - OpenAI Image-to-Image Multipart/Form-Data Orchestrator (b64_json)   |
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
The Flutter client delivers an automotive-grade dark-themed UI adhering to reactive architectural principles. All 22 screens are fully implemented and connected to backend contracts:

| # | Screen File | Status | Verification & Functional Path |
| :--- | :--- | :--- | :--- |
| 1 | `splash_screen.dart` | **Fully Implemented** | Cold-boot branding, token verification via `AuthStorage`, intelligent route dispatch. |
| 2 | `onboarding_screen.dart` | **Fully Implemented** | 3-step feature walkthrough, marks onboarding completed in `AuthStorage`, routes to auth. |
| 3 | `auth_screen.dart` | **Fully Implemented** | Dual-mode login/registration, BCrypt backend verification, JWT + Refresh token acquisition. |
| 4 | `home_screen.dart` | **Fully Implemented** | Studio quick-launcher, live credit pill, active vehicle list, bottom navigation. |
| 5 | `tuning_studio_screen.dart` | **Fully Implemented** | Studio workflow connecting car photo preview, style selection, aero parts toggles, and prompt. |
| 6 | `image_picker_screen.dart` | **Fully Implemented** | Camera capture and gallery selection, pre-flight 30MB check, multipart upload to API. |
| 7 | `style_selection_screen.dart` | **Fully Implemented** | Visual selection across 10 specialized automotive tuning presets. |
| 8 | `tuning_options_screen.dart` | **Fully Implemented** | Granular aero component toggles (widebody, GT wing, diffusers, custom wheels, exhaust). |
| 9 | `prompt_input_screen.dart` | **Fully Implemented** | Text input with quick automotive descriptor chips, updates `TuningProvider`. |
| 10 | `generation_progress_screen.dart` | **Fully Implemented** | Stepper progress, real-time backend API invocation, server credit synchronization. |
| 11 | `generated_result_screen.dart` | **Fully Implemented** | High-definition display of generated output, favorite toggling, navigation to compare/share. |
| 12 | `before_after_screen.dart` | **Fully Implemented** | Interactive split comparison between original stock photo and AI concept rendering. |
| 13 | `save_share_screen.dart` | **Fully Implemented** | Real image binary download via `ApiService.downloadImageBytes`, size reporting, URL copying. |
| 14 | `garage_screen.dart` | **Fully Implemented** | User vehicle portfolio, active vs archived filter, add vehicle modal, project deletion. |
| 15 | `project_detail_screen.dart` | **Fully Implemented** | Vehicle specifications, photo upload trigger, edit name/make/model/year/notes, delete vehicle. |
| 16 | `generation_history_screen.dart` | **Fully Implemented** | Paginated timeline of historical prompts, styles, costs, and statuses (`GET /api/tuning/history`). |
| 17 | `credit_history_screen.dart` | **Fully Implemented** | Real double-entry audit ledger displaying deposits, debits, and automatic failure refunds. |
| 18 | `purchase_credits_screen.dart` | **Fully Implemented** | Tiered credit package store, provider selection, idempotent purchase processing. |
| 19 | `profile_screen.dart` | **Fully Implemented** | User stats (credits, cars), edit display name and password (`PUT /api/auth/profile`), delete account. |
| 20 | `settings_screen.dart` | **Fully Implemented** | Backend API URL configuration, health testing, URL saving to `AuthStorage`, cache clearing. |
| 21 | `help_support_screen.dart` | **Fully Implemented** | Automotive tuning FAQ accordion, refund explanation, customer support contact sheet. |
| 22 | `legal_terms_screen.dart` | **Fully Implemented** | Privacy policy, terms of service, AI image copyright, and account deletion disclosures. |

---

## 3. Real AI Image Generation: Image-to-Image Workflow

Modern OpenAI image-to-image editing uses `/v1/images/edits`:
1. **Request Validation**:
   - Validates user ownership of `carProjectId`.
   - Validates image presence and MIME type (`image/png`, `image/jpeg`, `image/webp`) with maximum file size of 30MB.
   - Enforces positive credit balance.
2. **Atomic Credit Reservation**:
   - Atomically deducts configured generation cost (default: 1 credit) from user balance before external API execution.
3. **Multipart Request Construction**:
   - `image`: Raw binary byte content of original vehicle image.
   - `prompt`: Automotive engineering instructions retaining vehicle geometry, stance, lighting, and camera perspective while applying selected aero parts and style.
   - `model`: Configured via `OpenAIOptions.DefaultModel` (`gpt-image-2.5-sunburst` or `gpt-image-2`).
   - `size`: Output resolution (`1024x1024`).
   - `response_format`: Explicitly set to `b64_json` for direct payload decoding, eliminating temporary URL expiration issues.
4. **Resilience & Transactional Refund Guarantees**:
   - Timeouts configured at 120 seconds.
   - Exponential backoff for HTTP 429 rate limit triggers.
   - **Automatic Credit Refund**: If OpenAI returns an error, safety policy violation, or timeout, the request is marked `Failed` and an atomic `Refund` transaction is issued immediately to restore user credits. Duplicate refunds are strictly prevented by database checks on `GenerationRequestId`.
5. **Persistence**:
   - Decoded output image binary is stored in `dbo.GeneratedImages` as `VARBINARY(MAX)`.
   - Streaming endpoints (`GET /api/tuning/images/{id}`) return binary data with HTTP caching headers.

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
- **Secure Initial Admin Bootstrap (`POST /api/auth/setup-admin`)**: Open only when no administrator account exists in the database. Allows initial deployment setup with strict 10+ character password validation and BCrypt hashing; locks immediately upon creation to prevent privilege escalation.
- **Analytics Endpoint (`GET /api/admin/analytics`)**: Aggregates total users, active users, total car projects, total generation requests, success/failure counts, total credits issued/consumed, total revenue, and top 10 popular tuning styles.
- **User Management (`GET /api/admin/users`)**: Paginated user directory with project counts and generation stats.
- **Credit Adjustment (`POST /api/admin/users/{id}/credits`)**: Manual administrative balance adjustment with required audit reason and automatic `AuditLog` persistence.
- **Status Toggle (`POST /api/admin/users/{id}/toggle-status`)**: Suspends or reactivates user accounts with administrative audit logging.

---

## 6. Automated Testing Verification

The test suite in `TuneAI.Backend.Tests` covers all critical business rules (32 passing tests):
- **`AuthServiceTests` (8 tests)**: Registration, BCrypt password hashing, duplicate email rejection, login verification, token generation, refresh token rotation, logout and refresh token invalidation, initial secure admin bootstrap, weak password rejection, and subsequent bootstrap lockdown.
- **`ProjectServiceTests` (5 tests)**: User ownership enforcement, cross-user access rejection, cross-user original image access rejection, file size validation (>30MB rejection), mime-type validation.
- **`CreditServiceTests` (8 tests)**: Atomic deductions, insufficient balance rejection, duplicate refund prevention (exactly-once), idempotent purchase processing, rejection of simulated purchases in production, rejection of unverified store claims in production, prevention of external transaction ID replay attacks, configurable package retrieval.
- **`TuningServiceTests` (7 tests)**: End-to-end generation success with image persistence, cross-user generated image access rejection, missing OpenAI API key handling with refund, AI failure simulation with automated credit refund, OpenAI timeout handling with 'TIMEOUT' status and automatic refund, rejection of unsupported AI models before credit deduction, custom pricing configuration verification.
- **`AdminServiceTests` (4 tests)**: Analytics aggregation, admin credit adjustments with audit logs, user suspension/reactivation toggling, non-existent user handling.
- **`tuneai-mobile/test/widget_test.dart`**: Mobile client cold-boot branding and splash lifecycle verification.
