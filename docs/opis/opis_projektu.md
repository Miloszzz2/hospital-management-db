# Opis projektu — Baza danych Szpital

Projekt zaliczeniowy: baza danych szpitala na Microsoft SQL Server (T-SQL).  
Opcjonalnie dołączone jest proste GUI w Pythonie do CRUD na tabeli `Lek`.

---

## 1. Podstawowe założenia projektu

### Cel
Chciałem mieć bazę, w której da się obsłużyć typowy cykl pobytu w szpitalu — od przyjęcia pacjenta na łóżko, przez przeniesienia i diagnozy, aż po podania leków i wypis. Obok tego: oddziały, sale, dyżury personelu i podstawowa ewidencja zabiegów.

### Główne założenia
Baza jest w pełni relacyjna, z kluczami obcymi i ograniczeniami CHECK tam, gdzie da się to zapisać w schemacie. Osoby są zamodelowane przez dziedziczenie: wspólna tabela `Osoba` oraz `Pacjent`, `Lekarz` i `Pielegniarka` z tym samym `OsobaID`.

Część atrybutów zmienia się w czasie. Zajętość łóżka, diagnoza czy dyżur mają przedział `DataOd`/`DataDo` (NULL na końcu oznacza wpis nadal otwarty). Dla leków użyłem tabeli temporalnej (`Lek` + `LekHistoria`), żeby dało się odtworzyć stan magazynu „jak było wtedy”.

Reguły typu „nie wypisuj bez diagnozy głównej” albo „nie zajmuj zajętego łóżka” siedzą w procedurach i wyzwalaczach, a nie tylko w aplikacji. Skrypty są napisane tak, żeby dało się je odpalić ponownie (`DROP IF EXISTS`, batche rozdzielone `GO`).

### Możliwości
Z poziomu T-SQL można przyjąć pacjenta na wolne sprawne łóżko, przenieść go, dodać diagnozę ICD-10, zarejestrować podanie leku (ze zmniejszeniem stanu) i wypisać — o ile jest otwarta diagnoza główna. Są widoki pod raporty (kto leży, jak zajęte są oddziały, grafik dyżurów) oraz skrypt backupów FULL + DIFF + LOG z odtworzeniem na `Szpital_test`. GUI pozwala przeglądać i edytować leki bez ręcznego SQL.

### Ograniczenia przyjęte przy projektowaniu
Świadomie uprościłem kilka rzeczy. Pacjent może mieć tylko jedną aktywną hospitalizację; hospitalizacja i łóżko — co najwyżej jedno otwarte przypisanie naraz. Nie budowałem pełnego systemu klinicznego — zależy mi na poprawnym modelu i logice po stronie SQL Servera. Nazwy obiektów są bez polskich znaków (wymóg czytelności w T-SQL); PESEL trzymam jako `CHAR(11)`, daty z czasem jako `DATETIME2(0)`.

---

## 2. Diagram ER

Diagram jest w `docs/ER.drawio` (eksport PNG: `docs/Diagram.drawio.png`). Pokazuje encje, atrybuty i związki, w tym dziedziczenie osób.

W skrócie powiązania:
- oddział ma sale, sala ma łóżka;
- hospitalizacja łączy pacjenta z lekarzem prowadzącym i z historią łóżek;
- diagnozy wiszą na hospitalizacji i na słowniku `Choroba` (ICD-10);
- podania leków łączą hospitalizację, lek i pielęgniarkę;
- dyżur to osoba + oddział + przedział czasu;
- zabiegi są powiązane z hospitalizacją przez `ZabiegPacjenta`.

---

## 3. Schemat bazy danych (diagram relacji)

Docelowy schemat tabel (kolumny, typy, PK/FK) jest w `docs/SCHEMAT.md`. Na diagramie w draw.io widać już tabele i klucze obce, więc ten sam rysunek pełni też rolę diagramu relacji po implementacji — nie robiłem osobnej „ładniejszej” wersji tylko pod PDF.

### Tabele
W bazie jest 16 tabel użytkowych plus automatyczna `LekHistoria` z versioningu.

`Osoba` trzyma PESEL, imię, nazwisko, datę urodzenia itd. `Pacjent` dokłada grupę krwi i uczulenia, `Lekarz` — PWZ i specjalizację, `Pielegniarka` — numer PWZP. Struktura szpitala to `Oddzial` → `Sala` → `Lozko`.

`Hospitalizacja` opisuje pobyt (`DataPrzyjecia`, opcjonalnie `DataWypisu`, tryb, status). `HistoriaLozek` mówi, na którym łóżku pacjent leżał i kiedy. `Diagnoza` wskazuje kod ICD-10 i czy rozpoznanie jest główne, czy współistniejące. `Lek` to magazyn (po włączeniu temporalności: okres `ValidFrom`/`ValidTo`). `PodanieLeku`, `Dyzur`, `Zabieg` i `ZabiegPacjenta` domykają pozostałe procesy.

Definicje DDL są w `sql/01_tabele.sql`, włączenie SYSTEM_VERSIONING — w `sql/07_temporalne.sql`.

---

## 4. Dodatkowe więzy integralności danych

Poza kluczami głównymi i obcymi:

**CHECK.** Dla historii łóżek, diagnoz i dyżurów: `DataDo` jest NULL albo późniejsze niż `DataOd`. Analogicznie wypis nie może być wcześniejszy niż przyjęcie. Stan magazynowy nie spada poniżej zera, ilość w podaniu musi być dodatnia. Są też CHECK-i na typ łóżka, tryb i status hospitalizacji, typ diagnozy, płeć, grupę krwi oraz format PESEL (11 cyfr).

**Unikalność.** PESEL, numery PWZ/PWZP i nazwa oddziału są unikalne; numer sali — w ramach oddziału. Ważniejsze są trzy indeksy filtrowane: w danym momencie łóżko może mieć tylko jeden otwarty wpis, hospitalizacja tylko jedną bieżącą lokalizację, a pacjent tylko jedną hospitalizację bez wypisu. Bez tego łatwo byłoby „położyć” dwóch pacjentów na to samo łóżko samym INSERT-em.

**Poza schematem.** Część reguł jest w kodzie procedur i triggerów: wypis bez diagnozy głównej jest odrzucany, dyżury tej samej osoby nie mogą się nakładać, przy podaniu leku schodzi stan (albo leci błąd), a hospitalizacji z historią łóżek nie da się skasować zwykłym DELETE. Nowa diagnoza główna zamyka poprzednią otwartą główną, żeby nie wisiały dwie naraz.

---

## 5. Utworzone indeksy

Plik: `sql/02_indeksy.sql`.

Filtrowane UNIQUE (`WHERE DataDo IS NULL` / `DataWypisu IS NULL`) pilnują otwartych wpisów — to nie jest optymalizacja „na prędkość”, tylko twarda reguła biznesowa wymuszona przez silnik.

Pozostałe indeksy są pod typowe zapytania i widoki:
- `Hospitalizacja(PacjentID)`, `Hospitalizacja(Status)` — lista obecnych i historia pacjenta;
- `Diagnoza(HospitalizacjaID)`, `Diagnoza(KodICD10)` — szczegóły pobytu i statystyki rozpoznań;
- `Dyzur(OsobaID, DataOd)` — grafik i sprawdzanie nakładania;
- `Osoba(Nazwisko, Imie)` — wyszukiwanie osób;
- `PodanieLeku(HospitalizacjaID)` — leki w ramach pobytu.

---

## 6. Opis stworzonych widoków

W `sql/04_widoki_funkcje.sql` są cztery funkcje i siedem widoków (razem 11 obiektów pod wymaganie „widoki lub funkcje”).

**Funkcje.** `fn_Wiek` liczy pełne lata na wskazany dzień. `fn_CzasPobytu` — ile dni minęło od przyjęcia do wypisu (albo do „teraz”, jeśli pacjent jeszcze leży). `fn_WolneLozka(@OddzialID)` zwraca sprawne łóżka bez otwartego wpisu w historii. `fn_HistoriaLozekPacjenta(@PacjentID)` składa ścieżkę łóżek po wszystkich hospitalizacjach pacjenta.

**Widoki.** `vw_ObecniPacjenci` to aktualny stan sali: kto jest przyjęty i na którym łóżku. `vw_ZajetoscOddzialow` porównuje liczbę sprawnych łóżek z zajętymi i liczy procent. `vw_WolneLozka` robi to samo w skali całego szpitala. `vw_HistoriaPacjenta` łączy hospitalizacje z łóżkami i diagnozami — wygodne na obronie przy pokazywaniu jednego pacjenta. `vw_ObciazenieLekarzy` pokazuje, ilu aktywnych pacjentów ma każdy lekarz. `vw_NajczestszeRozpoznania` agreguje diagnozy główne po ICD-10. `vw_GrafikDyzurow` wypłaszcza dyżury z imieniem, nazwiskiem i oddziałem.

---

## 7. Opis procedur składowanych

Sześć procedur w `sql/05_procedury.sql`. Każda zaczyna od walidacji parametrów, działa w transakcji (`XACT_ABORT`, `TRY/CATCH`) i przy błędzie rzuca `THROW` z własnym numerem.

`sp_PrzyjmijPacjenta` zakłada hospitalizację i pierwszy wpis w `HistoriaLozek`, ale tylko gdy pacjent nie ma już otwartego pobytu, a łóżko jest sprawne i wolne. `sp_PrzeniesPacjenta` wstawia nowe otwarte przypisanie — domknięcie poprzedniego robi wyzwalacz INSTEAD OF (inaczej filtrowany UNIQUE by się wyłożył). `sp_DodajDiagnoze` dopina rozpoznanie ICD-10. `sp_PodajLek` rejestruje podanie; stan magazynowy docina trigger (procedura i tak sprawdza dostępność wcześniej, żeby dostać czytelniejszy komunikat). `sp_WypiszPacjenta` ustawia datę wypisu i status, o ile jest otwarta diagnoza główna. `sp_RaportOddzialu` zwraca kilka zbiorów wynikowych: zajętość, obecnych pacjentów i dyżury na dziś.

---

## 8. Opis wyzwalaczy

Sześć triggerów w `sql/06_triggery.sql`, pisanych set-based po `inserted`/`deleted` (bez założenia, że wstawiany jest jeden wiersz).

`trg_HistoriaLozek_Przeniesienie` (INSTEAD OF INSERT) zamyka poprzedni otwarty wpis hospitalizacji i wstawia nowy; jeśli łóżko jest już zajęte przez kogoś innego — błąd. Musiał być INSTEAD OF, bo unikalny indeks filtrowany odpala się przed AFTER.

`trg_Hospitalizacja_Wypis` (AFTER UPDATE) przy ustawieniu `DataWypisu` sprawdza diagnozę główną, zamyka bieżące łóżko i otwarte diagnozy. `trg_Diagnoza_Glowna` (AFTER INSERT) przy nowej głównej domyka starą główną. `trg_Dyzur_Nakladanie` (AFTER INSERT/UPDATE) nie pozwala na nachodzące się przedziały dla tej samej osoby. `trg_PodanieLeku_Stan` (AFTER INSERT) zmniejsza `StanMagazynowy` albo cofa operację, gdy leku brakuje. `trg_Hospitalizacja_BlokadaUsuniecia` (INSTEAD OF DELETE) blokuje usuwanie hospitalizacji, które mają już historię łóżek — żeby nie gubić ścieżki pobytu.

---

## 9. Skrypt tworzący bazę danych

Kolejność skryptów:

1. `sql/01_tabele.sql` — baza `Szpital`, tabele, PK/FK/CHECK/DEFAULT  
2. `sql/02_indeksy.sql` — indeksy filtrowane i wspierające  
3. `sql/03_dane.sql` — przykładowe dane  
4. `sql/04_widoki_funkcje.sql` — funkcje i widoki  
5. `sql/05_procedury.sql` — procedury  
6. `sql/06_triggery.sql` — wyzwalacze  
7. `sql/07_temporalne.sql` — SYSTEM_VERSIONING na `Lek`  
8. `sql/08_backup.sql` — FULL, DIFF, LOG i restore na `Szpital_test`  
9. `sql/09_zapytania.sql` — zapytania demonstracyjne  

Do sprawdzenia zachowania są też `tests/test_widoki.sql`, `tests/test_procedury.sql` i `tests/test_triggery.sql`. Cały DDL/DML zostawiłem w tych plikach zamiast wklejać tu kilkaset linii — w opisie ważniejsza jest kolejność i rola każdego kroku.

Przykład indeksu filtrowanego z kroku 2:

```sql
CREATE UNIQUE NONCLUSTERED INDEX UX_Hospitalizacja_Pacjent_Otwarte
    ON dbo.Hospitalizacja (PacjentID)
    WHERE DataWypisu IS NULL;
```

---

## 10. Typowe zapytania

Zebrane w `sql/09_zapytania.sql`. Na obronie zwykle wystarczy kilka z nich.

Obecni pacjenci:

```sql
SELECT * FROM dbo.vw_ObecniPacjenci ORDER BY DataPrzyjecia;
```

Wolne łóżka na kardiologii (`OddzialID = 1`):

```sql
SELECT * FROM dbo.fn_WolneLozka(1);
```

Historia konkretnego pacjenta (łóżka + diagnozy) oraz sama ścieżka łóżek przez TVF:

```sql
SELECT * FROM dbo.vw_HistoriaPacjenta WHERE PacjentID = 1;
SELECT * FROM dbo.fn_HistoriaLozekPacjenta(1);
```

Zajętość oddziałów, najczęstsze ICD-10, obciążenie lekarzy i grafik:

```sql
SELECT * FROM dbo.vw_ZajetoscOddzialow ORDER BY ProcentZajecia DESC;
SELECT * FROM dbo.vw_NajczestszeRozpoznania;
SELECT * FROM dbo.vw_ObciazenieLekarzy;
SELECT * FROM dbo.vw_GrafikDyzurow ORDER BY DataOd;
```

Raport proceduralny i podgląd historii temporalnej leku:

```sql
EXEC dbo.sp_RaportOddzialu @OddzialID = 1;

SELECT LekID, Nazwa, StanMagazynowy, ValidFrom, ValidTo
FROM dbo.Lek FOR SYSTEM_TIME ALL
WHERE LekID = 1
ORDER BY ValidFrom;
```

Wiek i długość pobytu aktywnych pacjentów:

```sql
SELECT o.Imie, o.Nazwisko,
       dbo.fn_Wiek(o.DataUrodzenia, CAST(SYSDATETIME() AS DATE)) AS Wiek,
       dbo.fn_CzasPobytu(h.DataPrzyjecia, h.DataWypisu) AS DniPobytu
FROM dbo.Hospitalizacja AS h
JOIN dbo.Osoba AS o ON o.OsobaID = h.PacjentID
WHERE h.DataWypisu IS NULL;
```

**Demo pod obronę:** przyjęcie → przeniesienie na inne łóżko → próba zajęcia już zajętego (oczekiwany błąd) → wypis → `vw_HistoriaPacjenta`.
