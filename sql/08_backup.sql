-- =============================================================================
-- 08_backup.sql
-- Strategia: FULL + DIFFERENTIAL + LOG, restore na Szpital_test, VERIFYONLY.
-- Dostosuj ścieżki @BackupDir / MOVE do środowiska (Docker Linux vs Windows).
-- =============================================================================

USE master;
GO

-- Model odzyskiwania FULL (wymagany do kopii logu)
ALTER DATABASE Szpital SET RECOVERY FULL;
GO

-- Pełna kopia
BACKUP DATABASE Szpital
TO DISK = N'/var/opt/mssql/data/Szpital_full.bak'
WITH FORMAT, INIT,
     NAME = N'Szpital-Full',
     STATS = 10;
GO

-- Różnicowa (po drobnej aktywności)
USE Szpital;
UPDATE dbo.Lek SET StanMagazynowy = StanMagazynowy WHERE LekID = 2;
GO

USE master;
GO
BACKUP DATABASE Szpital
TO DISK = N'/var/opt/mssql/data/Szpital_diff.bak'
WITH DIFFERENTIAL, INIT,
     NAME = N'Szpital-Diff',
     STATS = 10;
GO

-- Kopia logu transakcji
BACKUP LOG Szpital
TO DISK = N'/var/opt/mssql/data/Szpital_log.trn'
WITH INIT,
     NAME = N'Szpital-Log',
     STATS = 10;
GO

-- Weryfikacja kopii pełnej
RESTORE VERIFYONLY FROM DISK = N'/var/opt/mssql/data/Szpital_full.bak';
GO

-- Restore na bazę testową: FULL (NORECOVERY) -> DIFF -> LOG (RECOVERY)
IF DB_ID(N'Szpital_test') IS NOT NULL
BEGIN
    ALTER DATABASE Szpital_test SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Szpital_test;
END
GO

-- Nazwy logiczne plików: sprawdź przez RESTORE FILELISTONLY w razie błędu MOVE
RESTORE DATABASE Szpital_test
FROM DISK = N'/var/opt/mssql/data/Szpital_full.bak'
WITH NORECOVERY,
     REPLACE,
     MOVE N'Szpital' TO N'/var/opt/mssql/data/Szpital_test.mdf',
     MOVE N'Szpital_log' TO N'/var/opt/mssql/data/Szpital_test_log.ldf',
     STATS = 10;
GO

RESTORE DATABASE Szpital_test
FROM DISK = N'/var/opt/mssql/data/Szpital_diff.bak'
WITH NORECOVERY, STATS = 10;
GO

RESTORE LOG Szpital_test
FROM DISK = N'/var/opt/mssql/data/Szpital_log.trn'
WITH RECOVERY, STATS = 10;
GO

PRINT N'08_backup.sql: backup + restore Szpital_test zakończone.';
GO
