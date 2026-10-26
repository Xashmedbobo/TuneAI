-- ============================================================================
-- TuneAI Database Schema
-- Target: Microsoft SQL Server (2019 / 2022 / Azure SQL Database)
-- Description: Core schema proposal for Users, CarProjects, GenerationRequests,
--              GeneratedImages, and CreditTransactions.
-- ============================================================================

-- Ensure database exists (optional execution context)
-- CREATE DATABASE TuneAIDb;
-- GO
-- USE TuneAIDb;
-- GO

-- 1. Users Table
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_Users_Id DEFAULT NEWSEQUENTIALID(),
        Email NVARCHAR(256) NOT NULL,
        DisplayName NVARCHAR(100) NOT NULL,
        PasswordHash NVARCHAR(256) NULL,
        AvailableCredits INT NOT NULL CONSTRAINT DF_Users_AvailableCredits DEFAULT 0,
        IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT 1,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Users_CreatedAtUtc DEFAULT SYSUTCDATETIME(),
        UpdatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_Users_UpdatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_Users PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT UQ_Users_Email UNIQUE NONCLUSTERED (Email ASC),
        CONSTRAINT CK_Users_AvailableCredits CHECK (AvailableCredits >= 0)
    );
END
GO

-- 2. CarProjects Table
IF OBJECT_ID(N'dbo.CarProjects', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CarProjects (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CarProjects_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Title NVARCHAR(150) NOT NULL,
        Make NVARCHAR(100) NOT NULL,
        Model NVARCHAR(100) NOT NULL,
        Year INT NULL,
        OriginalImageData VARBINARY(MAX) NULL,
        OriginalImageContentType NVARCHAR(100) NULL,
        OriginalImageSizeBytes BIGINT NULL,
        Notes NVARCHAR(MAX) NULL,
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
        Status NVARCHAR(50) NOT NULL CONSTRAINT DF_GenerationRequests_Status DEFAULT 'Pending',
        OpenAiModel NVARCHAR(50) NOT NULL CONSTRAINT DF_GenerationRequests_OpenAiModel DEFAULT 'dall-e-3',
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
        ImageData VARBINARY(MAX) NOT NULL,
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

-- 5. CreditTransactions Table
IF OBJECT_ID(N'dbo.CreditTransactions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CreditTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_CreditTransactions_Id DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Amount INT NOT NULL,
        TransactionType NVARCHAR(50) NOT NULL,
        GenerationRequestId UNIQUEIDENTIFIER NULL,
        Description NVARCHAR(255) NOT NULL,
        CreatedAtUtc DATETIME2(7) NOT NULL CONSTRAINT DF_CreditTransactions_CreatedAtUtc DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_CreditTransactions PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT FK_CreditTransactions_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(Id) ON DELETE CASCADE,
        CONSTRAINT FK_CreditTransactions_GenerationRequests FOREIGN KEY (GenerationRequestId) REFERENCES dbo.GenerationRequests(Id) ON DELETE SET NULL,
        CONSTRAINT CK_CreditTransactions_Type CHECK (TransactionType IN ('InitialGrant', 'Purchase', 'GenerationUsage', 'Refund', 'AdminAdjustment'))
    );
END
GO
