-- =============================================================================
-- 03_dane.sql
-- Realistyczne dane testowe PL: osoby, oddziały, łóżka, hospitalizacje, leki itd.
-- Zachowana kolejność FK; spełnia CHECK i filtrowane UNIQUE.
-- =============================================================================

USE Szpital;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- Poza transakcją: wyłączenie triggerów przy ponownym ładowaniu po etapie 6
IF OBJECT_ID(N'dbo.trg_HistoriaLozek_Przeniesienie', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_HistoriaLozek_Przeniesienie ON dbo.HistoriaLozek;
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_Wypis', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_Hospitalizacja_Wypis ON dbo.Hospitalizacja;
IF OBJECT_ID(N'dbo.trg_Diagnoza_Glowna', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_Diagnoza_Glowna ON dbo.Diagnoza;
IF OBJECT_ID(N'dbo.trg_Dyzur_Nakladanie', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_Dyzur_Nakladanie ON dbo.Dyzur;
IF OBJECT_ID(N'dbo.trg_PodanieLeku_Stan', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_PodanieLeku_Stan ON dbo.PodanieLeku;
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_BlokadaUsuniecia', N'TR') IS NOT NULL
    DISABLE TRIGGER dbo.trg_Hospitalizacja_BlokadaUsuniecia ON dbo.Hospitalizacja;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
BEGIN TRAN;

-- Czyszczenie w kolejności zależności (idempotentne ponowne ładowanie danych)
DELETE FROM dbo.ZabiegPacjenta;
DELETE FROM dbo.PodanieLeku;
DELETE FROM dbo.Diagnoza;
DELETE FROM dbo.HistoriaLozek;
DELETE FROM dbo.Dyzur;
DELETE FROM dbo.Hospitalizacja;
DELETE FROM dbo.Zabieg;
DELETE FROM dbo.Lek;
DELETE FROM dbo.Choroba;
DELETE FROM dbo.Lozko;
DELETE FROM dbo.Sala;
UPDATE dbo.Oddzial SET OrdynatorID = NULL;
DELETE FROM dbo.Oddzial;
DELETE FROM dbo.Pielegniarka;
DELETE FROM dbo.Lekarz;
DELETE FROM dbo.Pacjent;
DELETE FROM dbo.Osoba;

/* ---------- Osoby: 15 pacjentów (1-15), 8 lekarzy (16-23), 7 pielęgniarek (24-30) ---------- */

SET IDENTITY_INSERT dbo.Osoba ON;
INSERT INTO dbo.Osoba (OsobaID, PESEL, Imie, Nazwisko, DataUrodzenia, Plec, Telefon, Email) VALUES
(1,  '44051401359', N'Anna',      N'Kowalska',     '1944-05-14', 'K', N'501111001', N'anna.kowalska@mail.pl'),
(2,  '52070812345', N'Jan',       N'Nowak',        '1952-07-08', 'M', N'501111002', N'jan.nowak@mail.pl'),
(3,  '85021567890', N'Maria',     N'Wiśniewska',   '1985-02-15', 'K', N'501111003', N'maria.w@mail.pl'),
(4,  '90030123456', N'Piotr',     N'Wójcik',       '1990-03-01', 'M', N'501111004', N'piotr.w@mail.pl'),
(5,  '78091234567', N'Katarzyna', N'Kamińska',     '1978-09-12', 'K', N'501111005', N'k.kaminska@mail.pl'),
(6,  '65042345678', N'Tomasz',    N'Lewandowski',  '1965-04-23', 'M', N'501111006', N't.lewandowski@mail.pl'),
(7,  '92061856789', N'Agnieszka', N'Zielińska',    '1992-06-18', 'K', N'501111007', N'a.zielinska@mail.pl'),
(8,  '70080567890', N'Marek',     N'Szymański',    '1970-08-05', 'M', N'501111008', N'm.szymanski@mail.pl'),
(9,  '88012778901', N'Ewa',       N'Woźniak',      '1988-01-27', 'K', N'501111009', N'e.wozniak@mail.pl'),
(10, '55091689012', N'Andrzej',   N'Dąbrowski',    '1955-09-16', 'M', N'501111010', N'a.dabrowski@mail.pl'),
(11, '95040490123', N'Magdalena', N'Kozłowska',    '1995-04-04', 'K', N'501111011', N'm.kozlowska@mail.pl'),
(12, '60071901234', N'Krzysztof', N'Jankowski',    '1960-07-19', 'M', N'501111012', N'k.jankowski@mail.pl'),
(13, '82083012345', N'Joanna',    N'Mazur',        '1982-08-30', 'K', N'501111013', N'j.mazur@mail.pl'),
(14, '48021123456', N'Stanisław', N'Krawczyk',     '1948-02-11', 'M', N'501111014', N's.krawczyk@mail.pl'),
(15, '99052234567', N'Natalia',   N'Piotrowska',   '1999-05-22', 'K', N'501111015', N'n.piotrowska@mail.pl'),
-- Lekarze 16-23
(16, '75010111111', N'Adam',      N'Borowski',     '1975-01-01', 'M', N'502222001', N'a.borowski@szpital.pl'),
(17, '80020222222', N'Beata',     N'Czarnecka',    '1980-02-02', 'K', N'502222002', N'b.czarnecka@szpital.pl'),
(18, '72030333333', N'Dariusz',   N'Duda',         '1972-03-03', 'M', N'502222003', N'd.duda@szpital.pl'),
(19, '85040444444', N'Elżbieta',  N'Górska',       '1985-04-04', 'K', N'502222004', N'e.gorska@szpital.pl'),
(20, '78050555555', N'Filip',     N'Hajduk',       '1978-05-05', 'M', N'502222005', N'f.hajduk@szpital.pl'),
(21, '90060666666', N'Grażyna',   N'Iwańska',      '1990-06-06', 'K', N'502222006', N'g.iwanska@szpital.pl'),
(22, '70070777777', N'Henryk',    N'Jaworski',     '1970-07-07', 'M', N'502222007', N'h.jaworski@szpital.pl'),
(23, '88080888888', N'Iwona',     N'Kwiatkowska',  '1988-08-08', 'K', N'502222008', N'i.kwiatkowska@szpital.pl'),
-- Pielęgniarki 24-30
(24, '91010110001', N'Julia',     N'Lis',          '1991-01-01', 'K', N'503333001', N'j.lis@szpital.pl'),
(25, '86020220002', N'Karolina',  N'Malinowska',   '1986-02-02', 'K', N'503333002', N'k.malinowska@szpital.pl'),
(26, '93030330003', N'Laura',     N'Nowicka',      '1993-03-03', 'K', N'503333003', N'l.nowicka@szpital.pl'),
(27, '84040440004', N'Monika',    N'Ostrowska',    '1984-04-04', 'K', N'503333004', N'm.ostrowska@szpital.pl'),
(28, '95050550005', N'Nina',      N'Pawlak',       '1995-05-05', 'K', N'503333005', N'n.pawlak@szpital.pl'),
(29, '87060660006', N'Olga',      N'Rutkowska',    '1987-06-06', 'K', N'503333006', N'o.rutkowska@szpital.pl'),
(30, '92070770007', N'Paulina',   N'Sikora',       '1992-07-07', 'K', N'503333007', N'p.sikora@szpital.pl');
SET IDENTITY_INSERT dbo.Osoba OFF;

INSERT INTO dbo.Pacjent (OsobaID, GrupaKrwi, Uczulenia, NrUbezpieczenia) VALUES
(1,  N'A+',  N'Penicylina', N'UB-10001'),
(2,  N'0+',  NULL, N'UB-10002'),
(3,  N'B+',  N'Latex', N'UB-10003'),
(4,  N'AB+', NULL, N'UB-10004'),
(5,  N'A-',  N'Aspiryna', N'UB-10005'),
(6,  N'0-',  NULL, N'UB-10006'),
(7,  N'B-',  NULL, N'UB-10007'),
(8,  N'A+',  N'Jod', N'UB-10008'),
(9,  N'AB-', NULL, N'UB-10009'),
(10, N'0+',  N'Orzechy', N'UB-10010'),
(11, N'A+',  NULL, N'UB-10011'),
(12, N'B+',  NULL, N'UB-10012'),
(13, N'0+',  N'Penicylina', N'UB-10013'),
(14, N'A-',  NULL, N'UB-10014'),
(15, N'AB+', NULL, N'UB-10015');

INSERT INTO dbo.Lekarz (OsobaID, NrPWZ, Specjalizacja, DataZatrudnienia, Aktywny) VALUES
(16, N'PWZ16001', N'Kardiologia',       '2005-03-01', 1),
(17, N'PWZ17002', N'Chirurgia ogólna',  '2008-06-15', 1),
(18, N'PWZ18003', N'Neurologia',        '2001-09-01', 1),
(19, N'PWZ19004', N'Pediatria',         '2012-01-10', 1),
(20, N'PWZ20005', N'Ortopedia',         '2006-11-20', 1),
(21, N'PWZ21006', N'Interna',           '2015-04-01', 1),
(22, N'PWZ22007', N'Anestezjologia',    '1998-02-01', 1),
(23, N'PWZ23008', N'Pulmonologia',      '2010-08-15', 1);

INSERT INTO dbo.Pielegniarka (OsobaID, NrPWZP, DataZatrudnienia, Aktywny) VALUES
(24, N'PWZP2401', '2014-05-01', 1),
(25, N'PWZP2502', '2011-03-12', 1),
(26, N'PWZP2603', '2018-09-01', 1),
(27, N'PWZP2704', '2009-07-20', 1),
(28, N'PWZP2805', '2020-01-15', 1),
(29, N'PWZP2906', '2013-11-01', 1),
(30, N'PWZP3007', '2016-04-18', 1);

/* ---------- Oddziały, sale, łóżka ---------- */

SET IDENTITY_INSERT dbo.Oddzial ON;
INSERT INTO dbo.Oddzial (OddzialID, Nazwa, Pietro, OrdynatorID) VALUES
(1, N'Kardiologia', 2, 16),
(2, N'Chirurgia',   3, 17),
(3, N'Neurologia',  4, 18),
(4, N'Interna',     1, 21),
(5, N'Ortopedia',   3, 20);
SET IDENTITY_INSERT dbo.Oddzial OFF;

SET IDENTITY_INSERT dbo.Sala ON;
INSERT INTO dbo.Sala (SalaID, OddzialID, Numer) VALUES
(1, 1, N'201'), (2, 1, N'202'),
(3, 2, N'301'), (4, 2, N'302'),
(5, 3, N'401'), (6, 3, N'402'),
(7, 4, N'101'), (8, 4, N'102'),
(9, 5, N'311'), (10, 5, N'312');
SET IDENTITY_INSERT dbo.Sala OFF;

-- 36 łóżek: po 3–4 na salę
SET IDENTITY_INSERT dbo.Lozko ON;
INSERT INTO dbo.Lozko (LozkoID, SalaID, Numer, Typ, Sprawne) VALUES
(1,1,N'1',N'standard',1),(2,1,N'2',N'standard',1),(3,1,N'3',N'intensywna terapia',1),(4,1,N'4',N'standard',1),
(5,2,N'1',N'standard',1),(6,2,N'2',N'standard',1),(7,2,N'3',N'standard',1),(8,2,N'4',N'standard',0),
(9,3,N'1',N'standard',1),(10,3,N'2',N'standard',1),(11,3,N'3',N'intensywna terapia',1),(12,3,N'4',N'standard',1),
(13,4,N'1',N'standard',1),(14,4,N'2',N'standard',1),(15,4,N'3',N'standard',1),
(16,5,N'1',N'standard',1),(17,5,N'2',N'standard',1),(18,5,N'3',N'intensywna terapia',1),(19,5,N'4',N'standard',1),
(20,6,N'1',N'standard',1),(21,6,N'2',N'standard',1),(22,6,N'3',N'standard',1),
(23,7,N'1',N'standard',1),(24,7,N'2',N'standard',1),(25,7,N'3',N'standard',1),(26,7,N'4',N'standard',1),
(27,8,N'1',N'standard',1),(28,8,N'2',N'standard',1),(29,8,N'3',N'standard',1),
(30,9,N'1',N'standard',1),(31,9,N'2',N'standard',1),(32,9,N'3',N'intensywna terapia',1),(33,9,N'4',N'standard',1),
(34,10,N'1',N'standard',1),(35,10,N'2',N'standard',1),(36,10,N'3',N'standard',1);
SET IDENTITY_INSERT dbo.Lozko OFF;

/* ---------- Choroby i leki ---------- */

INSERT INTO dbo.Choroba (KodICD10, Nazwa) VALUES
(N'I21',   N'Ostry zawał serca'),
(N'I10',   N'Nadciśnienie samoistne'),
(N'J18.9', N'Zapalenie płuc, nieokreślone'),
(N'E11',   N'Cukrzyca typu 2'),
(N'S72.0', N'Złamanie szyjki kości udowej'),
(N'K35',   N'Ostre zapalenie wyrostka'),
(N'G40',   N'Padaczka'),
(N'I63',   N'Zawał mózgu'),
(N'J44',   N'POChP'),
(N'M16',   N'Koksartroza'),
(N'N39.0', N'Zakażenie układu moczowego'),
(N'K80',   N'Kamica żółciowa'),
(N'I50',   N'Niewydolność serca'),
(N'F32',   N'Epizod depresyjny'),
(N'A09',   N'Biegunka i zapalenie żołądkowo-jelitowe'),
(N'R55',   N'Omdlenie i zapaść'),
(N'S06',   N'Sinusienie wewnątrzczaszkowe'),
(N'J06.9', N'Ostre zakażenie górnych dróg oddechowych');

SET IDENTITY_INSERT dbo.Lek ON;
INSERT INTO dbo.Lek (LekID, Nazwa, SubstancjaCzynna, Postac, StanMagazynowy) VALUES
(1,  N'Acard',           N'Kwas acetylosalicylowy', N'tabletka', 500),
(2,  N'Polocard',        N'Kwas acetylosalicylowy', N'tabletka', 300),
(3,  N'Metformin',       N'Metformina',             N'tabletka', 400),
(4,  N'Amoxicillin',     N'Amoksycylina',           N'kapsułka', 250),
(5,  N'Morphine',        N'Morfina',                N'ampułka',  80),
(6,  N'Heparin',         N'Heparyna',               N'ampułka',  120),
(7,  N'Furosemid',       N'Furosemid',              N'tabletka', 350),
(8,  N'Bisoprolol',      N'Bisoprolol',             N'tabletka', 280),
(9,  N'Omeprazol',       N'Omeprazol',              N'kapsułka', 450),
(10, N'Paracetamol',     N'Paracetamol',            N'tabletka', 600),
(11, N'Ibuprofen',       N'Ibuprofen',              N'tabletka', 500),
(12, N'Ceftriaxon',      N'Ceftriakson',            N'ampułka',  90),
(13, N'Insulin',         N'Insulina ludzka',        N'wkład',    70),
(14, N'Salbutamol',      N'Salbutamol',             N'inhalator',150),
(15, N'Clopidogrel',     N'Klopidogrel',            N'tabletka', 200),
(16, N'Tramadol',        N'Tramadol',               N'tabletka', 180),
(17, N'NaCl 0.9%',       N'Chlorek sodu',           N'wlew',     400),
(18, N'Ketoprofen',      N'Ketoprofen',             N'żel',      220);
SET IDENTITY_INSERT dbo.Lek OFF;

SET IDENTITY_INSERT dbo.Zabieg ON;
INSERT INTO dbo.Zabieg (ZabiegID, Nazwa, Opis) VALUES
(1, N'Angioplastyka wieńcowa', N'PCI z implantacją stentu'),
(2, N'Appendektomia', N'Usunięcie wyrostka robaczkowego'),
(3, N'Endoprotezoplastyka biodra', N'Zabieg ortopedyczny'),
(4, N'Bronchoskopia', N'Diagnostyka dróg oddechowych'),
(5, N'Cholecystektomia laparoskopowa', N'Usunięcie pęcherzyka żółciowego');
SET IDENTITY_INSERT dbo.Zabieg OFF;

/* ---------- Hospitalizacje: 12 zakończonych + 8 aktywnych = 20 ---------- */

SET IDENTITY_INSERT dbo.Hospitalizacja ON;
INSERT INTO dbo.Hospitalizacja (HospitalizacjaID, PacjentID, LekarzID, DataPrzyjecia, DataWypisu, TrybPrzyjecia, Status) VALUES
-- zakończone
(1,  1,  16, '2026-01-05 08:00', '2026-01-12 10:00', N'nagly',   N'wypisany'),
(2,  2,  17, '2026-01-10 09:00', '2026-01-18 11:00', N'planowy', N'wypisany'),
(3,  3,  18, '2026-02-01 07:30', '2026-02-08 09:00', N'nagly',   N'wypisany'),
(4,  4,  20, '2026-02-15 10:00', '2026-02-25 12:00', N'planowy', N'wypisany'),
(5,  5,  21, '2026-03-01 08:00', '2026-03-07 10:00', N'planowy', N'wypisany'),
(6,  6,  23, '2026-03-10 14:00', '2026-03-20 09:00', N'nagly',   N'wypisany'),
(7,  7,  19, '2026-04-02 09:00', '2026-04-05 11:00', N'planowy', N'wypisany'),
(8,  8,  16, '2026-04-12 06:00', '2026-04-22 10:00', N'nagly',   N'wypisany'),
(9,  9,  17, '2026-05-01 08:00', '2026-05-09 12:00', N'planowy', N'wypisany'),
(10, 10, 18, '2026-05-15 11:00', '2026-05-28 09:00', N'nagly',   N'wypisany'),
(11, 11, 21, '2026-06-01 10:00', '2026-06-06 14:00', N'planowy', N'wypisany'),
(12, 12, 20, '2026-06-10 07:00', '2026-06-20 10:00', N'planowy', N'wypisany'),
-- aktywne (DataWypisu NULL) — pacjenci 1–8 ponownie / 13–15 + część
(13, 1,  16, '2026-10-01 08:00', NULL, N'nagly',   N'leczony'),
(14, 2,  21, '2026-10-05 09:00', NULL, N'planowy', N'przyjety'),
(15, 3,  23, '2026-10-08 10:00', NULL, N'nagly',   N'leczony'),
(16, 13, 17, '2026-10-10 07:00', NULL, N'nagly',   N'leczony'),
(17, 14, 18, '2026-10-12 08:30', NULL, N'planowy', N'przyjety'),
(18, 15, 20, '2026-10-15 11:00', NULL, N'planowy', N'leczony'),
(19, 4,  16, '2026-10-18 06:00', NULL, N'nagly',   N'leczony'),
(20, 5,  21, '2026-10-20 09:00', NULL, N'planowy', N'przyjety');
SET IDENTITY_INSERT dbo.Hospitalizacja OFF;

/* ---------- Historia łóżek: zamknięte + aktualne (NULL) ---------- */

SET IDENTITY_INSERT dbo.HistoriaLozek ON;
INSERT INTO dbo.HistoriaLozek (HistoriaLozkaID, HospitalizacjaID, LozkoID, DataOd, DataDo) VALUES
-- zakończone hospitalizacje (zamknięte wpisy)
(1,  1,  1,  '2026-01-05 08:00', '2026-01-12 10:00'),
(2,  2,  9,  '2026-01-10 09:00', '2026-01-18 11:00'),
(3,  3,  16, '2026-02-01 07:30', '2026-02-08 09:00'),
(4,  4,  30, '2026-02-15 10:00', '2026-02-20 08:00'),
(5,  4,  32, '2026-02-20 08:00', '2026-02-25 12:00'), -- przeniesienie w historii
(6,  5,  23, '2026-03-01 08:00', '2026-03-07 10:00'),
(7,  6,  5,  '2026-03-10 14:00', '2026-03-20 09:00'),
(8,  7,  24, '2026-04-02 09:00', '2026-04-05 11:00'),
(9,  8,  2,  '2026-04-12 06:00', '2026-04-22 10:00'),
(10, 9,  10, '2026-05-01 08:00', '2026-05-09 12:00'),
(11, 10, 17, '2026-05-15 11:00', '2026-05-28 09:00'),
(12, 11, 25, '2026-06-01 10:00', '2026-06-06 14:00'),
(13, 12, 31, '2026-06-10 07:00', '2026-06-20 10:00'),
-- aktywne: otwarte wpisy (DataDo NULL), różne łóżka
(14, 13, 3,  '2026-10-01 08:00', NULL),
(15, 14, 26, '2026-10-05 09:00', NULL),
(16, 15, 6,  '2026-10-08 10:00', NULL),
(17, 16, 11, '2026-10-10 07:00', NULL),
(18, 17, 18, '2026-10-12 08:30', NULL),
(19, 18, 33, '2026-10-15 11:00', NULL),
(20, 19, 4,  '2026-10-18 06:00', NULL),
(21, 20, 27, '2026-10-20 09:00', NULL);
SET IDENTITY_INSERT dbo.HistoriaLozek OFF;

/* ---------- Diagnozy ---------- */

INSERT INTO dbo.Diagnoza (HospitalizacjaID, KodICD10, LekarzID, Typ, DataOd, DataDo) VALUES
(1,  N'I21',   16, N'glowna',          '2026-01-05 09:00', '2026-01-12 10:00'),
(1,  N'I10',   16, N'wspolistniejaca', '2026-01-05 09:00', '2026-01-12 10:00'),
(2,  N'K35',   17, N'glowna',          '2026-01-10 10:00', '2026-01-18 11:00'),
(3,  N'I63',   18, N'glowna',          '2026-02-01 08:00', '2026-02-08 09:00'),
(4,  N'S72.0', 20, N'glowna',          '2026-02-15 11:00', '2026-02-25 12:00'),
(5,  N'E11',   21, N'glowna',          '2026-03-01 09:00', '2026-03-07 10:00'),
(6,  N'J44',   23, N'glowna',          '2026-03-10 15:00', '2026-03-20 09:00'),
(7,  N'A09',   19, N'glowna',          '2026-04-02 10:00', '2026-04-05 11:00'),
(8,  N'I50',   16, N'glowna',          '2026-04-12 07:00', '2026-04-22 10:00'),
(9,  N'K80',   17, N'glowna',          '2026-05-01 09:00', '2026-05-09 12:00'),
(10, N'G40',   18, N'glowna',          '2026-05-15 12:00', '2026-05-28 09:00'),
(11, N'N39.0', 21, N'glowna',          '2026-06-01 11:00', '2026-06-06 14:00'),
(12, N'M16',   20, N'glowna',          '2026-06-10 08:00', '2026-06-20 10:00'),
-- aktywne
(13, N'I21',   16, N'glowna',          '2026-10-01 09:00', NULL),
(13, N'I10',   16, N'wspolistniejaca', '2026-10-01 09:00', NULL),
(14, N'E11',   21, N'glowna',          '2026-10-05 10:00', NULL),
(15, N'J18.9', 23, N'glowna',          '2026-10-08 11:00', NULL),
(16, N'K35',   17, N'glowna',          '2026-10-10 08:00', NULL),
(17, N'I63',   18, N'glowna',          '2026-10-12 09:00', NULL),
(18, N'S72.0', 20, N'glowna',          '2026-10-15 12:00', NULL),
(19, N'I50',   16, N'glowna',          '2026-10-18 07:00', NULL),
(20, N'J44',   21, N'glowna',          '2026-10-20 10:00', NULL);

/* ---------- Podania leków ---------- */

INSERT INTO dbo.PodanieLeku (HospitalizacjaID, LekID, PielegniarkaID, DataPodania, Dawka, Ilosc) VALUES
(1,  1,  24, '2026-01-05 10:00', N'75 mg', 1),
(1,  8,  24, '2026-01-05 10:00', N'5 mg', 1),
(2,  4,  25, '2026-01-11 08:00', N'500 mg', 2),
(3,  6,  26, '2026-02-01 09:00', N'5000 j.m.', 1),
(4,  5,  27, '2026-02-16 06:00', N'5 mg', 1),
(13, 1,  24, '2026-10-01 12:00', N'75 mg', 1),
(13, 15, 25, '2026-10-01 12:00', N'75 mg', 1),
(14, 3,  26, '2026-10-05 18:00', N'850 mg', 1),
(15, 12, 27, '2026-10-08 14:00', N'1 g', 1),
(15, 14, 28, '2026-10-08 14:00', N'100 mcg', 1),
(16, 4,  29, '2026-10-10 09:00', N'500 mg', 2),
(17, 6,  30, '2026-10-12 10:00', N'5000 j.m.', 1),
(18, 16, 24, '2026-10-15 14:00', N'100 mg', 1),
(19, 7,  25, '2026-10-18 08:00', N'40 mg', 1),
(20, 14, 26, '2026-10-20 12:00', N'100 mcg', 1);

/* ---------- Dyżury (bez nakładania się dla tej samej osoby) ---------- */

INSERT INTO dbo.Dyzur (OsobaID, OddzialID, DataOd, DataDo) VALUES
(16, 1, '2026-10-01 07:00', '2026-10-01 19:00'),
(17, 2, '2026-10-01 07:00', '2026-10-01 19:00'),
(18, 3, '2026-10-01 07:00', '2026-10-01 19:00'),
(21, 4, '2026-10-01 07:00', '2026-10-01 19:00'),
(20, 5, '2026-10-01 07:00', '2026-10-01 19:00'),
(24, 1, '2026-10-01 07:00', '2026-10-01 19:00'),
(25, 2, '2026-10-01 19:00', '2026-10-02 07:00'),
(26, 3, '2026-10-02 07:00', '2026-10-02 19:00'),
(16, 1, '2026-10-02 07:00', '2026-10-02 19:00'),
(27, 4, '2026-10-02 07:00', '2026-10-02 19:00'),
(28, 5, '2026-10-03 07:00', '2026-10-03 19:00'),
(29, 1, '2026-10-03 19:00', '2026-10-04 07:00');

/* ---------- Zabiegi pacjentów ---------- */

INSERT INTO dbo.ZabiegPacjenta (HospitalizacjaID, ZabiegID, LekarzID, Data) VALUES
(1,  1, 16, '2026-01-06 10:00'),
(2,  2, 17, '2026-01-11 09:00'),
(4,  3, 20, '2026-02-18 08:00'),
(9,  5, 17, '2026-05-03 10:00'),
(16, 2, 17, '2026-10-11 08:00'),
(18, 3, 20, '2026-10-17 09:00');

COMMIT TRAN;

PRINT N'03_dane.sql: dane testowe wstawione.';

-- Podsumowanie liczników
SELECT N'Osoba' AS Tabela, COUNT(*) AS Liczba FROM dbo.Osoba
UNION ALL SELECT N'Pacjent', COUNT(*) FROM dbo.Pacjent
UNION ALL SELECT N'Lekarz', COUNT(*) FROM dbo.Lekarz
UNION ALL SELECT N'Pielegniarka', COUNT(*) FROM dbo.Pielegniarka
UNION ALL SELECT N'Oddzial', COUNT(*) FROM dbo.Oddzial
UNION ALL SELECT N'Sala', COUNT(*) FROM dbo.Sala
UNION ALL SELECT N'Lozko', COUNT(*) FROM dbo.Lozko
UNION ALL SELECT N'Choroba', COUNT(*) FROM dbo.Choroba
UNION ALL SELECT N'Lek', COUNT(*) FROM dbo.Lek
UNION ALL SELECT N'Hospitalizacja', COUNT(*) FROM dbo.Hospitalizacja
UNION ALL SELECT N'HistoriaLozek', COUNT(*) FROM dbo.HistoriaLozek
UNION ALL SELECT N'Diagnoza', COUNT(*) FROM dbo.Diagnoza
UNION ALL SELECT N'PodanieLeku', COUNT(*) FROM dbo.PodanieLeku
UNION ALL SELECT N'Dyzur', COUNT(*) FROM dbo.Dyzur
UNION ALL SELECT N'Zabieg', COUNT(*) FROM dbo.Zabieg
UNION ALL SELECT N'ZabiegPacjenta', COUNT(*) FROM dbo.ZabiegPacjenta;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    THROW;
END CATCH
GO

-- Przywróć triggery (zawsze, także po nieudanym batchu użytkownik może uruchomić ponownie)
IF OBJECT_ID(N'dbo.trg_HistoriaLozek_Przeniesienie', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_HistoriaLozek_Przeniesienie ON dbo.HistoriaLozek;
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_Wypis', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_Hospitalizacja_Wypis ON dbo.Hospitalizacja;
IF OBJECT_ID(N'dbo.trg_Diagnoza_Glowna', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_Diagnoza_Glowna ON dbo.Diagnoza;
IF OBJECT_ID(N'dbo.trg_Dyzur_Nakladanie', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_Dyzur_Nakladanie ON dbo.Dyzur;
IF OBJECT_ID(N'dbo.trg_PodanieLeku_Stan', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_PodanieLeku_Stan ON dbo.PodanieLeku;
IF OBJECT_ID(N'dbo.trg_Hospitalizacja_BlokadaUsuniecia', N'TR') IS NOT NULL
    ENABLE TRIGGER dbo.trg_Hospitalizacja_BlokadaUsuniecia ON dbo.Hospitalizacja;
GO

