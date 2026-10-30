-- ============================================================================
-- TuneAI Local Development Seed Data Script
-- Target: Microsoft SQL Server (LocalDB / Developer Edition ONLY)
-- 
-- SECURITY WARNING:
-- DO NOT EXECUTE THIS SCRIPT IN STAGING OR PRODUCTION ENVIRONMENTS.
-- Production initialization creates ZERO pre-defined administrator credentials.
-- System Administrators must be initialized through the secure setup bootstrap
-- endpoint (POST /api/auth/setup-admin) with strong, unique passwords.
-- ============================================================================

-- Required when filtered indexes exist (e.g. IX_Users_RefreshToken). sqlcmd may leave this OFF.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @DemoUserId UNIQUEIDENTIFIER = '22222222-2222-2222-2222-222222222222';
DECLARE @ProjectId UNIQUEIDENTIFIER = '33333333-3333-3333-3333-333333333333';
DECLARE @RequestId UNIQUEIDENTIFIER = '44444444-4444-4444-4444-444444444444';
DECLARE @PurchaseId UNIQUEIDENTIFIER = '55555555-5555-5555-5555-555555555555';

-- 1. Insert Local Development Test User (For offline local verification)
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'dev@tuneai.local')
BEGIN
    INSERT INTO dbo.Users (Id, Email, DisplayName, PasswordHash, Role, AvailableCredits, IsActive)
    VALUES (
        @DemoUserId,
        N'dev@tuneai.local',
        N'Local Dev Tuner',
        -- Password for local login: Admin123!  (BCrypt)
        N'$2a$11$wz5adj6LbZUD5SgjWVuDIuwrILyNrntpBlE0b6lmC0UAPzN3CEpDS',
        N'User',
        15,
        1
    );

    -- Record initial welcome grant
    INSERT INTO dbo.CreditTransactions (UserId, Amount, TransactionType, Description)
    VALUES (@DemoUserId, 10, N'InitialGrant', N'Welcome bonus credits for test account');

    -- Record sample purchase
    INSERT INTO dbo.Purchases (
        Id,
        UserId,
        PackageId,
        CreditsAdded,
        PricePaid,
        Currency,
        PaymentProvider,
        ExternalTransactionId,
        Status,
        IdempotencyKey,
        CompletedAtUtc
    )
    VALUES (
        @PurchaseId,
        @DemoUserId,
        N'pack_starter',
        5,
        4.99,
        N'USD',
        N'Simulated',
        N'SIM-TXN-001',
        N'Completed',
        N'IDEM-DEMO-001',
        SYSUTCDATETIME()
    );

    INSERT INTO dbo.CreditTransactions (UserId, Amount, TransactionType, PurchaseId, Description)
    VALUES (@DemoUserId, 5, N'Purchase', @PurchaseId, N'Purchased Starter Pack (5 Credits)');

    -- 2. Insert Sample Car Project (with 1x1 GIF placeholder byte array)
    INSERT INTO dbo.CarProjects (
        Id,
        UserId,
        Title,
        Make,
        Model,
        Year,
        OriginalImageData,
        OriginalImageContentType,
        OriginalImageSizeBytes,
        Notes,
        IsArchived
    )
    VALUES (
        @ProjectId,
        @DemoUserId,
        N'Project Neo GT-R',
        N'Nissan',
        N'Skyline GT-R R34',
        1999,
        0x47494638396101000100800000FFFFFF00000021F90401000000002C00000000010001000002024401003B,
        N'image/gif',
        43,
        N'Twin-turbo RB26DETT build project for aerodynamic testing.',
        0
    );

    -- 3. Insert Completed Generation Request Record
    INSERT INTO dbo.GenerationRequests (
        Id,
        CarProjectId,
        UserId,
        Prompt,
        Style,
        TargetParts,
        Resolution,
        RequestMode,
        Status,
        OpenAiModel,
        CreditsCost,
        CreatedAtUtc,
        CompletedAtUtc
    )
    VALUES (
        @RequestId,
        @ProjectId,
        @DemoUserId,
        N'Apply widebody flares, titanium exhaust tips, carbon GT wing and lowered stance',
        N'Cyberpunk Neon',
        N'Widebody Fenders, GT Rear Wing, Custom Forged Wheels',
        N'1024x1024',
        N'ImageToImageEdit',
        N'Completed',
        N'gpt-image-2.5-sunburst',
        1,
        SYSUTCDATETIME(),
        SYSUTCDATETIME()
    );

    -- 4. Insert Generated Image Result Binary
    INSERT INTO dbo.GeneratedImages (
        GenerationRequestId,
        CarProjectId,
        ImageData,
        ContentType,
        SizeBytes,
        Width,
        Height,
        RevisedPrompt,
        IsFavorite
    )
    VALUES (
        @RequestId,
        @ProjectId,
        0x47494638396101000100800000FFFFFF00000021F90401000000002C00000000010001000002024401003B,
        N'image/gif',
        43,
        1024,
        1024,
        N'Cyberpunk Neon tuned Nissan Skyline GT-R with aerodynamic widebody modifications.',
        1
    );

    -- 5. Record Generation Usage Credit Transaction
    INSERT INTO dbo.CreditTransactions (UserId, Amount, TransactionType, GenerationRequestId, Description)
    VALUES (@DemoUserId, -1, N'GenerationUsage', @RequestId, N'AI Tuning render for Project Neo GT-R (Cyberpunk Neon)');

    -- 6. Insert Welcome Notification
    INSERT INTO dbo.Notifications (UserId, Title, Message, Type, IsRead)
    VALUES (
        @DemoUserId,
        N'Welcome to TuneAI Studio',
        N'Your development workspace is ready. Explore the garage and tuning studio.',
        N'SystemNotice',
        0
    );
END
GO
