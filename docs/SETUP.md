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

   # Run Seed Data (Default Admin, Demo Users, Credit Packages, Initial Projects)
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 03_seed_data.sql
   ```

Default Seed Accounts:
- **Admin**: `admin@tuneai.com` / `AdminSecretPass123!` (Role: `Admin`, Credits: 500)
- **Member**: `user@tuneai.com` / `UserSecretPass123!` (Role: `Member`, Credits: 50)

---

## 2. Backend API Setup (`TuneAI.Backend`)

1. Navigate to the backend directory:
   ```powershell
   cd TuneAI.Backend
   ```

2. Configure developer secrets (never commit actual secrets):
   ```powershell
   dotnet user-secrets init
   dotnet user-secrets set "OpenAI:ApiKey" "sk-your-actual-openai-api-key"
   dotnet user-secrets set "Jwt:SecretKey" "TuneAI-Production-Grade-Super-Secret-Key-Must-Be-32-Bytes-Long"
   dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=(localdb)\mssqllocaldb;Database=TuneAIDb;Trusted_Connection=True;TrustServerCertificate=True"
   ```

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
   API Swagger endpoint: `http://localhost:5000/swagger`

---

## 3. Flutter Mobile Setup (`tuneai-mobile`)

1. Navigate to the mobile project directory:
   ```powershell
   cd tuneai-mobile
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
| Backend Compilation | `dotnet build TuneAI.Backend` | Build succeeded (0 errors, 0 warnings) |
| Backend Test Suite | `dotnet test TuneAI.Backend.Tests` | 14 passed, 0 failed |
| Mobile Static Analysis | `cd tuneai-mobile; dart analyze` | No issues found! |
| Mobile Test Suite | `cd tuneai-mobile; flutter test` | All tests passed! |
