-- =============================================================================
-- tests/test_triggery.sql
-- Test każdego wyzwalacza, także INSERT ... SELECT (wiele wierszy).
-- =============================================================================

USE Szpital;
GO

SET NOCOUNT ON;
SET XACT_ABORT OFF;

/* ---------- trg_HistoriaLozek_Przeniesienie (multi-row) ---------- */
PRINT N'--- trg_HistoriaLozek_Przeniesienie: przeniesienie 2 pacjentów ---';
BEGIN TRY
    BEGIN TRAN;

    -- Upewnij się, że mamy 2 aktywne hospitalizacje do przeniesienia i 2 wolne łóżka
    DECLARE @H1 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.vw_ObecniPacjenci ORDER BY HospitalizacjaID);
    DECLARE @H2 INT = (SELECT HospitalizacjaID FROM (
        SELECT HospitalizacjaID, ROW_NUMBER() OVER (ORDER BY HospitalizacjaID) AS rn
        FROM dbo.vw_ObecniPacjenci
    ) x WHERE rn = 2);

    DECLARE @L1 INT, @L2 INT;
    SELECT @L1 = MIN(LozkoID), @L2 = MAX(LozkoID)
    FROM (
        SELECT TOP 2 LozkoID FROM dbo.vw_WolneLozka ORDER BY LozkoID
    ) w;

    IF @H1 IS NULL OR @H2 IS NULL OR @L1 IS NULL OR @L2 IS NULL OR @L1 = @L2
        THROW 50999, N'Za mało danych do testu przeniesienia multi-row.', 1;

    DECLARE @Teraz DATETIME2(0) = SYSDATETIME();

    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    SELECT v.HospitalizacjaID, v.LozkoID, @Teraz, NULL
    FROM (VALUES (@H1, @L1), (@H2, @L2)) AS v(HospitalizacjaID, LozkoID);

    PRINT N'OK multi-row przeniesienie';
    ROLLBACK TRAN; -- nie zaśmiecamy bazy
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'BŁĄD przeniesienia: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- trg_HistoriaLozek_Przeniesienie: zajęte łóżko (błąd) ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @H INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.vw_ObecniPacjenci);
    DECLARE @Zajete INT = (
        SELECT TOP 1 hl.LozkoID
        FROM dbo.HistoriaLozek AS hl
        WHERE hl.DataDo IS NULL AND hl.HospitalizacjaID <> @H
    );
    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    VALUES (@H, @Zajete, SYSDATETIME(), NULL);
    PRINT N'FAIL: oczekiwano błędu zajętego łóżka';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- trg_Diagnoza_Glowna ---------- */
PRINT N'--- trg_Diagnoza_Glowna: nowa główna zamyka starą ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE DataWypisu IS NULL);
    DECLARE @Lek INT = (SELECT LekarzID FROM dbo.Hospitalizacja WHERE HospitalizacjaID = @Hosp);

    INSERT INTO dbo.Diagnoza (HospitalizacjaID, KodICD10, LekarzID, Typ, DataOd, DataDo)
    VALUES (@Hosp, N'R55', @Lek, N'glowna', DATEADD(MINUTE, 1, SYSDATETIME()), NULL);

    IF EXISTS (
        SELECT 1 FROM dbo.Diagnoza
        WHERE HospitalizacjaID = @Hosp AND Typ = N'glowna' AND DataDo IS NULL
        HAVING COUNT(*) > 1
    )
        THROW 50998, N'Pozostało więcej niż jedna otwarta diagnoza główna.', 1;

    PRINT N'OK zamknięcie poprzedniej głównej';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'BŁĄD diagnozy: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- trg_Dyzur_Nakladanie (multi-row) ---------- */
PRINT N'--- trg_Dyzur_Nakladanie: nakładanie (błąd) ---';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Dyzur (OsobaID, OddzialID, DataOd, DataDo)
    VALUES
        (16, 1, '2026-11-01 08:00', '2026-11-01 16:00'),
        (16, 1, '2026-11-01 12:00', '2026-11-01 20:00'); -- nakłada się
    PRINT N'FAIL: oczekiwano błędu nakładania';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- trg_Dyzur_Nakladanie: OK multi-row bez nakładania ---';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Dyzur (OsobaID, OddzialID, DataOd, DataDo)
    VALUES
        (22, 1, '2026-11-10 08:00', '2026-11-10 16:00'),
        (22, 2, '2026-11-11 08:00', '2026-11-11 16:00');
    PRINT N'OK dyżury bez nakładania';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- trg_PodanieLeku_Stan ---------- */
PRINT N'--- trg_PodanieLeku_Stan: zmniejszenie stanu multi-row ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp2 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE DataWypisu IS NULL);
    DECLARE @StanPrzed INT = (SELECT StanMagazynowy FROM dbo.Lek WHERE LekID = 11);

    INSERT INTO dbo.PodanieLeku (HospitalizacjaID, LekID, PielegniarkaID, DataPodania, Dawka, Ilosc)
    SELECT @Hosp2, 11, v.PielegniarkaID, SYSDATETIME(), N'200 mg', 1
    FROM (VALUES (24), (25)) AS v(PielegniarkaID);

    DECLARE @StanPo INT = (SELECT StanMagazynowy FROM dbo.Lek WHERE LekID = 11);
    IF @StanPo <> @StanPrzed - 2
        THROW 50997, N'Stan magazynowy nie zmniejszył się o 2.', 1;

    PRINT N'OK stan magazynowy';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'BŁĄD stanu: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- trg_PodanieLeku_Stan: brak leku (błąd) ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp3 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.Hospitalizacja WHERE DataWypisu IS NULL);
    INSERT INTO dbo.PodanieLeku (HospitalizacjaID, LekID, PielegniarkaID, DataPodania, Dawka, Ilosc)
    VALUES (@Hosp3, 11, 24, SYSDATETIME(), N'200 mg', 999999);
    PRINT N'FAIL: oczekiwano błędu braku stanu';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- trg_Hospitalizacja_Wypis ---------- */
PRINT N'--- trg_Hospitalizacja_Wypis: OK z diagnozą ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp4 INT;
    DECLARE @Wolne INT = (SELECT TOP 1 LozkoID FROM dbo.vw_WolneLozka);
    -- pacjent 8: upewnij się że nieaktywny; jeśli aktywny — użyj innego
    DECLARE @Pac INT = (
        SELECT TOP 1 p.OsobaID
        FROM dbo.Pacjent p
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Hospitalizacja h
            WHERE h.PacjentID = p.OsobaID AND h.DataWypisu IS NULL
        )
    );

    INSERT INTO dbo.Hospitalizacja (PacjentID, LekarzID, DataPrzyjecia, DataWypisu, TrybPrzyjecia, Status)
    VALUES (@Pac, 21, SYSDATETIME(), NULL, N'planowy', N'przyjety');
    SET @Hosp4 = SCOPE_IDENTITY();

    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    VALUES (@Hosp4, @Wolne, SYSDATETIME(), NULL);

    INSERT INTO dbo.Diagnoza (HospitalizacjaID, KodICD10, LekarzID, Typ, DataOd, DataDo)
    VALUES (@Hosp4, N'A09', 21, N'glowna', SYSDATETIME(), NULL);

    UPDATE dbo.Hospitalizacja
    SET DataWypisu = SYSDATETIME(), Status = N'wypisany'
    WHERE HospitalizacjaID = @Hosp4;

    IF EXISTS (SELECT 1 FROM dbo.HistoriaLozek WHERE HospitalizacjaID = @Hosp4 AND DataDo IS NULL)
        THROW 50996, N'Łóżko nie zostało zamknięte przy wypisie.', 1;

    PRINT N'OK wypis trigger';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'BŁĄD wypisu: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'--- trg_Hospitalizacja_Wypis: bez diagnozy (błąd) ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp5 INT;
    DECLARE @Wolne2 INT = (SELECT TOP 1 LozkoID FROM dbo.vw_WolneLozka);
    DECLARE @Pac2 INT = (
        SELECT TOP 1 p.OsobaID
        FROM dbo.Pacjent p
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Hospitalizacja h
            WHERE h.PacjentID = p.OsobaID AND h.DataWypisu IS NULL
        )
    );

    INSERT INTO dbo.Hospitalizacja (PacjentID, LekarzID, DataPrzyjecia, DataWypisu, TrybPrzyjecia, Status)
    VALUES (@Pac2, 21, SYSDATETIME(), NULL, N'planowy', N'przyjety');
    SET @Hosp5 = SCOPE_IDENTITY();

    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    VALUES (@Hosp5, @Wolne2, SYSDATETIME(), NULL);

    UPDATE dbo.Hospitalizacja
    SET DataWypisu = SYSDATETIME(), Status = N'wypisany'
    WHERE HospitalizacjaID = @Hosp5;

    PRINT N'FAIL: oczekiwano błędu braku diagnozy';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

/* ---------- trg_Hospitalizacja_BlokadaUsuniecia ---------- */
PRINT N'--- trg_Hospitalizacja_BlokadaUsuniecia: błąd przy historii ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Hosp6 INT = (SELECT TOP 1 HospitalizacjaID FROM dbo.HistoriaLozek);
    DELETE FROM dbo.Hospitalizacja WHERE HospitalizacjaID = @Hosp6;
    PRINT N'FAIL: oczekiwano blokady usunięcia';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT N'OCZEKIWANY BŁĄD: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'test_triggery.sql zakończony.';
GO
