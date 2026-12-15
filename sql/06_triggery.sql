-- =============================================================================
-- 06_triggery.sql
-- 6 wyzwalaczy set-based (inserted/deleted). Bez założenia jednego wiersza.
-- =============================================================================

USE Szpital;
GO

-- INSTEAD OF INSERT: zamyka poprzedni otwarty wpis hospitalizacji i wstawia nowy
IF OBJECT_ID(N'dbo.trg_HistoriaLozek_Przeniesienie', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_HistoriaLozek_Przeniesienie;
GO
CREATE TRIGGER dbo.trg_HistoriaLozek_Przeniesienie
ON dbo.HistoriaLozek
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- Walidacja: nowe łóżko nie może mieć już otwartego wpisu (innej hospitalizacji)
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.HistoriaLozek AS h
            ON h.LozkoID = i.LozkoID
           AND h.DataDo IS NULL
        WHERE NOT EXISTS (
            SELECT 1
            FROM inserted AS i2
            WHERE i2.HospitalizacjaID = h.HospitalizacjaID
              AND i2.LozkoID = h.LozkoID
              AND i2.DataOd = h.DataOd
        )
    )
    BEGIN
        ;THROW 50101, N'Trigger: łóżko jest już zajęte otwartym wpisem.', 1;
    END;

    -- Zamknięcie poprzednich otwartych wpisów (DataDo musi być > DataOd — DATETIME2(0))
    UPDATE h
    SET DataDo = CASE
                     WHEN i.DataOd > h.DataOd THEN i.DataOd
                     ELSE DATEADD(SECOND, 1, h.DataOd)
                 END
    FROM dbo.HistoriaLozek AS h
    INNER JOIN inserted AS i ON i.HospitalizacjaID = h.HospitalizacjaID
    WHERE h.DataDo IS NULL
      AND i.DataDo IS NULL;

    -- Jeśli DataDo nie jest NULL (historyczny insert), wstawiamy wprost
    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    SELECT i.HospitalizacjaID, i.LozkoID, i.DataOd, i.DataDo
    FROM inserted AS i
    WHERE i.DataDo IS NOT NULL;

    -- Otwarte wpisy: DataOd = moment zamknięcia poprzedniego (albo i.DataOd przy pierwszym zajęciu)
    INSERT INTO dbo.HistoriaLozek (HospitalizacjaID, LozkoID, DataOd, DataDo)
    SELECT
        i.HospitalizacjaID,
        i.LozkoID,
        COALESCE(prev.DataDo, i.DataOd),
        NULL
    FROM inserted AS i
    OUTER APPLY (
        SELECT TOP (1) h.DataDo
        FROM dbo.HistoriaLozek AS h
        WHERE h.HospitalizacjaID = i.HospitalizacjaID
          AND h.DataDo IS NOT NULL
        ORDER BY h.DataDo DESC, h.HistoriaLozkaID DESC
    ) AS prev
    WHERE i.DataDo IS NULL
      AND NOT EXISTS (
            SELECT 1
            FROM dbo.HistoriaLozek AS h
            WHERE h.HospitalizacjaID = i.HospitalizacjaID
              AND h.DataDo IS NULL
        );
END
GO

-- AFTER UPDATE: przy ustawieniu DataWypisu wymaga diagnozy głównej i zamyka łóżko + diagnozy
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_Wypis', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Hospitalizacja_Wypis;
GO
CREATE TRIGGER dbo.trg_Hospitalizacja_Wypis
ON dbo.Hospitalizacja
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN deleted AS d ON d.HospitalizacjaID = i.HospitalizacjaID
        WHERE i.DataWypisu IS NOT NULL
          AND d.DataWypisu IS NULL
    )
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN deleted AS d ON d.HospitalizacjaID = i.HospitalizacjaID
        WHERE i.DataWypisu IS NOT NULL
          AND d.DataWypisu IS NULL
          AND NOT EXISTS (
                SELECT 1
                FROM dbo.Diagnoza AS dg
                WHERE dg.HospitalizacjaID = i.HospitalizacjaID
                  AND dg.Typ = N'glowna'
                  AND (dg.DataDo IS NULL OR dg.DataDo >= i.DataWypisu)
            )
    )
    BEGIN
        ;THROW 50102, N'Trigger: wypis wymaga diagnozy głównej.', 1;
    END;

    -- DataDo > DataOd: przy tej samej sekundzie podbijamy o 1 s
    UPDATE hl
    SET DataDo = CASE
                     WHEN i.DataWypisu > hl.DataOd THEN i.DataWypisu
                     ELSE DATEADD(SECOND, 1, hl.DataOd)
                 END
    FROM dbo.HistoriaLozek AS hl
    INNER JOIN inserted AS i ON i.HospitalizacjaID = hl.HospitalizacjaID
    INNER JOIN deleted AS d ON d.HospitalizacjaID = i.HospitalizacjaID
    WHERE i.DataWypisu IS NOT NULL
      AND d.DataWypisu IS NULL
      AND hl.DataDo IS NULL;

    UPDATE dg
    SET DataDo = CASE
                     WHEN i.DataWypisu > dg.DataOd THEN i.DataWypisu
                     ELSE DATEADD(SECOND, 1, dg.DataOd)
                 END
    FROM dbo.Diagnoza AS dg
    INNER JOIN inserted AS i ON i.HospitalizacjaID = dg.HospitalizacjaID
    INNER JOIN deleted AS d ON d.HospitalizacjaID = i.HospitalizacjaID
    WHERE i.DataWypisu IS NOT NULL
      AND d.DataWypisu IS NULL
      AND dg.DataDo IS NULL;
END
GO

-- AFTER INSERT: nowa diagnoza główna zamyka poprzednią otwartą główną
IF OBJECT_ID(N'dbo.trg_Diagnoza_Glowna', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Diagnoza_Glowna;
GO
CREATE TRIGGER dbo.trg_Diagnoza_Glowna
ON dbo.Diagnoza
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted WHERE Typ = N'glowna')
        RETURN;

    UPDATE d
    SET DataDo = i.DataOd
    FROM dbo.Diagnoza AS d
    INNER JOIN inserted AS i
        ON i.HospitalizacjaID = d.HospitalizacjaID
       AND i.Typ = N'glowna'
    WHERE d.Typ = N'glowna'
      AND d.DataDo IS NULL
      AND d.DiagnozaID <> i.DiagnozaID
      AND i.DataOd > d.DataOd;
END
GO

-- AFTER INSERT/UPDATE: blokada nakładających się dyżurów tej samej osoby
IF OBJECT_ID(N'dbo.trg_Dyzur_Nakladanie', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Dyzur_Nakladanie;
GO
CREATE TRIGGER dbo.trg_Dyzur_Nakladanie
ON dbo.Dyzur
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.Dyzur AS d
            ON d.OsobaID = i.OsobaID
           AND d.DyzurID <> i.DyzurID
           AND i.DataOd < d.DataDo
           AND i.DataDo > d.DataOd
    )
    BEGIN
        ;THROW 50103, N'Trigger: dyżury tej samej osoby nakładają się w czasie.', 1;
    END;
END
GO

-- AFTER INSERT: zmniejsza stan leku; odrzuca przy braku na stanie
IF OBJECT_ID(N'dbo.trg_PodanieLeku_Stan', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_PodanieLeku_Stan;
GO
CREATE TRIGGER dbo.trg_PodanieLeku_Stan
ON dbo.PodanieLeku
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (
            SELECT i.LekID, SUM(i.Ilosc) AS SumaIlosci
            FROM inserted AS i
            GROUP BY i.LekID
        ) AS s
        INNER JOIN dbo.Lek AS l ON l.LekID = s.LekID
        WHERE l.StanMagazynowy < s.SumaIlosci
    )
    BEGIN
        ;THROW 50104, N'Trigger: brak wystarczającej ilości leku na stanie.', 1;
    END;

    UPDATE l
    SET StanMagazynowy = l.StanMagazynowy - s.SumaIlosci
    FROM dbo.Lek AS l
    INNER JOIN (
        SELECT LekID, SUM(Ilosc) AS SumaIlosci
        FROM inserted
        GROUP BY LekID
    ) AS s ON s.LekID = l.LekID;
END
GO

-- INSTEAD OF DELETE: blokuje usuwanie hospitalizacji mających historię łóżek
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_BlokadaUsuniecia', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Hospitalizacja_BlokadaUsuniecia;
GO
CREATE TRIGGER dbo.trg_Hospitalizacja_BlokadaUsuniecia
ON dbo.Hospitalizacja
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted AS d
        INNER JOIN dbo.HistoriaLozek AS h ON h.HospitalizacjaID = d.HospitalizacjaID
    )
    BEGIN
        ;THROW 50105, N'Trigger: nie można usunąć hospitalizacji posiadającej historię łóżek.', 1;
    END;

    -- Brak historii: usuwamy zależne i hospitalizację (set-based)
    DELETE pl
    FROM dbo.PodanieLeku AS pl
    INNER JOIN deleted AS d ON d.HospitalizacjaID = pl.HospitalizacjaID;

    DELETE dg
    FROM dbo.Diagnoza AS dg
    INNER JOIN deleted AS d ON d.HospitalizacjaID = dg.HospitalizacjaID;

    DELETE zp
    FROM dbo.ZabiegPacjenta AS zp
    INNER JOIN deleted AS d ON d.HospitalizacjaID = zp.HospitalizacjaID;

    DELETE h
    FROM dbo.Hospitalizacja AS h
    INNER JOIN deleted AS d ON d.HospitalizacjaID = h.HospitalizacjaID;
END
GO

PRINT N'06_triggery.sql: wyzwalacze utworzone.';
GO
