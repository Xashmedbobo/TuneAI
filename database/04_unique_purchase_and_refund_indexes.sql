-- ============================================================================
-- TuneAI Additive Indexes (safe / non-destructive)
-- Unique constraints for purchase replay protection and refund dedupe.
-- ============================================================================
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_Purchases_Provider_ExternalTxn' AND object_id = OBJECT_ID(N'dbo.Purchases'))
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX UQ_Purchases_Provider_ExternalTxn
    ON dbo.Purchases (PaymentProvider ASC, ExternalTransactionId ASC)
    WHERE ExternalTransactionId IS NOT NULL;
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_CreditTransactions_Refund_GenerationRequestId' AND object_id = OBJECT_ID(N'dbo.CreditTransactions'))
BEGIN
    CREATE UNIQUE NONCLUSTERED INDEX UQ_CreditTransactions_Refund_GenerationRequestId
    ON dbo.CreditTransactions (GenerationRequestId ASC)
    WHERE GenerationRequestId IS NOT NULL AND TransactionType = N'Refund';
END
GO
