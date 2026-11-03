-- TuneAI: optional external media keys (FileSystem / future S3)
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF COL_LENGTH('dbo.CarProjects', 'OriginalImageBlobKey') IS NULL
BEGIN
    ALTER TABLE dbo.CarProjects ADD OriginalImageBlobKey NVARCHAR(512) NULL;
END
GO

IF COL_LENGTH('dbo.GeneratedImages', 'BlobKey') IS NULL
BEGIN
    ALTER TABLE dbo.GeneratedImages ADD BlobKey NVARCHAR(512) NULL;
END
GO
