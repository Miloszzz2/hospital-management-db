-- =============================================================================
-- tests/test_procedury.sql
-- Dla każdej procedury: przypadek poprawny i co najmniej jeden błędny.
-- =============================================================================

USE Szpital;
GO

SET NOCOUNT ON;

/* ---------- sp_PrzyjmijPacjenta ---------- */
PRINT N'--- sp_PrzyjmijPacjenta: OK ---';
BEGIN TRY
    DECLARE @HospID INT;
    -- Pacjent 6 bez aktywnej hospitalizacji; wolne łóżko 7
    EXEC dbo.sp_PrzyjmijPacjenta
        @PacjentID = 6,
        @LekarzID = 21,
        @LozkoID = 7,
        @TrybPrzyjecia = N'planowy',
        @HospitalizacjaID = @HospID OUTPUT;
    PRINT N'OK HospitalizacjaID=' + CAST(@HospID AS NVARCHAR(20));
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_PrzyjmijPacjenta: zajęte łóżko (błąd) ---';
BEGIN TRY
    DECLARE @HospID2 INT;
    EXEC dbo.sp_PrzyjmijPacjenta
        @PacjentID = 7,
        @LekarzID = 21,
        @LozkoID = 7, -- zajęte powyżej lub przez dane
        @TrybPrzyjecia = N'nagly',
        @HospitalizacjaID = @HospID2 OUTPUT;
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- sp_PrzeniesPacjenta ---------- */
PRINT N'--- sp_PrzeniesPacjenta: OK ---';
BEGIN TRY
    DECLARE @Hid INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    -- wolne łóżko np. 8 jest niesprawne; użyj 12 jeśli wolne
    DECLARE @Wolne INT = (SELECT TOP 1 LozkoID FROM dbo.vw_WolneLozka WHERE OddzialID = 2);
    IF @Hid IS NOT NULL AND @Wolne IS NOT NULL
        EXEC dbo.sp_PrzeniesPacjenta @HospitalizacjaID = @Hid, @NoweLozkoID = @Wolne;
    PRINT N'OK przeniesienie';
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_PrzeniesPacjenta: zajęte łóżko (błąd) ---';
BEGIN TRY
    DECLARE @Hid2 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    DECLARE @Zajete INT = (
        SELECT TOP 1 LozkoID FROM dbo.HistoriaLozek WHERE DataDo IS NULL
          AND HospitalizacjaID <> @Hid2
    );
    EXEC dbo.sp_PrzeniesPacjenta @HospitalizacjaID = @Hid2, @NoweLozkoID = @Zajete;
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- sp_DodajDiagnoze ---------- */
PRINT N'--- sp_DodajDiagnoze: OK ---';
BEGIN TRY
    DECLARE @Hid3 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    DECLARE @Did INT;
    EXEC dbo.sp_DodajDiagnoze
        @HospitalizacjaID = @Hid3,
        @KodICD10 = N'I10',
        @LekarzID = 21,
        @Typ = N'glowna',
        @DiagnozaID = @Did OUTPUT;
    PRINT N'OK DiagnozaID=' + CAST(@Did AS NVARCHAR(20));
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_DodajDiagnoze: zły kod (błąd) ---';
BEGIN TRY
    DECLARE @Hid4 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    EXEC dbo.sp_DodajDiagnoze
        @HospitalizacjaID = @Hid4,
        @KodICD10 = N'XXXX',
        @LekarzID = 21,
        @Typ = N'glowna';
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- sp_PodajLek ---------- */
PRINT N'--- sp_PodajLek: OK ---';
BEGIN TRY
    DECLARE @Hid5 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    DECLARE @Pid INT;
    EXEC dbo.sp_PodajLek
        @HospitalizacjaID = @Hid5,
        @LekID = 10,
        @PielegniarkaID = 24,
        @Dawka = N'500 mg',
        @Ilosc = 2,
        @PodanieID = @Pid OUTPUT;
    PRINT N'OK PodanieID=' + CAST(@Pid AS NVARCHAR(20));
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_PodajLek: brak na stanie (błąd) ---';
BEGIN TRY
    DECLARE @Hid6 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    EXEC dbo.sp_PodajLek
        @HospitalizacjaID = @Hid6,
        @LekID = 10,
        @PielegniarkaID = 24,
        @Dawka = N'500 mg',
        @Ilosc = 999999;
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- sp_WypiszPacjenta ---------- */
PRINT N'--- sp_WypiszPacjenta: OK ---';
BEGIN TRY
    DECLARE @Hid7 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE PacjentID = 6 AND DataWypisu IS NULL);
    EXEC dbo.sp_WypiszPacjenta @HospitalizacjaID = @Hid7;
    PRINT N'OK wypis';
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_WypiszPacjenta: bez diagnozy głównej (błąd) ---';
BEGIN TRY
    -- Przyjmij pacjenta 7 bez diagnozy, potem wypisz
    DECLARE @HospNoDiag INT;
    DECLARE @Wolne2 INT = (SELECT TOP 1 LozkoID FROM dbo.vw_WolneLozka);
    EXEC dbo.sp_PrzyjmijPacjenta
        @PacjentID = 7,
        @LekarzID = 21,
        @LozkoID = @Wolne2,
        @TrybPrzyjecia = N'planowy',
        @HospitalizacjaID = @HospNoDiag OUTPUT;
    EXEC dbo.sp_WypiszPacjenta @HospitalizacjaID = @HospNoDiag;
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
    -- sprzątanie: pacjent 7 może zostać przyjęty — zostawiamy do ręcznego wypisu z diagnozą
END CATCH
GO

/* ---------- sp_RaportOddzialu ---------- */
PRINT N'--- sp_RaportOddzialu: OK ---';
BEGIN TRY
    EXEC dbo.sp_RaportOddzialu @OddzialID = 1;
END TRY
BEGIN CATCH
    PRINT N'UNEXPECTED: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- sp_RaportOddzialu: zły oddział (błąd) ---';
BEGIN TRY
    EXEC dbo.sp_RaportOddzialu @OddzialID = 999;
    PRINT N'FAIL: oczekiwano błędu';
END TRY
BEGIN CATCH
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'test_procedury.sql zakończony.';
GO
