-- TuneAI: password reset columns on Users
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF COL_LENGTH('dbo.Users', 'PasswordResetTokenHash') IS NULL
BEGIN
    ALTER TABLE dbo.Users ADD PasswordResetTokenHash NVARCHAR(128) NULL;
END
GO

IF COL_LENGTH('dbo.Users', 'PasswordResetTokenExpiryUtc') IS NULL
BEGIN
    ALTER TABLE dbo.Users ADD PasswordResetTokenExpiryUtc DATETIME2(7) NULL;
END
GO
