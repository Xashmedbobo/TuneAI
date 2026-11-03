# TuneAI Database Configuration & Schema

This directory contains the Microsoft SQL Server database schema, indexing strategy, and seed scripts for the TuneAI system.

## Schema Overview

The database is designed with high data integrity, strict referential relationships, and optimized binary storage for car images.

### Tables
1. **`dbo.Users`**: Manages user accounts, active statuses, and available credit balances (`CHECK (AvailableCredits >= 0)`).
2. **`dbo.CarProjects`**: Represents a user's automotive project (Make, Model, Year) and stores original vehicle source photos as `VARBINARY(MAX)`.
3. **`dbo.GenerationRequests`**: Tracks each AI tuning generation lifecycle (`Pending`, `Processing`, `Completed`, `Failed`, `Cancelled`), prompt parameters, OpenAI request IDs, and error logging.
4. **`dbo.GeneratedImages`**: Stores the AI-generated results directly as binary payloads (`VARBINARY(MAX)`) alongside dimensional and mime metadata (`ContentType`, `SizeBytes`, `Width`, `Height`, `RevisedPrompt`).
5. **`dbo.CreditTransactions`**: An immutable double-entry ledger tracking all credit additions, usage, refunds, and adjustments.

## Applying the Schema

Run the scripts against Microsoft SQL Server in the following sequence:

```bash
# Create database (LocalDB example)
sqlcmd -S "(localdb)\mssqllocaldb" -d master -Q "IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'TuneAIDb') CREATE DATABASE TuneAIDb;"

# 1. Base tables, primary keys, and foreign keys
sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 01_schema.sql

# 2. Performance indexes and constraints
sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 02_indexes_and_constraints.sql

# 3. Optional sample test data (LOCAL DEVELOPMENT ONLY)
sqlcmd -S "(localdb)\mssqllocaldb" -d TuneAIDb -i 03_seed_data.sql

# 4. Replace 1x1 GIF placeholders with real example car JPEGs
powershell -ExecutionPolicy Bypass -File .\seed_example_images.ps1
```

Example images live in `TuneAI.Backend/Assets/Examples/` and `tuneai-mobile/assets/examples/` (sedan, coupe, hatchback, SUV, muscle + tuned mock).

### SQL Server cascade-path note

`CreditTransactions` references `GenerationRequests` and `Purchases` with `ON DELETE NO ACTION` (not `SET NULL` / `CASCADE`). SQL Server rejects multiple cascade paths from `Users` through those tables into the credit ledger. Application services manage ledger rows explicitly.

## Binary Storage Architecture Note
Image binary data (`VARBINARY(MAX)`) is stored directly in SQL Server tables (`CarProjects.OriginalImageData` and `GeneratedImages.ImageData`). In production with large datasets, SQL Server FILESTREAM or an external BLOB tiered strategy can be enabled without breaking the logical schema.
