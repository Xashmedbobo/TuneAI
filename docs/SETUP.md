# TuneAI Developer Setup Guide

This guide details how to configure, run, and test the TuneAI application stack.

## Prerequisites

- **Flutter SDK**: 3.24+ (Dart 3.5+)
- **.NET SDK**: 8.0 LTS (or 9.0)
- **Microsoft SQL Server**: LocalDB, SQL Express, or standard SQL Server
- **Git**: 2.40+

---

## 1. Database Setup

1. Open PowerShell or bash and navigate to `database/`:
   ```powershell
   cd database
   ```
2. Apply the schema, indexes, and optional seed data using `sqlcmd` or SQL Server Management Studio:
   ```powershell
   sqlcmd -S "(localdb)\mssqllocaldb" -d master -Q "IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'TuneAIDb') CREATE DATABASE TuneAIDb;"
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 01_schema.sql
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 02_indexes_and_constraints.sql
   sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 03_seed_data.sql
   ```

---

## 2. Backend API Setup (`TuneAI.Backend`)

1. Navigate to `TuneAI.Backend`:
   ```powershell
   cd TuneAI.Backend
   ```
2. Configure your local secrets (never commit keys to git):
   ```powershell
   dotnet user-secrets init
   dotnet user-secrets set "OpenAI:ApiKey" "your-actual-openai-api-key"
   dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=(localdb)\mssqllocaldb;Database=TuneAIDb;Trusted_Connection=True;TrustServerCertificate=True"
   ```
3. Build and run the API:
   ```powershell
   dotnet build
   dotnet run
   ```
4. Explore the interactive OpenAPI documentation:
   - Navigate to: `http://localhost:5000/swagger`

---

## 3. Flutter Mobile Setup (`tuneai-mobile`)

1. Navigate to `tuneai-mobile`:
   ```powershell
   cd tuneai-mobile
   ```
2. Verify Flutter dependencies and run static analysis:
   ```powershell
   flutter pub get
   dart analyze
   ```
3. Run automated tests:
   ```powershell
   flutter test
   ```
4. Run the mobile application:
   - For Chrome / Web:
     ```powershell
     flutter run -d chrome
     ```
   - For Android Emulator:
     ```powershell
     flutter run -d android
     ```
