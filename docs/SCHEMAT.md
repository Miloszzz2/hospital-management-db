# Schemat bazy Szpital

## Osoby (dziedziczenie)

### Osoba
- OsobaID PK IDENTITY
- PESEL CHAR(11) UNIQUE
- Imie NVARCHAR
- Nazwisko NVARCHAR
- DataUrodzenia DATE
- Plec NVARCHAR / CHAR
- Telefon NVARCHAR NULL
- Email NVARCHAR NULL

### Pacjent
- OsobaID PK/FK → Osoba
- GrupaKrwi NVARCHAR
- Uczulenia NVARCHAR NULL
- NrUbezpieczenia NVARCHAR NULL

### Lekarz
- OsobaID PK/FK → Osoba
- NrPWZ NVARCHAR UNIQUE
- Specjalizacja NVARCHAR
- DataZatrudnienia DATE
- Aktywny BIT

### Pielegniarka
- OsobaID PK/FK → Osoba
- NrPWZP NVARCHAR UNIQUE
- DataZatrudnienia DATE
- Aktywny BIT

## Struktura szpitala

### Oddzial
- OddzialID PK IDENTITY
- Nazwa NVARCHAR UNIQUE
- Pietro INT
- OrdynatorID FK → Lekarz NULL (FK dodać przez ALTER na końcu)

### Sala
- SalaID PK IDENTITY
- OddzialID FK → Oddzial
- Numer NVARCHAR
- UNIQUE(OddzialID, Numer)

### Lozko
- LozkoID PK IDENTITY
- SalaID FK → Sala
- Numer NVARCHAR
- Typ CHECK IN ('standard', 'intensywna terapia')
- Sprawne BIT

## Hospitalizacje i historia

### Hospitalizacja
- HospitalizacjaID PK IDENTITY
- PacjentID FK → Pacjent
- LekarzID FK → Lekarz
- DataPrzyjecia DATETIME2
- DataWypisu DATETIME2 NULL
- TrybPrzyjecia CHECK IN ('planowy', 'nagly')
- Status CHECK IN ('przyjety', 'leczony', 'wypisany')

### HistoriaLozek
- HistoriaLozkaID PK IDENTITY
- HospitalizacjaID FK → Hospitalizacja
- LozkoID FK → Lozko
- DataOd DATETIME2
- DataDo DATETIME2 NULL

### Choroba
- KodICD10 NVARCHAR PK
- Nazwa NVARCHAR

### Diagnoza
- DiagnozaID PK IDENTITY
- HospitalizacjaID FK → Hospitalizacja
- KodICD10 FK → Choroba
- LekarzID FK → Lekarz
- Typ CHECK IN ('glowna', 'wspolistniejaca')
- DataOd DATETIME2
- DataDo DATETIME2 NULL

## Leki i grafik

### Lek (tabela temporalna)
- LekID PK IDENTITY
- Nazwa NVARCHAR
- SubstancjaCzynna NVARCHAR
- Postac NVARCHAR
- StanMagazynowy INT
- ValidFrom / ValidTo (system versioning) → LekHistoria

### PodanieLeku
- PodanieID PK IDENTITY
- HospitalizacjaID FK → Hospitalizacja
- LekID FK → Lek
- PielegniarkaID FK → Pielegniarka
- DataPodania DATETIME2
- Dawka NVARCHAR
- Ilosc INT

### Dyzur
- DyzurID PK IDENTITY
- OsobaID FK → Osoba
- OddzialID FK → Oddzial
- DataOd DATETIME2
- DataDo DATETIME2

## Opcjonalnie

### Zabieg
- ZabiegID PK IDENTITY
- Nazwa NVARCHAR
- Opis NVARCHAR NULL

### ZabiegPacjenta
- ZabiegPacjentaID PK IDENTITY (lub klucz złożony)
- HospitalizacjaID FK → Hospitalizacja
- ZabiegID FK → Zabieg
- LekarzID FK → Lekarz
- Data DATETIME2

## Dodatkowe więzy

- DataDo IS NULL OR DataDo > DataOd w HistoriaLozek, Diagnoza, Dyzur
- DataWypisu IS NULL OR DataWypisu >= DataPrzyjecia
- StanMagazynowy >= 0, Ilosc > 0

### Filtrowane unikalne
- HistoriaLozek(LozkoID) WHERE DataDo IS NULL
- HistoriaLozek(HospitalizacjaID) WHERE DataDo IS NULL
- Hospitalizacja(PacjentID) WHERE DataWypisu IS NULL

## Indeksy wspierające

- Hospitalizacja(PacjentID)
- Hospitalizacja(Status)
- Diagnoza(HospitalizacjaID)
- Diagnoza(KodICD10)
- Dyzur(OsobaID, DataOd)
- Osoba(Nazwisko, Imie)
- PodanieLeku(HospitalizacjaID)

## Widoki

- vw_ObecniPacjenci
- vw_ZajetoscOddzialow
- vw_WolneLozka
- vw_HistoriaPacjenta
- vw_ObciazenieLekarzy
- vw_NajczestszeRozpoznania
- vw_GrafikDyzurow

## Funkcje

- fn_Wiek (skalarna)
- fn_CzasPobytu (skalarna)
- fn_WolneLozka(@OddzialID) (inline TVF)
- fn_HistoriaLozekPacjenta(@PacjentID) (inline TVF)

## Procedury

- sp_PrzyjmijPacjenta
- sp_PrzeniesPacjenta
- sp_DodajDiagnoze
- sp_PodajLek
- sp_WypiszPacjenta
- sp_RaportOddzialu

## Wyzwalacze

- trg_HistoriaLozek_Przeniesienie — INSTEAD OF INSERT, zamyka poprzedni otwarty wpis i wstawia nowy
- trg_Hospitalizacja_Wypis — AFTER UPDATE, przy ustawieniu DataWypisu zamyka wpis łóżka i wymaga diagnozy głównej
- trg_Diagnoza_Glowna — AFTER INSERT, nowa diagnoza główna zamyka poprzednią
- trg_Dyzur_Nakladanie — AFTER INSERT/UPDATE, blokuje nakładające się dyżury tej samej osoby
- trg_PodanieLeku_Stan — AFTER INSERT, zmniejsza stan leku, odrzuca przy braku na stanie
- trg_Hospitalizacja_BlokadaUsuniecia — INSTEAD OF DELETE, blokuje usuwanie hospitalizacji z historią
