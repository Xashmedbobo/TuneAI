-- ============================================================================
-- TuneAI Seed Data Script
-- Target: Microsoft SQL Server
-- Description: Development seed records to verify queries, RBAC, and constraints.
-- ============================================================================

DECLARE @AdminUserId UNIQUEIDENTIFIER = '11111111-1111-1111-1111-111111111111';
DECLARE @DemoUserId UNIQUEIDENTIFIER = '22222222-2222-2222-2222-222222222222';
DECLARE @ProjectId UNIQUEIDENTIFIER = '33333333-3333-3333-3333-333333333333';
DECLARE @RequestId UNIQUEIDENTIFIER = '44444444-4444-4444-4444-444444444444';
DECLARE @PurchaseId UNIQUEIDENTIFIER = '55555555-5555-5555-5555-555555555555';

-- 1. Insert System Administrator (password: Admin123! hashed via standard BCrypt)
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'admin@tuneai.app')
BEGIN
    INSERT INTO dbo.Users (Id, Email, DisplayName, PasswordHash, Role, AvailableCredits, IsActive)
    VALUES (
        @AdminUserId,
        N'admin@tuneai.app',
        N'TuneAI Administrator',
        N'$2a$11$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', -- Admin123!
        N'Admin',
        999,
        1
    );
END

-- 2. Insert Demo User (password: DemoUser123! hashed via standard BCrypt)
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'dev@tuneai.app')
BEGIN
    INSERT INTO dbo.Users (Id, Email, DisplayName, PasswordHash, Role, AvailableCredits, IsActive)
    VALUES (
        @DemoUserId,
        N'dev@tuneai.app',
        N'Demo Tuner',
        N'$2a$11$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy',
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

    -- 3. Insert Sample Car Project (with 1x1 GIF placeholder byte array)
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
        N'Midnight purple widebody concept with aerodynamic carbon kit.',
        0
    );

    -- 4. Insert Sample Generation Request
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
        CreditsCost
    )
    VALUES (
        @RequestId,
        @ProjectId,
        @DemoUserId,
        N'Nissan Skyline R34 GT-R in a cyberpunk neon Tokyo street, aggressive stance, carbon fiber splitter, custom bronze forged wheels, realistic reflections',
        N'Cyberpunk Neon',
        N'Widebody kit, Front splitter, Rims, GT wing',
        N'1024x1024',
        N'ImageToImageEdit',
        N'Completed',
        N'gpt-image-2.5-sunburst',
        1
    );

    -- 5. Insert Sample Generated Image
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
        N'image/png',
        43,
        1024,
        1024,
        N'Photorealistic widebody modified Nissan Skyline GT-R R34 under neon rain lighting',
        1
    );

    -- 6. Insert Sample Notification
    INSERT INTO dbo.Notifications (
        UserId,
        Title,
        Message,
        Type,
        IsRead
    )
    VALUES (
        @DemoUserId,
        N'Tuning Complete!',
        N'Your Project Neo GT-R Cyberpunk Neon tuning concept has finished rendering.',
        N'GenerationCompleted',
        0
    );
END
GO
