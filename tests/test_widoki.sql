-- =============================================================================
-- tests/test_widoki.sql
-- Po jednym SELECT na każdą funkcję i widok (po etapach 3–4).
-- =============================================================================

USE Szpital;
GO

PRINT N'=== fn_Wiek ===';
SELECT dbo.fn_Wiek(CAST('1990-01-01' AS DATE), CAST('2026-01-01' AS DATE)) AS Wiek;
GO

PRINT N'=== fn_CzasPobytu ===';
SELECT dbo.fn_CzasPobytu('2026-10-01 08:00', '2026-10-05 08:00') AS Dni;
GO

PRINT N'=== fn_WolneLozka ===';
SELECT * FROM dbo.fn_WolneLozka(1);
GO

PRINT N'=== fn_HistoriaLozekPacjenta ===';
SELECT * FROM dbo.fn_HistoriaLozekPacjenta(1);
GO

PRINT N'=== vw_ObecniPacjenci ===';
SELECT * FROM dbo.vw_ObecniPacjenci;
GO

PRINT N'=== vw_ZajetoscOddzialow ===';
SELECT * FROM dbo.vw_ZajetoscOddzialow;
GO

PRINT N'=== vw_WolneLozka ===';
SELECT TOP 20 * FROM dbo.vw_WolneLozka;
GO

PRINT N'=== vw_HistoriaPacjenta ===';
SELECT TOP 50 * FROM dbo.vw_HistoriaPacjenta WHERE PacjentID = 1;
GO

PRINT N'=== vw_ObciazenieLekarzy ===';
SELECT * FROM dbo.vw_ObciazenieLekarzy;
GO

PRINT N'=== vw_NajczestszeRozpoznania ===';
SELECT * FROM dbo.vw_NajczestszeRozpoznania;
GO

PRINT N'=== vw_GrafikDyzurow ===';
SELECT * FROM dbo.vw_GrafikDyzurow;
GO
