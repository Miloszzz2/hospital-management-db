-- =============================================================================
-- 02_indeksy.sql
-- Filtrowane indeksy unikalne (otwarte wpisy) oraz indeksy wspierające zapytania.
-- =============================================================================

USE Szpital;
GO

/* ---------- Filtrowane indeksy unikalne ---------- */

-- Jedno otwarte przypisanie łóżka naraz (DataDo IS NULL)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_HistoriaLozek_Lozko_Otwarte' AND object_id = OBJECT_ID(N'dbo.HistoriaLozek'))
    DROP INDEX UX_HistoriaLozek_Lozko_Otwarte ON dbo.HistoriaLozek;
GO
CREATE UNIQUE NONCLUSTERED INDEX UX_HistoriaLozek_Lozko_Otwarte
    ON dbo.HistoriaLozek (LozkoID)
    WHERE DataDo IS NULL;
GO

-- Jedna otwarta lokalizacja łóżka na hospitalizację
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_HistoriaLozek_Hosp_Otwarte' AND object_id = OBJECT_ID(N'dbo.HistoriaLozek'))
    DROP INDEX UX_HistoriaLozek_Hosp_Otwarte ON dbo.HistoriaLozek;
GO
CREATE UNIQUE NONCLUSTERED INDEX UX_HistoriaLozek_Hosp_Otwarte
    ON dbo.HistoriaLozek (HospitalizacjaID)
    WHERE DataDo IS NULL;
GO

-- Pacjent może mieć tylko jedną aktywną hospitalizację (bez wypisu)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_Hospitalizacja_Pacjent_Otwarte' AND object_id = OBJECT_ID(N'dbo.Hospitalizacja'))
    DROP INDEX UX_Hospitalizacja_Pacjent_Otwarte ON dbo.Hospitalizacja;
GO
CREATE UNIQUE NONCLUSTERED INDEX UX_Hospitalizacja_Pacjent_Otwarte
    ON dbo.Hospitalizacja (PacjentID)
    WHERE DataWypisu IS NULL;
GO

/* ---------- Indeksy wspierające ---------- */

-- Szybkie wyszukiwanie hospitalizacji pacjenta
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Hospitalizacja_PacjentID' AND object_id = OBJECT_ID(N'dbo.Hospitalizacja'))
    DROP INDEX IX_Hospitalizacja_PacjentID ON dbo.Hospitalizacja;
GO
CREATE NONCLUSTERED INDEX IX_Hospitalizacja_PacjentID
    ON dbo.Hospitalizacja (PacjentID);
GO

-- Filtrowanie hospitalizacji po statusie (obecni / wypisani)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Hospitalizacja_Status' AND object_id = OBJECT_ID(N'dbo.Hospitalizacja'))
    DROP INDEX IX_Hospitalizacja_Status ON dbo.Hospitalizacja;
GO
CREATE NONCLUSTERED INDEX IX_Hospitalizacja_Status
    ON dbo.Hospitalizacja (Status);
GO

-- Diagnozy danej hospitalizacji
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Diagnoza_HospitalizacjaID' AND object_id = OBJECT_ID(N'dbo.Diagnoza'))
    DROP INDEX IX_Diagnoza_HospitalizacjaID ON dbo.Diagnoza;
GO
CREATE NONCLUSTERED INDEX IX_Diagnoza_HospitalizacjaID
    ON dbo.Diagnoza (HospitalizacjaID);
GO

-- Statystyki rozpoznań po kodzie ICD-10
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Diagnoza_KodICD10' AND object_id = OBJECT_ID(N'dbo.Diagnoza'))
    DROP INDEX IX_Diagnoza_KodICD10 ON dbo.Diagnoza;
GO
CREATE NONCLUSTERED INDEX IX_Diagnoza_KodICD10
    ON dbo.Diagnoza (KodICD10);
GO

-- Grafik dyżurów osoby (zakresy czasowe)
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Dyzur_Osoba_DataOd' AND object_id = OBJECT_ID(N'dbo.Dyzur'))
    DROP INDEX IX_Dyzur_Osoba_DataOd ON dbo.Dyzur;
GO
CREATE NONCLUSTERED INDEX IX_Dyzur_Osoba_DataOd
    ON dbo.Dyzur (OsobaID, DataOd);
GO

-- Wyszukiwanie osób po nazwisku i imieniu
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Osoba_Nazwisko_Imie' AND object_id = OBJECT_ID(N'dbo.Osoba'))
    DROP INDEX IX_Osoba_Nazwisko_Imie ON dbo.Osoba;
GO
CREATE NONCLUSTERED INDEX IX_Osoba_Nazwisko_Imie
    ON dbo.Osoba (Nazwisko, Imie);
GO

-- Podania leków w hospitalizacji
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PodanieLeku_HospitalizacjaID' AND object_id = OBJECT_ID(N'dbo.PodanieLeku'))
    DROP INDEX IX_PodanieLeku_HospitalizacjaID ON dbo.PodanieLeku;
GO
CREATE NONCLUSTERED INDEX IX_PodanieLeku_HospitalizacjaID
    ON dbo.PodanieLeku (HospitalizacjaID);
GO

PRINT N'02_indeksy.sql: indeksy utworzone.';
GO
