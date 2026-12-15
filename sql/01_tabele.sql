-- =============================================================================
-- 01_tabele.sql
-- Tworzy bazę Szpital oraz wszystkie tabele (PK, FK, UNIQUE, CHECK, DEFAULT).
-- Bez indeksów filtrowanych i wyzwalaczy. FK Oddzial.OrdynatorID na końcu (ALTER).
-- =============================================================================

USE master;
GO

IF DB_ID(N'Szpital') IS NOT NULL
BEGIN
    ALTER DATABASE Szpital SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Szpital;
END
GO

CREATE DATABASE Szpital;
GO

USE Szpital;
GO

/* ---------- Osoby (dziedziczenie: tabela na podklasę) ---------- */

-- Osoba: wspólne dane osobowe pacjentów, lekarzy i pielęgniarek
CREATE TABLE dbo.Osoba
(
    OsobaID        INT            NOT NULL IDENTITY(1,1),
    PESEL          CHAR(11)       NOT NULL,
    Imie           NVARCHAR(50)   NOT NULL,
    Nazwisko       NVARCHAR(80)   NOT NULL,
    DataUrodzenia  DATE           NOT NULL,
    Plec           CHAR(1)        NOT NULL,
    Telefon        NVARCHAR(20)   NULL,
    Email          NVARCHAR(100)  NULL,
    CONSTRAINT PK_Osoba PRIMARY KEY (OsobaID),
    CONSTRAINT UX_Osoba_PESEL UNIQUE (PESEL),
    CONSTRAINT CK_Osoba_Plec CHECK (Plec IN (N'K', N'M')),
    CONSTRAINT CK_Osoba_PESEL CHECK (PESEL LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]')
);
GO

-- Pacjent: podklasa Osoby
CREATE TABLE dbo.Pacjent
(
    OsobaID          INT           NOT NULL,
    GrupaKrwi        NVARCHAR(5)   NOT NULL,
    Uczulenia        NVARCHAR(500) NULL,
    NrUbezpieczenia  NVARCHAR(30)  NULL,
    CONSTRAINT PK_Pacjent PRIMARY KEY (OsobaID),
    CONSTRAINT FK_Pacjent_Osoba FOREIGN KEY (OsobaID) REFERENCES dbo.Osoba(OsobaID),
    CONSTRAINT CK_Pacjent_GrupaKrwi CHECK (GrupaKrwi IN (N'A+', N'A-', N'B+', N'B-', N'AB+', N'AB-', N'0+', N'0-'))
);
GO

-- Lekarz: podklasa Osoby
CREATE TABLE dbo.Lekarz
(
    OsobaID          INT           NOT NULL,
    NrPWZ            NVARCHAR(20)  NOT NULL,
    Specjalizacja    NVARCHAR(100) NOT NULL,
    DataZatrudnienia DATE          NOT NULL,
    Aktywny          BIT           NOT NULL CONSTRAINT DF_Lekarz_Aktywny DEFAULT (1),
    CONSTRAINT PK_Lekarz PRIMARY KEY (OsobaID),
    CONSTRAINT FK_Lekarz_Osoba FOREIGN KEY (OsobaID) REFERENCES dbo.Osoba(OsobaID),
    CONSTRAINT UX_Lekarz_NrPWZ UNIQUE (NrPWZ)
);
GO

-- Pielegniarka: podklasa Osoby
CREATE TABLE dbo.Pielegniarka
(
    OsobaID          INT          NOT NULL,
    NrPWZP           NVARCHAR(20) NOT NULL,
    DataZatrudnienia DATE         NOT NULL,
    Aktywny          BIT          NOT NULL CONSTRAINT DF_Pielegniarka_Aktywny DEFAULT (1),
    CONSTRAINT PK_Pielegniarka PRIMARY KEY (OsobaID),
    CONSTRAINT FK_Pielegniarka_Osoba FOREIGN KEY (OsobaID) REFERENCES dbo.Osoba(OsobaID),
    CONSTRAINT UX_Pielegniarka_NrPWZP UNIQUE (NrPWZP)
);
GO

/* ---------- Struktura szpitala ---------- */

-- Oddzial: jednostka organizacyjna (OrdynatorID dodawane ALTER na końcu)
CREATE TABLE dbo.Oddzial
(
    OddzialID   INT           NOT NULL IDENTITY(1,1),
    Nazwa       NVARCHAR(100) NOT NULL,
    Pietro      INT           NOT NULL,
    OrdynatorID INT           NULL,
    CONSTRAINT PK_Oddzial PRIMARY KEY (OddzialID),
    CONSTRAINT UX_Oddzial_Nazwa UNIQUE (Nazwa)
);
GO

-- Sala na oddziale
CREATE TABLE dbo.Sala
(
    SalaID    INT          NOT NULL IDENTITY(1,1),
    OddzialID INT          NOT NULL,
    Numer     NVARCHAR(10) NOT NULL,
    CONSTRAINT PK_Sala PRIMARY KEY (SalaID),
    CONSTRAINT FK_Sala_Oddzial FOREIGN KEY (OddzialID) REFERENCES dbo.Oddzial(OddzialID),
    CONSTRAINT UX_Sala_Oddzial_Numer UNIQUE (OddzialID, Numer)
);
GO

-- Lozko w sali
CREATE TABLE dbo.Lozko
(
    LozkoID  INT          NOT NULL IDENTITY(1,1),
    SalaID   INT          NOT NULL,
    Numer    NVARCHAR(10) NOT NULL,
    Typ      NVARCHAR(30) NOT NULL,
    Sprawne  BIT          NOT NULL CONSTRAINT DF_Lozko_Sprawne DEFAULT (1),
    CONSTRAINT PK_Lozko PRIMARY KEY (LozkoID),
    CONSTRAINT FK_Lozko_Sala FOREIGN KEY (SalaID) REFERENCES dbo.Sala(SalaID),
    CONSTRAINT CK_Lozko_Typ CHECK (Typ IN (N'standard', N'intensywna terapia')),
    CONSTRAINT UX_Lozko_Sala_Numer UNIQUE (SalaID, Numer)
);
GO

/* ---------- Hospitalizacje i historia ---------- */

-- Hospitalizacja pacjenta
CREATE TABLE dbo.Hospitalizacja
(
    HospitalizacjaID INT           NOT NULL IDENTITY(1,1),
    PacjentID        INT           NOT NULL,
    LekarzID         INT           NOT NULL,
    DataPrzyjecia    DATETIME2(0)  NOT NULL,
    DataWypisu       DATETIME2(0)  NULL,
    TrybPrzyjecia    NVARCHAR(20)  NOT NULL,
    Status           NVARCHAR(20)  NOT NULL,
    CONSTRAINT PK_Hospitalizacja PRIMARY KEY (HospitalizacjaID),
    CONSTRAINT FK_Hospitalizacja_Pacjent FOREIGN KEY (PacjentID) REFERENCES dbo.Pacjent(OsobaID),
    CONSTRAINT FK_Hospitalizacja_Lekarz FOREIGN KEY (LekarzID) REFERENCES dbo.Lekarz(OsobaID),
    CONSTRAINT CK_Hospitalizacja_Tryb CHECK (TrybPrzyjecia IN (N'planowy', N'nagly')),
    CONSTRAINT CK_Hospitalizacja_Status CHECK (Status IN (N'przyjety', N'leczony', N'wypisany')),
    CONSTRAINT CK_Hospitalizacja_Daty CHECK (DataWypisu IS NULL OR DataWypisu >= DataPrzyjecia)
);
GO

-- Historia przypisań łóżek do hospitalizacji (dane zmienne w czasie)
CREATE TABLE dbo.HistoriaLozek
(
    HistoriaLozkaID  INT          NOT NULL IDENTITY(1,1),
    HospitalizacjaID INT          NOT NULL,
    LozkoID          INT          NOT NULL,
    DataOd           DATETIME2(0) NOT NULL,
    DataDo           DATETIME2(0) NULL,
    CONSTRAINT PK_HistoriaLozek PRIMARY KEY (HistoriaLozkaID),
    CONSTRAINT FK_HistoriaLozek_Hospitalizacja FOREIGN KEY (HospitalizacjaID) REFERENCES dbo.Hospitalizacja(HospitalizacjaID),
    CONSTRAINT FK_HistoriaLozek_Lozko FOREIGN KEY (LozkoID) REFERENCES dbo.Lozko(LozkoID),
    CONSTRAINT CK_HistoriaLozek_Daty CHECK (DataDo IS NULL OR DataDo > DataOd)
);
GO

-- Słownik chorób ICD-10
CREATE TABLE dbo.Choroba
(
    KodICD10 NVARCHAR(10)  NOT NULL,
    Nazwa    NVARCHAR(200) NOT NULL,
    CONSTRAINT PK_Choroba PRIMARY KEY (KodICD10)
);
GO

-- Diagnoza w ramach hospitalizacji (historia DataOd/DataDo)
CREATE TABLE dbo.Diagnoza
(
    DiagnozaID       INT          NOT NULL IDENTITY(1,1),
    HospitalizacjaID INT          NOT NULL,
    KodICD10         NVARCHAR(10) NOT NULL,
    LekarzID         INT          NOT NULL,
    Typ              NVARCHAR(20) NOT NULL,
    DataOd           DATETIME2(0) NOT NULL,
    DataDo           DATETIME2(0) NULL,
    CONSTRAINT PK_Diagnoza PRIMARY KEY (DiagnozaID),
    CONSTRAINT FK_Diagnoza_Hospitalizacja FOREIGN KEY (HospitalizacjaID) REFERENCES dbo.Hospitalizacja(HospitalizacjaID),
    CONSTRAINT FK_Diagnoza_Choroba FOREIGN KEY (KodICD10) REFERENCES dbo.Choroba(KodICD10),
    CONSTRAINT FK_Diagnoza_Lekarz FOREIGN KEY (LekarzID) REFERENCES dbo.Lekarz(OsobaID),
    CONSTRAINT CK_Diagnoza_Typ CHECK (Typ IN (N'glowna', N'wspolistniejaca')),
    CONSTRAINT CK_Diagnoza_Daty CHECK (DataDo IS NULL OR DataDo > DataOd)
);
GO

/* ---------- Leki i grafik ---------- */

-- Lek: stan magazynowy (później tabela temporalna)
CREATE TABLE dbo.Lek
(
    LekID             INT           NOT NULL IDENTITY(1,1),
    Nazwa             NVARCHAR(100) NOT NULL,
    SubstancjaCzynna  NVARCHAR(100) NOT NULL,
    Postac            NVARCHAR(50)  NOT NULL,
    StanMagazynowy    INT           NOT NULL CONSTRAINT DF_Lek_StanMagazynowy DEFAULT (0),
    CONSTRAINT PK_Lek PRIMARY KEY (LekID),
    CONSTRAINT CK_Lek_StanMagazynowy CHECK (StanMagazynowy >= 0)
);
GO

-- Podanie leku pacjentowi
CREATE TABLE dbo.PodanieLeku
(
    PodanieID        INT           NOT NULL IDENTITY(1,1),
    HospitalizacjaID INT           NOT NULL,
    LekID            INT           NOT NULL,
    PielegniarkaID   INT           NOT NULL,
    DataPodania      DATETIME2(0)  NOT NULL,
    Dawka            NVARCHAR(50)  NOT NULL,
    Ilosc            INT           NOT NULL,
    CONSTRAINT PK_PodanieLeku PRIMARY KEY (PodanieID),
    CONSTRAINT FK_PodanieLeku_Hospitalizacja FOREIGN KEY (HospitalizacjaID) REFERENCES dbo.Hospitalizacja(HospitalizacjaID),
    CONSTRAINT FK_PodanieLeku_Lek FOREIGN KEY (LekID) REFERENCES dbo.Lek(LekID),
    CONSTRAINT FK_PodanieLeku_Pielegniarka FOREIGN KEY (PielegniarkaID) REFERENCES dbo.Pielegniarka(OsobaID),
    CONSTRAINT CK_PodanieLeku_Ilosc CHECK (Ilosc > 0)
);
GO

-- Dyzur personelu na oddziale
CREATE TABLE dbo.Dyzur
(
    DyzurID   INT          NOT NULL IDENTITY(1,1),
    OsobaID   INT          NOT NULL,
    OddzialID INT          NOT NULL,
    DataOd    DATETIME2(0) NOT NULL,
    DataDo    DATETIME2(0) NOT NULL,
    CONSTRAINT PK_Dyzur PRIMARY KEY (DyzurID),
    CONSTRAINT FK_Dyzur_Osoba FOREIGN KEY (OsobaID) REFERENCES dbo.Osoba(OsobaID),
    CONSTRAINT FK_Dyzur_Oddzial FOREIGN KEY (OddzialID) REFERENCES dbo.Oddzial(OddzialID),
    CONSTRAINT CK_Dyzur_Daty CHECK (DataDo > DataOd)
);
GO

/* ---------- Opcjonalne: zabiegi ---------- */

-- Słownik zabiegów
CREATE TABLE dbo.Zabieg
(
    ZabiegID INT           NOT NULL IDENTITY(1,1),
    Nazwa    NVARCHAR(150) NOT NULL,
    Opis     NVARCHAR(500) NULL,
    CONSTRAINT PK_Zabieg PRIMARY KEY (ZabiegID),
    CONSTRAINT UX_Zabieg_Nazwa UNIQUE (Nazwa)
);
GO

-- Zabieg wykonany w ramach hospitalizacji
CREATE TABLE dbo.ZabiegPacjenta
(
    ZabiegPacjentaID INT          NOT NULL IDENTITY(1,1),
    HospitalizacjaID INT          NOT NULL,
    ZabiegID         INT          NOT NULL,
    LekarzID         INT          NOT NULL,
    Data             DATETIME2(0) NOT NULL,
    CONSTRAINT PK_ZabiegPacjenta PRIMARY KEY (ZabiegPacjentaID),
    CONSTRAINT FK_ZabiegPacjenta_Hospitalizacja FOREIGN KEY (HospitalizacjaID) REFERENCES dbo.Hospitalizacja(HospitalizacjaID),
    CONSTRAINT FK_ZabiegPacjenta_Zabieg FOREIGN KEY (ZabiegID) REFERENCES dbo.Zabieg(ZabiegID),
    CONSTRAINT FK_ZabiegPacjenta_Lekarz FOREIGN KEY (LekarzID) REFERENCES dbo.Lekarz(OsobaID)
);
GO

/* ---------- FK cykliczne: ordynator oddziału ---------- */

-- Ordynator musi być lekarzem; dodawane po utworzeniu obu tabel
IF EXISTS (
    SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_Oddzial_Ordynator'
)
    ALTER TABLE dbo.Oddzial DROP CONSTRAINT FK_Oddzial_Ordynator;
GO

ALTER TABLE dbo.Oddzial
    ADD CONSTRAINT FK_Oddzial_Ordynator
    FOREIGN KEY (OrdynatorID) REFERENCES dbo.Lekarz(OsobaID);
GO

PRINT N'01_tabele.sql: baza Szpital i 14 tabel utworzone.';
GO
