-- ============================================================================
-- TuneAI Database Optimization: Indexes and Constraints
-- Target: Microsoft SQL Server
-- Description: Non-clustered indexes and performance tuning for TuneAI.
-- NOTE: In GeneratedImages and CarProjects, large VARBINARY(MAX) columns
--       are kept out of non-clustered indexes to optimize metadata scans.
-- ============================================================================

-- Required for filtered indexes (e.g. IX_Users_RefreshToken). sqlcmd defaults can leave this OFF.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- Index on Users by Email
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Users_Email' AND object_id = OBJECT_ID(N'dbo.Users'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Users_Email
    ON dbo.Users (Email ASC)
    INCLUDE (Role, AvailableCredits, IsActive);
END
GO

-- Index on Users by RefreshToken
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Users_RefreshToken' AND object_id = OBJECT_ID(N'dbo.Users'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Users_RefreshToken
    ON dbo.Users (RefreshToken ASC)
    WHERE RefreshToken IS NOT NULL;
END
GO

-- Index on CarProjects for listing user projects ordered by update time
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CarProjects_UserId_UpdatedAtUtc' AND object_id = OBJECT_ID(N'dbo.CarProjects'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_CarProjects_UserId_UpdatedAtUtc
    ON dbo.CarProjects (UserId ASC, UpdatedAtUtc DESC)
    INCLUDE (Title, Make, Model, Year, OriginalImageContentType, OriginalImageSizeBytes, IsArchived);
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

-- Index on Purchases for user purchase history & idempotency verification
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Purchases_UserId_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.Purchases'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Purchases_UserId_CreatedAtUtc
    ON dbo.Purchases (UserId ASC, CreatedAtUtc DESC)
    INCLUDE (PackageId, CreditsAdded, PricePaid, Currency, PaymentProvider, Status);
END
GO

-- Prevent concurrent replay of the same store receipt / external transaction id
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_Purchases_Provider_ExternalTxn' AND object_id = OBJECT_ID(N'dbo.Purchases'))
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX UQ_Purchases_Provider_ExternalTxn
    ON dbo.Purchases (PaymentProvider ASC, ExternalTransactionId ASC)
    WHERE ExternalTransactionId IS NOT NULL;
END
GO

-- Prevent duplicate refunds for the same generation request
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_CreditTransactions_Refund_GenerationRequestId' AND object_id = OBJECT_ID(N'dbo.CreditTransactions'))
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX UQ_CreditTransactions_Refund_GenerationRequestId
    ON dbo.CreditTransactions (GenerationRequestId ASC)
    WHERE GenerationRequestId IS NOT NULL AND TransactionType = N'Refund';
END
GO

-- Index on Notifications for user unread count and notification listing
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Notifications_UserId_IsRead_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.Notifications'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_Notifications_UserId_IsRead_CreatedAtUtc
    ON dbo.Notifications (UserId ASC, IsRead ASC, CreatedAtUtc DESC)
    INCLUDE (Title, Message, Type);
END
GO

-- Index on AuditLogs for administrative queries and security audits
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_AuditLogs_CreatedAtUtc' AND object_id = OBJECT_ID(N'dbo.AuditLogs'))
BEGIN
    CREATE NONCLUSTERED INDEX IX_AuditLogs_CreatedAtUtc
    ON dbo.AuditLogs (CreatedAtUtc DESC)
    INCLUDE (UserId, Action, EntityName, EntityId);
END
GO
