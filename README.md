# TuneAI

> AI-Powered Car Tuning Studio

TuneAI is a next-generation automotive visual tuning platform consisting of a Flutter mobile application, an ASP.NET Core Web API backend, Microsoft SQL Server for relational and binary image persistence, and OpenAI Images API for rendering modified vehicle concepts.

## Repository Structure

```
TuneAI/
├── tuneai-mobile/         # Flutter cross-platform mobile app (Dart)
├── TuneAI.Backend/        # ASP.NET Core 8.0 Web API (C#)
├── database/              # SQL Server DDL schemas, indexes, and seed scripts
└── docs/                  # System architecture, API, and setup documentation
```

## Quick Start

### 1. Backend (`TuneAI.Backend`)
```bash
cd TuneAI.Backend
dotnet restore
dotnet build
dotnet run
```
Swagger UI will be available at `http://localhost:5000/swagger`.

### 2. Mobile App (`tuneai-mobile`)
```bash
cd tuneai-mobile
flutter pub get
flutter run
```

### 3. Database (`database`)
Apply `database/01_schema.sql` and `database/02_indexes_and_constraints.sql` to your Microsoft SQL Server instance.

Refer to [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/SETUP.md`](docs/SETUP.md) for full architectural guidelines.
