# TuneAI Developer Setup & Operations Guide

This guide details how to configure, run, and test the complete TuneAI multi-platform application stack.

---

## Prerequisites

- **.NET SDK**: 8.0 LTS (or 9.0)
- **Flutter SDK**: 3.24+ (Dart 3.5+)
- **Android SDK**: Build tools 34+ (for Android builds)
- **Microsoft SQL Server**: LocalDB, SQL Express, or standard SQL Server 2019+
- **Git**: 2.40+

---

## 1. Database Setup

1. Open PowerShell and navigate to the `database/` directory:
   ```powershell
   cd database
   ```

2. Initialize the database, schema, indexes, and initial seed data:
   ```powershell
   # Create database if not exists
   sqlcmd -S "(localdb)\mssqllocaldb" -d master -Q "IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'TuneAIDb') CREATE DATABASE TuneAIDb;"

   # Run Schema DDL
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 01_schema.sql

   # Run Performance Indexes & Constraints
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 02_indexes_and_constraints.sql

   # Run Seed Data (Local Development ONLY - creates dev@tuneai.local)
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 03_seed_data.sql

   # Password-reset columns (safe if 01_schema already includes them)
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 05_password_reset.sql

   # Push device tokens table
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 06_push_devices.sql

   # Optional FileSystem/S3 media keys (safe if 01_schema already includes them)
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 07_media_blob_keys.sql
   ```

### Media storage
Default `MediaStorage:Provider` is **Sql** (images in `VARBINARY`). To store binaries on disk instead:

```json
"MediaStorage": {
  "Provider": "FileSystem",
  "RootPath": "App_Data/media"
}
```

Relative `RootPath` resolves under the API content root. Apply `07_media_blob_keys.sql` (or a fresh `01_schema.sql`) before switching.

### Initial Administrator Bootstrap
Production environments start with **zero** hardcoded administrative accounts. Configure `AdminSetup:SetupSecret` (user-secrets / environment / Key Vault) before calling bootstrap. In non-Development environments an empty SetupSecret disables the endpoint entirely.
```powershell
dotnet user-secrets set "AdminSetup:SetupSecret" "your-strong-one-time-bootstrap-secret"

curl -X POST "http://localhost:5000/api/auth/setup-admin" `
  -H "Content-Type: application/json" `
  -d '{"email": "admin@yourcompany.com", "password": "YourStrongPassword123!", "displayName": "System Admin", "setupSecret": "your-strong-one-time-bootstrap-secret"}'
```
> [!IMPORTANT]
> This endpoint is only active when zero administrators exist. Once the first administrator is created, this endpoint permanently locks to prevent unauthorized privilege escalation.

After creating an Admin, open the **web admin console** at `http://127.0.0.1:5000/admin/` (same host as the API). Sign in with the Admin email/password.

Optional additive indexes (purchase replay + refund dedupe), safe to re-run:
```powershell
sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 04_unique_purchase_and_refund_indexes.sql
```

Local Development Seed Account:
- **Local Dev Tuner**: `dev@tuneai.local` / `Admin123!` (Role **User** — garage/tuning QA only, not Admin)
- Without an OpenAI API key, Development uses a local mock image (`OpenAI:UseLocalMockWhenApiKeyMissing`) so generate/credit flows still work end-to-end.
- Password reset: mobile **Forgot password?** uses `/api/auth/forgot-password`; in Development the API returns `developmentResetToken` for local QA. Set `Email:Enabled` + SMTP fields to send real mail; otherwise delivery is logged only.

---

## 2b. IIS hosting (local Windows)

Prerequisites: IIS enabled + [ASP.NET Core Hosting Bundle](https://dotnet.microsoft.com/download/dotnet/8.0) (AspNetCoreModuleV2).

Publish and create/update the IIS site (run **elevated** PowerShell):

```powershell
cd D:\MYOFFICE\TuneAI
.\deploy-iis.ps1
```

Defaults:
- Site name: `TuneAI`
- Port: `8080`
- Physical path: `D:\MYOFFICE\TuneAI\publish\iis`
- SQL: `localhost\SQLEXPRESS01` / `TuneAIDb` (IIS does not use LocalDB — LocalDB is per-user)
- URL: `http://localhost:8080/swagger`
- Mobile API base: `http://127.0.0.1:8080/api`
- Login: `dev@tuneai.local` / `Admin123!`

## 2. Backend API Setup (`TuneAI.Backend`)

1. Navigate to the backend directory:
   ```powershell
   cd TuneAI.Backend
   ```

2. Configure developer secrets (never commit actual secrets):
   ```powershell
   dotnet user-secrets init
   dotnet user-secrets set "OpenAI:ApiKey" "sk-your-actual-openai-api-key"
   dotnet user-secrets set "Jwt:Secret" "TuneAI-Production-Grade-Super-Secret-Key-Must-Be-32-Bytes-Long"
   dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=(localdb)\mssqllocaldb;Database=TuneAIDb;Trusted_Connection=True;TrustServerCertificate=True"
   ```
   With `OpenAI:ApiKey` set, Development uses **real OpenAI** image generation (mock only applies when the key is missing).

### Production security (CORS / rate limit / JWT)
- **JWT**: `Jwt:Secret` is empty in base `appsettings.json`. Development falls back to `appsettings.Development.json`; Production **must** set `Jwt__Secret` (env) / user-secrets / Key Vault (≥32 chars). Startup refuses the committed Development default outside Development.
- **CORS**: Development allows any origin. Production uses `Cors:AllowedOrigins` only (empty = no browser cross-origin). Native mobile apps are unaffected.
- **Rate limiting**: Global IP limit plus named policies — `auth` (login/register/refresh) and `generate` (AI tuning). Tune via `RateLimiting` in appsettings. HTTP 429 on abuse.

3. Build and execute automated unit/integration tests:
   ```powershell
   cd ..
   dotnet test TuneAI.Backend.Tests/TuneAI.Backend.Tests.csproj
   ```

4. Run the API:
   ```powershell
   cd TuneAI.Backend
   dotnet run
   ```
   API Swagger: `http://localhost:5000/swagger` · Admin UI: `http://localhost:5000/admin/`  
   Generation is **async** (`202 Accepted`); the mobile app polls request status. Health: `GET /api/health`.

---

## 2c. Public web studio (`TuneAI.Website/`)

HTML/CSS/Bootstrap 5 + vanilla JS site with SEO marketing pages and authenticated Studio (garage, generate, credits). Deploy to Cloudflare Pages:

```powershell
cd TuneAI.Website
npx wrangler pages deploy . --project-name=tuneai-web --branch=master --commit-dirty=true
```

Live: `https://master.tuneai-web-6mf.pages.dev/` · Full guide: [`DEPLOY-GUIDE.md`](DEPLOY-GUIDE.md).  
Local API without the Pages proxy: uncomment `window.TUNEAI_API_BASE` in `TuneAI.Website/js/config.local.js`. Production prefers same-origin `/api` via `functions/api/[[path]].js` (proxies Azure ACI).

- Landing: `index.html` (+ `uz/` mirror)
- Studio: `TuneAI.Website/app/login.html` → garage / studio / history / credits

## 3. Flutter Mobile Setup (`TuneAI.Mobile`)

1. Navigate to the mobile project directory:
   ```powershell
   cd TuneAI.Mobile
   ```

2. Fetch dependencies and run static analysis:
   ```powershell
   flutter pub get
   dart analyze
   ```

3. Run the automated Flutter test suite:
   ```powershell
   flutter test
   ```

4. Run the app on target platform:
   - **Android Device / Emulator**:
     ```powershell
     flutter run -d android
     ```
   - **Chrome (Desktop Web)**:
     ```powershell
     flutter run -d chrome
     ```
   - **Windows Desktop**:
     ```powershell
     flutter run -d windows
     ```

---

## 4. Verification & Test Commands

| Component | Command | Expected Output |
| :--- | :--- | :--- |
| Backend Compilation | `dotnet build TuneAI.Backend/TuneAI.Backend.csproj` | Build succeeded (0 errors, 0 warnings) |
| Backend Test Suite | `dotnet test TuneAI.Backend.Tests/TuneAI.Backend.Tests.csproj` | 32 passed, 0 failed |
| Mobile Static Analysis | `dart analyze TuneAI.Mobile` | No issues found! |
| Mobile Test Suite | `cd TuneAI.Mobile; flutter test` | All tests passed! |

---

## 5. Troubleshooting & FAQ

### 1. Android cannot login/register (`Connection refused` / timeout)
Physical USB devices and emulators need the host API reachable from the phone:

1. Start the backend (`.\run-local.ps1` or `dotnet run --launch-profile http` in `TuneAI.Backend`).
2. Forward the port (script does this automatically):
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" reverse tcp:5000 tcp:5000
   ```
3. Use API base URL `http://127.0.0.1:5000/api` (Android default). Debug builds show a **Server connection** panel on the login screen with USB / emulator / LAN presets.
4. Emulator-only without reverse can still use `http://10.0.2.2:5000/api`. Wi‑Fi (no USB) needs your PC LAN IP, e.g. `http://192.168.0.24:5000/api`.

### 2. SQL Server LocalDB connection errors
- Verify that LocalDB instance is running: `sqllocaldb start mssqllocaldb`.
- If using SQL Server Developer or Express edition, update your connection string: `Server=localhost\SQLEXPRESS;Database=TuneAIDb;Trusted_Connection=True;TrustServerCertificate=True`.

### 3. OpenAI Image Generation returns `API_KEY_MISSING`
- Configure your OpenAI key locally via user-secrets:
  `dotnet user-secrets set "OpenAI:ApiKey" "sk-YOUR_KEY" --project TuneAI.Backend`.
- In the absence of an API key, the UI remains functional, returns a clear error message, and automatically refunds all credits.
