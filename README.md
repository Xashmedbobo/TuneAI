# TuneAI

> AI-Powered Car Tuning Studio

TuneAI is a next-generation automotive visual tuning platform consisting of a Flutter mobile application, an ASP.NET Core Web API backend, Microsoft SQL Server for relational and binary image persistence, and OpenAI Images API for rendering modified vehicle concepts.

## Repository Structure

```
TuneAI/
├── TuneAI.Mobile/         # Flutter cross-platform mobile app (Dart)
│   └── assets/examples/   # Sample car photos for AI demos (no camera needed)
├── TuneAI.Website/        # Public Bootstrap web studio + admin (SEO + Cloudflare Pages)
├── TuneAI.Backend/        # ASP.NET Core 8.0 Web API (C#)
│   └── Assets/Examples/   # Same samples + mock “tuned” image for local AI
├── TuneAI.Backend.Tests/  # Backend unit / integration tests
├── database/              # SQL Server DDL schemas, indexes, and seed scripts
├── docs/                  # System architecture, API, and setup documentation
└── tools/                 # Deploy helpers and smoke scripts
```

### Example images for AI

The mobile app ships with **18** sample cars under `TuneAI.Mobile/assets/examples/`,
including Uzbekistan favorites (**Gentra, Nexia, Nexia 3, Cobalt, Matiz, Damas, Malibu, Tracker**)
plus sedan/coupe/hatch/SUV/muscle/sport/cabrio/pickup/limo/EV.
Open a project → choose photo → tap an **Example photo** → upload, then run tuning.
Without an OpenAI key, Development serves `TuneAI.Backend/Assets/Examples/mock_generated.jpg`.

## Quick Start

### 1. Backend (`TuneAI.Backend`)
```bash
cd TuneAI.Backend
dotnet restore
dotnet build
dotnet run
```
- Swagger: `http://localhost:5000/swagger`
- Admin web: `http://localhost:5000/admin/` (Admin role JWT)
- Health: `GET /api/health`

### 2. Mobile App (`TuneAI.Mobile`)
```bash
cd TuneAI.Mobile
flutter pub get
flutter run
```

### 3. Database (`database`)
Apply `01_schema.sql`, `02_indexes_and_constraints.sql`, optional `03_seed_data.sql` (dev only), `04_unique_purchase_and_refund_indexes.sql`, `05_password_reset.sql`, `06_push_devices.sql`, and `07_media_blob_keys.sql` for existing DBs. Media defaults to SQL `VARBINARY`; set `MediaStorage:Provider` to `FileSystem` to offload binaries to disk.

Refer to [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/SETUP.md`](docs/SETUP.md) for current architecture (async generate, thumbs, admin SPA, password reset).
