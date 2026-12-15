-- =============================================================================
-- 04_widoki_funkcje.sql
-- Najpierw 4 funkcje, potem 7 widoków zgodnie z docs/SCHEMAT.md.
-- =============================================================================

USE Szpital;
GO

/* ========================= FUNKCJE ========================= */

-- Wiek w pełnych latach na dzień @NaDzien (domyślnie dziś)
IF OBJECT_ID(N'dbo.fn_Wiek', N'FN') IS NOT NULL DROP FUNCTION dbo.fn_Wiek;
GO
CREATE FUNCTION dbo.fn_Wiek
(
    @DataUrodzenia DATE,
    @NaDzien       DATE = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @D DATE = ISNULL(@NaDzien, CAST(SYSDATETIME() AS DATE));
    IF @DataUrodzenia IS NULL RETURN NULL;
    RETURN DATEDIFF(YEAR, @DataUrodzenia, @D)
         - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, @DataUrodzenia, @D), @DataUrodzenia) > @D THEN 1 ELSE 0 END;
END
GO

-- Czas pobytu w dniach (do wypisu lub do dziś)
IF OBJECT_ID(N'dbo.fn_CzasPobytu', N'FN') IS NOT NULL DROP FUNCTION dbo.fn_CzasPobytu;
GO
CREATE FUNCTION dbo.fn_CzasPobytu
(
    @DataPrzyjecia DATETIME2(0),
    @DataWypisu    DATETIME2(0) = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @Do DATETIME2(0) = ISNULL(@DataWypisu, SYSDATETIME());
    IF @DataPrzyjecia IS NULL RETURN NULL;
    RETURN DATEDIFF(DAY, @DataPrzyjecia, @Do);
END
GO

-- Wolne sprawne łóżka na oddziale (nie zajęte otwartym wpisem Historii)
IF OBJECT_ID(N'dbo.fn_WolneLozka', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_WolneLozka;
GO
CREATE FUNCTION dbo.fn_WolneLozka
(
    @OddzialID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        l.LozkoID,
        l.Numer AS NumerLozka,
        l.Typ,
        s.SalaID,
        s.Numer AS NumerSali,
        o.OddzialID,
        o.Nazwa AS Oddzial
    FROM dbo.Lozko AS l
    INNER JOIN dbo.Sala AS s ON s.SalaID = l.SalaID
    INNER JOIN dbo.Oddzial AS o ON o.OddzialID = s.OddzialID
    WHERE o.OddzialID = @OddzialID
      AND l.Sprawne = 1
      AND NOT EXISTS (
            SELECT 1
            FROM dbo.HistoriaLozek AS h
            WHERE h.LozkoID = l.LozkoID
              AND h.DataDo IS NULL
        )
);
GO

-- Historia łóżek pacjenta (wszystkie hospitalizacje)
IF OBJECT_ID(N'dbo.fn_HistoriaLozekPacjenta', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_HistoriaLozekPacjenta;
GO
CREATE FUNCTION dbo.fn_HistoriaLozekPacjenta
(
    @PacjentID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        hsp.HospitalizacjaID,
        hsp.DataPrzyjecia,
        hsp.DataWypisu,
        hsp.Status,
        hl.HistoriaLozkaID,
        hl.LozkoID,
        l.Numer AS NumerLozka,
        l.Typ AS TypLozka,
        s.Numer AS NumerSali,
        o.Nazwa AS Oddzial,
        hl.DataOd,
        hl.DataDo
    FROM dbo.Hospitalizacja AS hsp
    INNER JOIN dbo.HistoriaLozek AS hl ON hl.HospitalizacjaID = hsp.HospitalizacjaID
    INNER JOIN dbo.Lozko AS l ON l.LozkoID = hl.LozkoID
    INNER JOIN dbo.Sala AS s ON s.SalaID = l.SalaID
    INNER JOIN dbo.Oddzial AS o ON o.OddzialID = s.OddzialID
    WHERE hsp.PacjentID = @PacjentID
);
GO

/* ========================= WIDOKI ========================= */

-- Pacjenci obecnie w szpitalu (bez wypisu)
IF OBJECT_ID(N'dbo.vw_ObecniPacjenci', N'V') IS NOT NULL DROP VIEW dbo.vw_ObecniPacjenci;
GO
CREATE VIEW dbo.vw_ObecniPacjenci
AS
SELECT
    h.HospitalizacjaID,
    o.OsobaID AS PacjentID,
    o.Imie,
    o.Nazwisko,
    o.PESEL,
    dbo.fn_Wiek(o.DataUrodzenia, CAST(SYSDATETIME() AS DATE)) AS Wiek,
    h.DataPrzyjecia,
    h.TrybPrzyjecia,
    h.Status,
    dbo.fn_CzasPobytu(h.DataPrzyjecia, NULL) AS DniPobytu,
    ol.Nazwa AS Oddzial,
    s.Numer AS Sala,
    l.Numer AS Lozko,
    lek.Imie + N' ' + lek.Nazwisko AS LekarzProwadzacy
FROM dbo.Hospitalizacja AS h
INNER JOIN dbo.Osoba AS o ON o.OsobaID = h.PacjentID
INNER JOIN dbo.HistoriaLozek AS hl ON hl.HospitalizacjaID = h.HospitalizacjaID AND hl.DataDo IS NULL
INNER JOIN dbo.Lozko AS l ON l.LozkoID = hl.LozkoID
INNER JOIN dbo.Sala AS s ON s.SalaID = l.SalaID
INNER JOIN dbo.Oddzial AS ol ON ol.OddzialID = s.OddzialID
INNER JOIN dbo.Osoba AS lek ON lek.OsobaID = h.LekarzID
WHERE h.DataWypisu IS NULL;
GO

-- Zajętość oddziałów: liczba łóżek sprawnych vs zajętych
IF OBJECT_ID(N'dbo.vw_ZajetoscOddzialow', N'V') IS NOT NULL DROP VIEW dbo.vw_ZajetoscOddzialow;
GO
CREATE VIEW dbo.vw_ZajetoscOddzialow
AS
SELECT
    o.OddzialID,
    o.Nazwa AS Oddzial,
    COUNT(l.LozkoID) AS LiczbaLozekSprawnych,
    SUM(CASE WHEN hl.HistoriaLozkaID IS NOT NULL THEN 1 ELSE 0 END) AS Zajete,
    COUNT(l.LozkoID) - SUM(CASE WHEN hl.HistoriaLozkaID IS NOT NULL THEN 1 ELSE 0 END) AS Wolne,
    CAST(
        100.0 * SUM(CASE WHEN hl.HistoriaLozkaID IS NOT NULL THEN 1 ELSE 0 END)
        / NULLIF(COUNT(l.LozkoID), 0)
        AS DECIMAL(5,2)
    ) AS ProcentZajecia
FROM dbo.Oddzial AS o
INNER JOIN dbo.Sala AS s ON s.OddzialID = o.OddzialID
INNER JOIN dbo.Lozko AS l ON l.SalaID = s.SalaID AND l.Sprawne = 1
LEFT JOIN dbo.HistoriaLozek AS hl ON hl.LozkoID = l.LozkoID AND hl.DataDo IS NULL
GROUP BY o.OddzialID, o.Nazwa;
GO

-- Lista wolnych sprawnych łóżek w całym szpitalu
IF OBJECT_ID(N'dbo.vw_WolneLozka', N'V') IS NOT NULL DROP VIEW dbo.vw_WolneLozka;
GO
CREATE VIEW dbo.vw_WolneLozka
AS
SELECT
    l.LozkoID,
    o.OddzialID,
    o.Nazwa AS Oddzial,
    s.Numer AS Sala,
    l.Numer AS Lozko,
    l.Typ
FROM dbo.Lozko AS l
INNER JOIN dbo.Sala AS s ON s.SalaID = l.SalaID
INNER JOIN dbo.Oddzial AS o ON o.OddzialID = s.OddzialID
WHERE l.Sprawne = 1
  AND NOT EXISTS (
        SELECT 1 FROM dbo.HistoriaLozek AS h
        WHERE h.LozkoID = l.LozkoID AND h.DataDo IS NULL
    );
GO

-- Pełna historia pacjenta: hospitalizacje, łóżka, diagnozy
IF OBJECT_ID(N'dbo.vw_HistoriaPacjenta', N'V') IS NOT NULL DROP VIEW dbo.vw_HistoriaPacjenta;
GO
CREATE VIEW dbo.vw_HistoriaPacjenta
AS
SELECT
    p.OsobaID AS PacjentID,
    os.Imie,
    os.Nazwisko,
    os.PESEL,
    h.HospitalizacjaID,
    h.DataPrzyjecia,
    h.DataWypisu,
    h.Status,
    h.TrybPrzyjecia,
    dbo.fn_CzasPobytu(h.DataPrzyjecia, h.DataWypisu) AS DniPobytu,
    d.KodICD10,
    ch.Nazwa AS Rozpoznanie,
    d.Typ AS TypDiagnozy,
    d.DataOd AS DiagnozaOd,
    d.DataDo AS DiagnozaDo,
    od.Nazwa AS Oddzial,
    hl.LozkoID,
    hl.DataOd AS LozkoOd,
    hl.DataDo AS LozkoDo
FROM dbo.Pacjent AS p
INNER JOIN dbo.Osoba AS os ON os.OsobaID = p.OsobaID
INNER JOIN dbo.Hospitalizacja AS h ON h.PacjentID = p.OsobaID
LEFT JOIN dbo.Diagnoza AS d ON d.HospitalizacjaID = h.HospitalizacjaID
LEFT JOIN dbo.Choroba AS ch ON ch.KodICD10 = d.KodICD10
LEFT JOIN dbo.HistoriaLozek AS hl ON hl.HospitalizacjaID = h.HospitalizacjaID
LEFT JOIN dbo.Lozko AS l ON l.LozkoID = hl.LozkoID
LEFT JOIN dbo.Sala AS s ON s.SalaID = l.SalaID
LEFT JOIN dbo.Oddzial AS od ON od.OddzialID = s.OddzialID;
GO

-- Obciążenie lekarzy: liczba aktywnych hospitalizacji
IF OBJECT_ID(N'dbo.vw_ObciazenieLekarzy', N'V') IS NOT NULL DROP VIEW dbo.vw_ObciazenieLekarzy;
GO
CREATE VIEW dbo.vw_ObciazenieLekarzy
AS
SELECT
    lek.OsobaID AS LekarzID,
    o.Imie,
    o.Nazwisko,
    lek.Specjalizacja,
    lek.NrPWZ,
    SUM(CASE WHEN h.HospitalizacjaID IS NOT NULL THEN 1 ELSE 0 END) AS LiczbaAktywnychHospitalizacji
FROM dbo.Lekarz AS lek
INNER JOIN dbo.Osoba AS o ON o.OsobaID = lek.OsobaID
LEFT JOIN dbo.Hospitalizacja AS h
    ON h.LekarzID = lek.OsobaID
   AND h.DataWypisu IS NULL
WHERE lek.Aktywny = 1
GROUP BY lek.OsobaID, o.Imie, o.Nazwisko, lek.Specjalizacja, lek.NrPWZ;
GO

-- Najczęstsze rozpoznania (diagnozy główne)
IF OBJECT_ID(N'dbo.vw_NajczestszeRozpoznania', N'V') IS NOT NULL DROP VIEW dbo.vw_NajczestszeRozpoznania;
GO
CREATE VIEW dbo.vw_NajczestszeRozpoznania
AS
SELECT
    d.KodICD10,
    ch.Nazwa,
    COUNT(*) AS LiczbaDiagnoz
FROM dbo.Diagnoza AS d
INNER JOIN dbo.Choroba AS ch ON ch.KodICD10 = d.KodICD10
WHERE d.Typ = N'glowna'
GROUP BY d.KodICD10, ch.Nazwa;
GO

-- Grafik dyżurów z danymi osoby i oddziału
IF OBJECT_ID(N'dbo.vw_GrafikDyzurow', N'V') IS NOT NULL DROP VIEW dbo.vw_GrafikDyzurow;
GO
CREATE VIEW dbo.vw_GrafikDyzurow
AS
SELECT
    d.DyzurID,
    d.OsobaID,
    o.Imie,
    o.Nazwisko,
    CASE
        WHEN lek.OsobaID IS NOT NULL THEN N'Lekarz'
        WHEN pie.OsobaID IS NOT NULL THEN N'Pielegniarka'
        ELSE N'Inna'
    END AS Rola,
    od.OddzialID,
    od.Nazwa AS Oddzial,
    d.DataOd,
    d.DataDo
FROM dbo.Dyzur AS d
INNER JOIN dbo.Osoba AS o ON o.OsobaID = d.OsobaID
INNER JOIN dbo.Oddzial AS od ON od.OddzialID = d.OddzialID
LEFT JOIN dbo.Lekarz AS lek ON lek.OsobaID = d.OsobaID
LEFT JOIN dbo.Pielegniarka AS pie ON pie.OsobaID = d.OsobaID;
GO

PRINT N'04_widoki_funkcje.sql: funkcje i widoki utworzone.';
GO
