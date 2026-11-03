-- ============================================================================
-- TuneAI Complete Database Schema
-- Target: Microsoft SQL Server (2019 / 2022 / Azure SQL Database)
-- Description: Complete production schema proposal for:
--              - Users & Authentication / RBAC (Roles)
--              - CarProjects & Vehicle Image Storage (VARBINARY(MAX))
--              - GenerationRequests (Image-to-Image / Tuning lifecycle)
--              - GeneratedImages (AI outputs as VARBINARY(MAX))
--              - CreditTransactions (Double-entry credit ledger)
--              - Purchases (In-App purchases & monetization ledger)
--              - Notifications (In-app notifications)
--              - AuditLogs (Security & Administrative operation trail)
-- ============================================================================

-- 1. Users Table
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_Users_Id DEFAULT NEWSEQUENTIALID(),
        Email NVARCHAR(256) NOT NULL,
        DisplayName NVARCHAR(100) NOT NULL,
        PasswordHash NVARCHAR(256) NOT NULL,
        Role NVARCHAR(50) NOT NULL CONSTRAINT DF_Users_Role DEFAULT 'User', -- 'User', 'Admin'
        AvailableCredits INT NOT NULL CONSTRAINT DF_Users_AvailableCredits DEFAULT 10, -- 10 initial trial credits
        IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT 1,
        RefreshToken NVARCHAR(256) NULL,
        RefreshTokenExpiryUtc DATETIME2(7) NULL,
        PasswordResetTokenHash NVARCHAR(128) NULL,
        PasswordResetTokenExpiryUtc DATETIME2(7) NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Users_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        UpdatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Users_UpdatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_Users PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT UQ_Users_Email UNIQUE NONCLUSTERED (Email ASC),
        CONSTRAINT CK_Users_Role CHECK (Role IN ('User', 'Admin')),
        CONSTRAINT CK_Users_AvailableCredits CHECK (AvailableCredits >= 0)
    );
END
GO

-- 2. CarProjects Table (Garage)
IF OBJECT_ID(N'dbo.CarProjects', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CarProjects (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CarProjects_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Title NVARCHAR(150) NOT NULL,
        Make NVARCHAR(100) NOT NULL,
        Model NVARCHAR(100) NOT NULL,
        Year INT NULL,
        OriginalImageData VARBINARY(MAX) NULL, -- High-res vehicle image in SQL Server (Sql provider)
        OriginalImageBlobKey NVARCHAR(512) NULL, -- External key when MediaStorage Provider = FileSystem/S3
        OriginalImageContentType NVARCHAR(100) NULL,
        OriginalImageSizeBytes BIGINT NULL,
        Notes NVARCHAR(MAX) NULL,
        IsArchived BIT NOT NULL CONSTRAINT DF_CarProjects_IsArchived DEFAULT 0,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_CarProjects_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        UpdatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_CarProjects_UpdatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_CarProjects PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_CarProjects_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        CONSTRAINT CK_CarProjects_Year CHECK (Year IS NULL OR (Year >= 1900 AND Year <= 2100))
    );
END
GO

-- 3. GenerationRequests Table
IF OBJECT_ID(N'dbo.GenerationRequests', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GenerationRequests (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_GenerationRequests_Id DEFAULT NEWSEQUENTIALID(),
        CarProjectId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Prompt NVARCHAR(2000) NOT NULL,
        Style NVARCHAR(100) NOT NULL,
        TargetParts NVARCHAR(500) NULL,
        Resolution NVARCHAR(20) NOT NULL CONSTRAINT DF_GenerationRequests_Resolution DEFAULT '1024x1024',
        RequestMode NVARCHAR(50) NOT NULL CONSTRAINT DF_GenerationRequests_RequestMode DEFAULT 'ImageToImageEdit', -- 'ImageToImageEdit', 'TextToImagePrompt'
        Status NVARCHAR(50) NOT NULL CONSTRAINT DF_GenerationRequests_Status DEFAULT 'Pending',
        OpenAiModel NVARCHAR(50) NOT NULL CONSTRAINT DF_GenerationRequests_OpenAiModel DEFAULT 'gpt-image-2.5-sunburst',
        OpenAiRequestId NVARCHAR(100) NULL,
        ErrorCode NVARCHAR(100) NULL,
        ErrorMessage NVARCHAR(MAX) NULL,
        CreditsCost INT NOT NULL CONSTRAINT DF_GenerationRequests_CreditsCost DEFAULT 1,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_GenerationRequests_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        CompletedAtUtc DATETIME2(7) NULL,

        CONSTRAINT PK_GenerationRequests PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_GenerationRequests_CarProjects FOREIGN KEY (CarProjectId) REFERENCES dbo.CarProjects(Id) ON DELETE CASCADE,
        CONSTRAINT FK_GenerationRequests_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE NO ACTION,
        CONSTRAINT CK_GenerationRequests_Status CHECK (Status IN ('Pending', 'Processing', 'Completed', 'Failed', 'Cancelled')),
        CONSTRAINT CK_GenerationRequests_RequestMode CHECK (RequestMode IN ('ImageToImageEdit', 'TextToImagePrompt')),
        CONSTRAINT CK_GenerationRequests_CreditsCost CHECK (CreditsCost >= 0)
    );
END
GO

-- 4. GeneratedImages Table (Image storage in SQL Server via VARBINARY(MAX))
IF OBJECT_ID(N'dbo.GeneratedImages', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GeneratedImages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_GeneratedImages_Id DEFAULT NEWSEQUENTIALID(),
        GenerationRequestId UNIQUEIDENTIFIER NOT NULL,
        CarProjectId UNIQUEIDENTIFIER NOT NULL,
        ImageData VARBINARY(MAX) NOT NULL, -- Inline payload (Sql provider); empty when BlobKey set
        BlobKey NVARCHAR(512) NULL, -- External key when MediaStorage Provider = FileSystem/S3
        ContentType NVARCHAR(100) NOT NULL CONSTRAINT DF_GeneratedImages_ContentType DEFAULT 'image/png',
        SizeBytes BIGINT NOT NULL,
        Width INT NOT NULL CONSTRAINT DF_GeneratedImages_Width DEFAULT 1024,
        Height INT NOT NULL CONSTRAINT DF_GeneratedImages_Height DEFAULT 1024,
        RevisedPrompt NVARCHAR(MAX) NULL,
        IsFavorite BIT NOT NULL CONSTRAINT DF_GeneratedImages_IsFavorite DEFAULT 0,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_GeneratedImages_CreatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_GeneratedImages PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_GeneratedImages_GenerationRequests FOREIGN KEY (GenerationRequestId) REFERENCES dbo.GenerationRequests(Id) ON DELETE CASCADE,
        CONSTRAINT FK_GeneratedImages_CarProjects FOREIGN KEY (CarProjectId) REFERENCES dbo.CarProjects(Id) ON DELETE NO ACTION,
        CONSTRAINT CK_GeneratedImages_SizeBytes CHECK (SizeBytes > 0)
    );
END
GO

-- 5. CreditTransactions Table (Double-entry credit audit ledger)
IF OBJECT_ID(N'dbo.CreditTransactions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CreditTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CreditTransactions_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Amount INT NOT NULL, -- positive for credit, negative for debit
        TransactionType NVARCHAR(50) NOT NULL,
        GenerationRequestId UNIQUEIDENTIFIER NULL,
        PurchaseId UNIQUEIDENTIFIER NULL,
        Description NVARCHAR(255) NOT NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_CreditTransactions_CreatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_CreditTransactions PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_CreditTransactions_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        -- NO ACTION (not SET NULL): SQL Server rejects multiple cascade paths
        -- Users -> CreditTransactions AND Users -> CarProjects -> GenerationRequests -> CreditTransactions
        CONSTRAINT FK_CreditTransactions_GenerationRequests FOREIGN KEY (GenerationRequestId) REFERENCES dbo.GenerationRequests(Id) ON DELETE NO ACTION,
        CONSTRAINT CK_CreditTransactions_Type CHECK (TransactionType IN ('InitialGrant', 'Purchase', 'GenerationUsage', 'Refund', 'AdminAdjustment'))
    );
END
GO

-- 6. Purchases Table (Idempotent Monetization & Store Billing Records)
IF OBJECT_ID(N'dbo.Purchases', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Purchases (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_Purchases_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        PackageId NVARCHAR(50) NOT NULL, -- 'pack_starter', 'pack_tuner_pro', 'pack_garage_master'
        CreditsAdded INT NOT NULL,
        PricePaid DECIMAL(18,2) NOT NULL,
        Currency NVARCHAR(10) NOT NULL CONSTRAINT DF_Purchases_Currency DEFAULT 'USD',
        PaymentProvider NVARCHAR(50) NOT NULL, -- 'AppleInAppPurchase', 'GooglePlayBilling', 'Stripe', 'Simulated'
        ExternalTransactionId NVARCHAR(200) NULL,
        Status NVARCHAR(50) NOT NULL CONSTRAINT DF_Purchases_Status DEFAULT 'Completed', -- 'Pending', 'Completed', 'Failed', 'Refunded'
        IdempotencyKey NVARCHAR(100) NOT NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Purchases_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        CompletedAtUtc DATETIME2(7) NULL,

        CONSTRAINT PK_Purchases PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_Purchases_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        CONSTRAINT UQ_Purchases_IdempotencyKey UNIQUE NONCLUSTERED (IdempotencyKey ASC),
        CONSTRAINT CK_Purchases_Status CHECK (Status IN ('Pending', 'Completed', 'Failed', 'Refunded')),
        CONSTRAINT CK_Purchases_CreditsAdded CHECK (CreditsAdded > 0)
    );
END
GO

-- CreditTransactions.PurchaseId FK must be added after Purchases exists.
-- NO ACTION avoids the multiple-cascade-path conflict with Users -> Purchases / Users -> CreditTransactions.
IF OBJECT_ID(N'dbo.CreditTransactions', N'U') IS NOT NULL
   AND OBJECT_ID(N'dbo.Purchases', N'U') IS NOT NULL
   AND NOT EXISTS (
       SELECT 1 FROM sys.foreign_keys
       WHERE name = N'FK_CreditTransactions_Purchases'
         AND parent_object_id = OBJECT_ID(N'dbo.CreditTransactions')
   )
BEGIN
    ALTER TABLE dbo.CreditTransactions
    ADD CONSTRAINT FK_CreditTransactions_Purchases
        FOREIGN KEY (PurchaseId) REFERENCES dbo.Purchases(Id) ON DELETE NO ACTION;
END
GO

-- 7. Notifications Table (In-app notifications for users)
IF OBJECT_ID(N'dbo.Notifications', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Notifications (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_Notifications_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Title NVARCHAR(200) NOT NULL,
        Message NVARCHAR(1000) NOT NULL,
        Type NVARCHAR(50) NOT NULL CONSTRAINT DF_Notifications_Type DEFAULT 'SystemNotice', -- 'GenerationCompleted', 'CreditPurchased', 'SystemNotice', 'SecurityAlert'
        IsRead BIT NOT NULL CONSTRAINT DF_Notifications_IsRead DEFAULT 0,
        MetadataJson NVARCHAR(MAX) NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Notifications_CreatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_Notifications PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_Notifications_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        CONSTRAINT CK_Notifications_Type CHECK (Type IN ('GenerationCompleted', 'CreditPurchased', 'SystemNotice', 'SecurityAlert'))
    );
END
GO

-- 8. PushDevices (FCM / APNs tokens)
IF OBJECT_ID(N'dbo.PushDevices', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PushDevices (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_PushDevices_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        DeviceToken NVARCHAR(512) NOT NULL,
        Platform NVARCHAR(20) NOT NULL CONSTRAINT DF_PushDevices_Platform DEFAULT N'unknown',
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_PushDevices_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        LastSeenAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_PushDevices_LastSeenAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_PushDevices PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_PushDevices_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        CONSTRAINT UQ_PushDevices_DeviceToken UNIQUE NONCLUSTERED (DeviceToken ASC)
    );
    CREATE NONCLUSTERED INDEX IX_PushDevices_UserId ON dbo.PushDevices (UserId ASC);
END
GO

-- 9. AuditLogs Table (Administrative & Security Operation Trail)
IF OBJECT_ID(N'dbo.AuditLogs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditLogs (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_AuditLogs_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NULL,
        Action NVARCHAR(100) NOT NULL,
        EntityName NVARCHAR(100) NOT NULL,
        EntityId NVARCHAR(100) NULL,
        DetailsJson NVARCHAR(MAX) NULL,
        IpAddress NVARCHAR(50) NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_AuditLogs_CreatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_AuditLogs PRIMARY KEY CLUSTERED (Id ASC)
    );
END
GO
