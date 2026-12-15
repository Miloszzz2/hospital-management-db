-- =============================================================================
-- 09_zapytania.sql
-- Typowe zapytania demonstracyjne z krótkim opisem po polsku.
-- =============================================================================

USE Szpital;
GO

-- 1) Aktywni pacjenci w szpitalu
SELECT * FROM dbo.vw_ObecniPacjenci
ORDER BY DataPrzyjecia;
GO

-- 2) Wolne łóżka na oddziale Kardiologia (OddzialID = 1)
SELECT * FROM dbo.fn_WolneLozka(1);
GO

-- 3) Pełna historia pacjenta (np. Anna Kowalska, PacjentID = 1)
SELECT *
FROM dbo.vw_HistoriaPacjenta
WHERE PacjentID = 1
ORDER BY DataPrzyjecia, LozkoOd, DiagnozaOd;
GO

-- 4) Historia łóżek pacjenta (funkcja TVF)
SELECT * FROM dbo.fn_HistoriaLozekPacjenta(1)
ORDER BY DataPrzyjecia, DataOd;
GO

-- 5) Obłożenie oddziałów
SELECT * FROM dbo.vw_ZajetoscOddzialow
ORDER BY ProcentZajecia DESC;
GO

-- 6) Statystyka diagnoz (najczęstsze rozpoznania główne)
SELECT * FROM dbo.vw_NajczestszeRozpoznania
ORDER BY LiczbaDiagnoz DESC;
GO

-- 7) Obciążenie lekarzy
SELECT * FROM dbo.vw_ObciazenieLekarzy
ORDER BY LiczbaAktywnychHospitalizacji DESC;
GO

-- 8) Grafik dyżurów
SELECT * FROM dbo.vw_GrafikDyzurow
ORDER BY DataOd;
GO

-- 9) Wywołanie procedury raportu oddziału
EXEC dbo.sp_RaportOddzialu @OddzialID = 1;
GO

-- 10) Zapytanie temporalne: historia stanu leku
SELECT LekID, Nazwa, StanMagazynowy, ValidFrom, ValidTo
FROM dbo.Lek FOR SYSTEM_TIME ALL
WHERE LekID = 1
ORDER BY ValidFrom;
GO

-- 11) Wiek i czas pobytu (funkcje skalarne)
SELECT
    o.Imie,
    o.Nazwisko,
    dbo.fn_Wiek(o.DataUrodzenia, CAST(SYSDATETIME() AS DATE)) AS Wiek,
    h.HospitalizacjaID,
    dbo.fn_CzasPobytu(h.DataPrzyjecia, h.DataWypisu) AS DniPobytu
FROM dbo.Hospitalizacja AS h
INNER JOIN dbo.Osoba AS o ON o.OsobaID = h.PacjentID
WHERE h.DataWypisu IS NULL;
GO
