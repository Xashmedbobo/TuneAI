-- ============================================================================
-- TuneAI Database Optimization: Indexes and Constraints
-- Target: Microsoft SQL Server
-- Description: Non-clustered indexes and performance tuning for TuneAI.
-- NOTE: In GeneratedImages and CarProjects, large VARBINARY(MAX) columns
--       are kept out of non-clustered indexes to optimize metadata scans.
-- ============================================================================

-- Index on CarProjects for listing user projects ordered by update time
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CarProjects_UserId_UpdatedAtUtc' AND object_id = OBJECT_ID(N'dbo.CarProjects'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_CarProjects_UserId_UpdatedAtUtc
    ON dbo.CarProjects (UserId ASC, UpdatedAtUtc DESC)
    INCLUDE (Title, Make, Model, Year, OriginalImageContentType, OriginalImageSizeBytes);
END
GO

-- Index on GenerationRequests for polling status and project history
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_GenerationRequests_CarProjectId_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.GenerationRequests'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_GenerationRequests_CarProjectId_CreatedAtUtc
    ON dbo.GenerationRequests (CarProjectId ASC, CreatedAtUtc DESC)
    INCLUDE (UserId, Status, OpenAiModel, CreditsCost);
END
GO

-- Index on GenerationRequests for querying pending jobs or user requests
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_GenerationRequests_UserId_Status' AND object_id = OBJECT_ID(N'dbo.GenerationRequests'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_GenerationRequests_UserId_Status
    ON dbo.GenerationRequests (UserId ASC, Status ASC)
    INCLUDE (CreatedAtUtc);
END
GO

-- Index on GeneratedImages metadata without loading the large binary column
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_GeneratedImages_CarProjectId_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.GeneratedImages'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_GeneratedImages_CarProjectId_CreatedAtUtc
    ON dbo.GeneratedImages (CarProjectId ASC, CreatedAtUtc DESC)
    INCLUDE (GenerationRequestId, ContentType, SizeBytes, Width, Height, IsFavorite);
END
GO

-- Index on GeneratedImages by GenerationRequestId
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_GeneratedImages_GenerationRequestId' AND object_id = OBJECT_ID(N'dbo.GeneratedImages'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_GeneratedImages_GenerationRequestId
    ON dbo.GeneratedImages (GenerationRequestId ASC)
    INCLUDE (CarProjectId, ContentType, SizeBytes, IsFavorite, CreatedAtUtc);
END
GO

-- Index on CreditTransactions by UserId for transaction ledger and balance audit
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CreditTransactions_UserId_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.CreditTransactions'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_CreditTransactions_UserId_CreatedAtUtc
    ON dbo.CreditTransactions (UserId ASC, CreatedAtUtc DESC)
    INCLUDE (Amount, TransactionType, GenerationRequestId, Description);
END
GO
