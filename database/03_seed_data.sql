-- ============================================================================
-- TuneAI Seed Data Proposal
-- Target: Microsoft SQL Server
-- Description: Development seed records to verify queries and schema constraints.
-- ============================================================================

DECLARE @UserId UNIQUEIDENTIFIER = NEWID();
DECLARE @ProjectId UNIQUEIDENTIFIER = NEWID();
DECLARE @RequestId UNIQUEIDENTIFIER = NEWID();

-- 1. Insert Test User
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Email = N'dev@tuneai.app')
BEGIN
    INSERT INTO dbo.Users (Id, Email, DisplayName, AvailableCredits, IsActive)
    VALUES (@UserId, N'dev@tuneai.app', N'Demo Tuner', 10, 1);

    -- Record initial credit grant
    INSERT INTO dbo.CreditTransactions (UserId, Amount, TransactionType, Description)
    VALUES (@UserId, 10, N'InitialGrant', N'Welcome bonus credits for test account');

    -- 2. Insert Sample Car Project (with minimal 1x1 GIF placeholder byte array)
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
        Notes
    )
    VALUES (
        @ProjectId,
        @UserId,
        N'Project Neo GT-R',
        N'Nissan',
        N'GT-R R34',
        1999,
        0x47494638396101000100800000FFFFFF00000021F90401000000002C00000000010001000002024401003B, -- 1x1 transparent GIF bytes
        N'image/gif',
        43,
        N'Midnight purple widebody build with aerodynamic carbon kit.'
    );

    -- 3. Insert Sample Generation Request
    INSERT INTO dbo.GenerationRequests (
        Id,
        CarProjectId,
        UserId,
        Prompt,
        Style,
        TargetParts,
        Resolution,
        Status,
        OpenAiModel,
        CreditsCost
    )
    VALUES (
        @RequestId,
        @ProjectId,
        @UserId,
        N'Nissan Skyline R34 GT-R in a cyberpunk neon Tokyo street, aggressive stance, carbon fiber splitter, custom bronze forged wheels, realistic reflections',
        N'Cyberpunk Street',
        N'Widebody kit, Front splitter, Rims, GT wing',
        N'1024x1024',
        N'Completed',
        N'dall-e-3',
        1
    );

    -- 4. Insert Sample Generated Image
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
        N'Photo realistic rendering of a tuned Nissan Skyline GT-R R34 with custom wide fenders in neon rain lights',
        1
    );
END
GO
