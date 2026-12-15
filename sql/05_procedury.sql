-- =============================================================================
-- 05_procedury.sql
-- 6 procedur składowanych: przyjęcie, przeniesienie, diagnoza, lek, wypis, raport.
-- =============================================================================
USE Szpital;


GO
-- Przyjmuje pacjenta: hospitalizacja + pierwsze łóżko
IF OBJECT_ID(N'dbo.sp_PrzyjmijPacjenta', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_PrzyjmijPacjenta;


GO
CREATE PROCEDURE dbo.sp_PrzyjmijPacjenta
@PacjentID INT, @LekarzID INT, @LozkoID INT, @TrybPrzyjecia NVARCHAR (20), @DataPrzyjecia DATETIME2 (0)=NULL, @HospitalizacjaID INT=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @PacjentID IS NULL
           OR NOT EXISTS (SELECT 1
                          FROM   dbo.Pacjent
                          WHERE  OsobaID = @PacjentID)
            THROW 50001, N'Nieprawidłowy PacjentID.', 1;
        IF @LekarzID IS NULL
           OR NOT EXISTS (SELECT 1
                          FROM   dbo.Lekarz
                          WHERE  OsobaID = @LekarzID
                                 AND Aktywny = 1)
            THROW 50002, N'Nieprawidłowy lub nieaktywny LekarzID.', 1;
        IF @LozkoID IS NULL
           OR NOT EXISTS (SELECT 1
                          FROM   dbo.Lozko
                          WHERE  LozkoID = @LozkoID
                                 AND Sprawne = 1)
            THROW 50003, N'Nieprawidłowe lub niesprawne łóżko.', 1;
        IF @TrybPrzyjecia NOT IN (N'planowy', N'nagly')
            THROW 50004, N'TrybPrzyjecia musi być planowy lub nagly.', 1;
        IF EXISTS (SELECT 1
                   FROM   dbo.Hospitalizacja
                   WHERE  PacjentID = @PacjentID
                          AND DataWypisu IS NULL)
            THROW 50005, N'Pacjent ma już aktywną hospitalizację.', 1;
        IF EXISTS (SELECT 1
                   FROM   dbo.HistoriaLozek
                   WHERE  LozkoID = @LozkoID
                          AND DataDo IS NULL)
            THROW 50006, N'Łóżko jest już zajęte.', 1;
        DECLARE @Data AS DATETIME2 (0) = ISNULL(@DataPrzyjecia, SYSDATETIME());
        INSERT  INTO dbo.Hospitalizacja (
            PacjentID,
            LekarzID,
            DataPrzyjecia,
            DataWypisu,
            TrybPrzyjecia,
            Status
        )
        VALUES                          (@PacjentID, @LekarzID, @Data, NULL, @TrybPrzyjecia, N'przyjety');
        SET @HospitalizacjaID = SCOPE_IDENTITY();
        INSERT  INTO dbo.HistoriaLozek (
            HospitalizacjaID,
            LozkoID,
            DataOd,
            DataDo
        )
        VALUES                         (@HospitalizacjaID, @LozkoID, @Data, NULL);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        THROW;
    END CATCH
END


GO
-- Przenosi pacjenta na inne łóżko (zamyka stary wpis przez trigger INSTEAD OF / bezpośrednio)
IF OBJECT_ID(N'dbo.sp_PrzeniesPacjenta', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_PrzeniesPacjenta;


GO
CREATE PROCEDURE dbo.sp_PrzeniesPacjenta
@HospitalizacjaID INT, @NoweLozkoID INT, @DataPrzeniesienia DATETIME2 (0)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @HospitalizacjaID IS NULL
           OR NOT EXISTS (SELECT 1
                          FROM   dbo.Hospitalizacja
                          WHERE  HospitalizacjaID = @HospitalizacjaID
                                 AND DataWypisu IS NULL)
            THROW 50010, N'Brak aktywnej hospitalizacji o podanym ID.', 1;
        IF @NoweLozkoID IS NULL
           OR NOT EXISTS (SELECT 1
                          FROM   dbo.Lozko
                          WHERE  LozkoID = @NoweLozkoID
                                 AND Sprawne = 1)
            THROW 50011, N'Nieprawidłowe lub niesprawne łóżko docelowe.', 1;
        IF EXISTS (SELECT 1
                   FROM   dbo.HistoriaLozek
                   WHERE  LozkoID = @NoweLozkoID
                          AND DataDo IS NULL)
            THROW 50012, N'Łóżko docelowe jest już zajęte.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.HistoriaLozek
                       WHERE  HospitalizacjaID = @HospitalizacjaID
                              AND DataDo IS NULL)
            THROW 50013, N'Hospitalizacja nie ma otwartego przypisania łóżka.', 1;
        DECLARE @Data AS DATETIME2 (0) = ISNULL(@DataPrzeniesienia, SYSDATETIME());
        DECLARE @DataOdLozka AS DATETIME2 (0);
        SELECT @DataOdLozka = DataOd
        FROM   dbo.HistoriaLozek
        WHERE  HospitalizacjaID = @HospitalizacjaID
               AND DataDo IS NULL;
        -- Ta sama sekunda co otwarte DataOd → naruszenie CK_HistoriaLozek_Daty przy zamknięciu
        IF @Data <= @DataOdLozka
            SET @Data = DATEADD(SECOND, 1, @DataOdLozka);
        -- INSERT nowego wpisu; trigger INSTEAD OF zamyka poprzedni (po etapie 6).
        -- Przed triggerami: zamknięcie ręczne poniżej, gdy trigger jeszcze nie istnieje.
        IF OBJECT_ID(N'dbo.trg_HistoriaLozek_Przeniesienie', N'TR') IS NULL
            BEGIN
                UPDATE dbo.HistoriaLozek
                SET    DataDo = @Data
                WHERE  HospitalizacjaID = @HospitalizacjaID
                       AND DataDo IS NULL;
                INSERT  INTO dbo.HistoriaLozek (
                    HospitalizacjaID,
                    LozkoID,
                    DataOd,
                    DataDo
                )
                VALUES                         (@HospitalizacjaID, @NoweLozkoID, @Data, NULL);
            END
        ELSE
            BEGIN
                INSERT  INTO dbo.HistoriaLozek (
                    HospitalizacjaID,
                    LozkoID,
                    DataOd,
                    DataDo
                )
                VALUES                         (@HospitalizacjaID, @NoweLozkoID, @Data, NULL);
            END
        UPDATE dbo.Hospitalizacja
        SET    Status = N'leczony'
        WHERE  HospitalizacjaID = @HospitalizacjaID
               AND Status = N'przyjety';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        THROW;
    END CATCH
END


GO
-- Dodaje diagnozę do hospitalizacji
IF OBJECT_ID(N'dbo.sp_DodajDiagnoze', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_DodajDiagnoze;


GO
CREATE PROCEDURE dbo.sp_DodajDiagnoze
@HospitalizacjaID INT, @KodICD10 NVARCHAR (10), @LekarzID INT, @Typ NVARCHAR (20), @DataOd DATETIME2 (0)=NULL, @DiagnozaID INT=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Hospitalizacja
                       WHERE  HospitalizacjaID = @HospitalizacjaID
                              AND DataWypisu IS NULL)
            THROW 50020, N'Brak aktywnej hospitalizacji.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Choroba
                       WHERE  KodICD10 = @KodICD10)
            THROW 50021, N'Nieznany kod ICD-10.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Lekarz
                       WHERE  OsobaID = @LekarzID
                              AND Aktywny = 1)
            THROW 50022, N'Nieprawidłowy lekarz.', 1;
        IF @Typ NOT IN (N'glowna', N'wspolistniejaca')
            THROW 50023, N'Typ diagnozy musi być glowna lub wspolistniejaca.', 1;
        DECLARE @Data AS DATETIME2 (0) = ISNULL(@DataOd, SYSDATETIME());
        INSERT  INTO dbo.Diagnoza (
            HospitalizacjaID,
            KodICD10,
            LekarzID,
            Typ,
            DataOd,
            DataDo
        )
        VALUES                    (@HospitalizacjaID, @KodICD10, @LekarzID, @Typ, @Data, NULL);
        SET @DiagnozaID = SCOPE_IDENTITY();
        UPDATE dbo.Hospitalizacja
        SET    Status = N'leczony'
        WHERE  HospitalizacjaID = @HospitalizacjaID
               AND Status = N'przyjety';
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        THROW;
    END CATCH
END


GO
-- Rejestruje podanie leku (stan magazynowy zmniejsza trigger po etapie 6)
IF OBJECT_ID(N'dbo.sp_PodajLek', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_PodajLek;


GO
CREATE PROCEDURE dbo.sp_PodajLek
@HospitalizacjaID INT, @LekID INT, @PielegniarkaID INT, @Dawka NVARCHAR (50), @Ilosc INT, @DataPodania DATETIME2 (0)=NULL, @PodanieID INT=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Hospitalizacja
                       WHERE  HospitalizacjaID = @HospitalizacjaID
                              AND DataWypisu IS NULL)
            THROW 50030, N'Brak aktywnej hospitalizacji.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Lek
                       WHERE  LekID = @LekID)
            THROW 50031, N'Nieznany lek.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Pielegniarka
                       WHERE  OsobaID = @PielegniarkaID
                              AND Aktywny = 1)
            THROW 50032, N'Nieprawidłowa pielęgniarka.', 1;
        IF @Ilosc IS NULL
           OR @Ilosc <= 0
            THROW 50033, N'Ilość musi być większa od zera.', 1;
        IF @Dawka IS NULL
           OR LTRIM(RTRIM(@Dawka)) = N''
            THROW 50034, N'Dawka jest wymagana.', 1;
        DECLARE @Stan AS INT;
        SELECT @Stan = StanMagazynowy
        FROM   dbo.Lek
        WHERE  LekID = @LekID;
        IF @Stan < @Ilosc
            THROW 50035, N'Brak wystarczającej ilości leku na stanie.', 1;
        DECLARE @Data AS DATETIME2 (0) = ISNULL(@DataPodania, SYSDATETIME());
        INSERT  INTO dbo.PodanieLeku (
            HospitalizacjaID,
            LekID,
            PielegniarkaID,
            DataPodania,
            Dawka,
            Ilosc
        )
        VALUES                       (@HospitalizacjaID, @LekID, @PielegniarkaID, @Data, @Dawka, @Ilosc);
        SET @PodanieID = SCOPE_IDENTITY();
        -- Przed triggerem trg_PodanieLeku_Stan zmniejszamy stan tutaj
        IF OBJECT_ID(N'dbo.trg_PodanieLeku_Stan', N'TR') IS NULL
            BEGIN
                UPDATE dbo.Lek
                SET    StanMagazynowy = StanMagazynowy - @Ilosc
                WHERE  LekID = @LekID;
            END
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        THROW;
    END CATCH
END


GO
-- Wypisuje pacjenta: DataWypisu + status; trigger domyka łóżko i wymaga diagnozy głównej
IF OBJECT_ID(N'dbo.sp_WypiszPacjenta', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_WypiszPacjenta;


GO
CREATE PROCEDURE dbo.sp_WypiszPacjenta
@HospitalizacjaID INT, @DataWypisu DATETIME2 (0)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Hospitalizacja
                       WHERE  HospitalizacjaID = @HospitalizacjaID
                              AND DataWypisu IS NULL)
            THROW 50040, N'Brak aktywnej hospitalizacji do wypisu.', 1;
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Diagnoza
                       WHERE  HospitalizacjaID = @HospitalizacjaID
                              AND Typ = N'glowna'
                              AND DataDo IS NULL)
            THROW 50041, N'Wypis wymaga otwartej diagnozy głównej.', 1;
        DECLARE @Data AS DATETIME2 (0) = ISNULL(@DataWypisu, SYSDATETIME());
        DECLARE @DataPrzyjecia AS DATETIME2 (0);
        DECLARE @MinGranica AS DATETIME2 (0);
        SELECT @DataPrzyjecia = DataPrzyjecia
        FROM   dbo.Hospitalizacja
        WHERE  HospitalizacjaID = @HospitalizacjaID;
        IF @Data < @DataPrzyjecia
            THROW 50042, N'Data wypisu nie może być wcześniejsza niż data przyjęcia.', 1;
        -- DATETIME2(0): ta sama sekunda co DataOd łóżka/diagnozy narusza CK_*_Daty (wymaga DataDo > DataOd)
        SELECT @MinGranica = MAX(g.Granica)
        FROM   (
                   SELECT @DataPrzyjecia AS Granica
                   UNION ALL
                   SELECT hl.DataOd
                   FROM   dbo.HistoriaLozek AS hl
                   WHERE  hl.HospitalizacjaID = @HospitalizacjaID
                          AND hl.DataDo IS NULL
                   UNION ALL
                   SELECT dg.DataOd
                   FROM   dbo.Diagnoza AS dg
                   WHERE  dg.HospitalizacjaID = @HospitalizacjaID
                          AND dg.DataDo IS NULL
               ) AS g;
        IF @Data <= @MinGranica
            SET @Data = DATEADD(SECOND, 1, @MinGranica);
        UPDATE dbo.Hospitalizacja
        SET    DataWypisu = @Data,
               Status     = N'wypisany'
        WHERE  HospitalizacjaID = @HospitalizacjaID;
        -- Przed triggerem wypisu: zamknij łóżko i diagnozy
        IF OBJECT_ID(N'dbo.trg_Hospitalizacja_Wypis', N'TR') IS NULL
            BEGIN
                UPDATE dbo.HistoriaLozek
                SET    DataDo = @Data
                WHERE  HospitalizacjaID = @HospitalizacjaID
                       AND DataDo IS NULL;
                UPDATE dbo.Diagnoza
                SET    DataDo = @Data
                WHERE  HospitalizacjaID = @HospitalizacjaID
                       AND DataDo IS NULL;
            END
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        THROW;
    END CATCH
END


GO
-- Raport oddziału: zajętość, obecni pacjenci, dyżury dnia
IF OBJECT_ID(N'dbo.sp_RaportOddzialu', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_RaportOddzialu;


GO
CREATE PROCEDURE dbo.sp_RaportOddzialu
@OddzialID INT, @NaDzien DATE=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1
                       FROM   dbo.Oddzial
                       WHERE  OddzialID = @OddzialID)
            THROW 50050, N'Nieprawidłowy OddzialID.', 1;
        DECLARE @D AS DATE = ISNULL(@NaDzien, CAST (SYSDATETIME() AS DATE));
        SELECT o.OddzialID,
               o.Nazwa,
               o.Pietro,
               ord.Imie + N' ' + ord.Nazwisko AS Ordynator
        FROM   dbo.Oddzial AS o
               LEFT OUTER JOIN
               dbo.Osoba AS ord
               ON ord.OsobaID = o.OrdynatorID
        WHERE  o.OddzialID = @OddzialID;
        SELECT *
        FROM   dbo.vw_ZajetoscOddzialow
        WHERE  OddzialID = @OddzialID;
        SELECT *
        FROM   dbo.fn_WolneLozka(@OddzialID);
        SELECT op.*
        FROM   dbo.vw_ObecniPacjenci AS op
        WHERE  op.Oddzial = (SELECT Nazwa
                             FROM   dbo.Oddzial
                             WHERE  OddzialID = @OddzialID);
        SELECT *
        FROM   dbo.vw_GrafikDyzurow
        WHERE  OddzialID = @OddzialID
               AND CAST (DataOd AS DATE) <= @D
               AND CAST (DataDo AS DATE) >= @D;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END


GO
PRINT N'05_procedury.sql: procedury utworzone.';