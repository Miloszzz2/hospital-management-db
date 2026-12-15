-- =============================================================================
-- 07_temporalne.sql
-- Przekształca tabelę Lek w temporalną (SYSTEM_VERSIONING) + przykładowe zapytania.
-- Uruchamiaj CAŁY skrypt raz (F5). Każdy ALTER jest w osobnym batchu (GO).
-- =============================================================================

USE Szpital;
GO

/* ----- 1) Wyłącz versioning, jeśli włączone ----- */
IF EXISTS (
    SELECT 1
    FROM sys.tables
    WHERE object_id = OBJECT_ID(N'dbo.Lek')
      AND temporal_type = 2
)
    ALTER TABLE dbo.Lek SET (SYSTEM_VERSIONING = OFF);
GO

/* ----- 2) Usuń tabelę historii (po OFF jest zwykłą tabelą) ----- */
IF OBJECT_ID(N'dbo.LekHistoria', N'U') IS NOT NULL
    DROP TABLE dbo.LekHistoria;
GO

/* ----- 3) Usuń okres i kolumny temporalne (osobne batche — wymóg SQL Server) ----- */
IF COL_LENGTH(N'dbo.Lek', N'ValidFrom') IS NOT NULL
    ALTER TABLE dbo.Lek DROP PERIOD FOR SYSTEM_TIME;
GO

IF OBJECT_ID(N'dbo.DF_Lek_ValidFrom', N'D') IS NOT NULL
    ALTER TABLE dbo.Lek DROP CONSTRAINT DF_Lek_ValidFrom;
GO

IF OBJECT_ID(N'dbo.DF_Lek_ValidTo', N'D') IS NOT NULL
    ALTER TABLE dbo.Lek DROP CONSTRAINT DF_Lek_ValidTo;
GO

IF COL_LENGTH(N'dbo.Lek', N'ValidFrom') IS NOT NULL
    ALTER TABLE dbo.Lek DROP COLUMN ValidFrom;
GO

IF COL_LENGTH(N'dbo.Lek', N'ValidTo') IS NOT NULL
    ALTER TABLE dbo.Lek DROP COLUMN ValidTo;
GO

/* ----- 4) Dodaj kolumny okresu ----- */
ALTER TABLE dbo.Lek ADD
    ValidFrom DATETIME2(7) GENERATED ALWAYS AS ROW START
        CONSTRAINT DF_Lek_ValidFrom DEFAULT (SYSUTCDATETIME()) NOT NULL,
    ValidTo DATETIME2(7) GENERATED ALWAYS AS ROW END
        CONSTRAINT DF_Lek_ValidTo DEFAULT (CONVERT(DATETIME2(7), '9999-12-31 23:59:59.9999999')) NOT NULL,
    PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo);
GO

/* ----- 5) Włącz system versioning ----- */
ALTER TABLE dbo.Lek
SET (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.LekHistoria, DATA_CONSISTENCY_CHECK = ON));
GO

PRINT N'07_temporalne.sql: Lek jest tabelą temporalną (LekHistoria).';
GO

/* ----- 6) Przykładowe UPDATE (historia) ----- */
UPDATE dbo.Lek SET StanMagazynowy = StanMagazynowy - 5 WHERE LekID = 1;
GO
WAITFOR DELAY '00:00:01';
GO
UPDATE dbo.Lek SET StanMagazynowy = StanMagazynowy - 3 WHERE LekID = 1;
GO
WAITFOR DELAY '00:00:01';
GO
UPDATE dbo.Lek SET StanMagazynowy = StanMagazynowy + 10 WHERE LekID = 1;
GO

/* ----- 7) Zapytania demonstracyjne ----- */
SELECT l.LekID, l.Nazwa, l.StanMagazynowy, l.ValidFrom, l.ValidTo
FROM dbo.Lek AS l
WHERE l.LekID = 1;
GO

DECLARE @AsOf DATETIME2(7) = DATEADD(SECOND, -2, SYSUTCDATETIME());
SELECT l.LekID, l.Nazwa, l.StanMagazynowy, l.ValidFrom, l.ValidTo
FROM dbo.Lek FOR SYSTEM_TIME AS OF @AsOf AS l
WHERE l.LekID = 1;
GO

DECLARE @Od DATETIME2(7) = DATEADD(MINUTE, -5, SYSUTCDATETIME());
DECLARE @Do DATETIME2(7) = SYSUTCDATETIME();
SELECT l.LekID, l.Nazwa, l.StanMagazynowy, l.ValidFrom, l.ValidTo
FROM dbo.Lek FOR SYSTEM_TIME BETWEEN @Od AND @Do AS l
WHERE l.LekID = 1
ORDER BY l.ValidFrom;
GO

PRINT N'07_temporalne.sql: przykładowe zapytania temporalne wykonane.';
GO
