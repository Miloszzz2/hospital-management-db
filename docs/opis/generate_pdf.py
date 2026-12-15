#!/usr/bin/env python3
"""Generuje docs/opis/opis_projektu.pdf."""
from __future__ import annotations

from pathlib import Path

from fpdf import FPDF
from fpdf.enums import XPos, YPos

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "opis_projektu.pdf"
DIAGRAM = ROOT / "docs" / "Diagram.drawio.png"
FONT = "/Library/Fonts/Arial Unicode.ttf"
NX = dict(new_x=XPos.LMARGIN, new_y=YPos.NEXT)


class OpisPDF(FPDF):
    def header(self) -> None:
        if self.page_no() == 1:
            return
        self.set_font("ArialPL", size=8)
        self.set_text_color(100, 100, 100)
        self.cell(0, 6, "Opis projektu — Baza danych Szpital", align="R", **NX)
        self.set_text_color(0, 0, 0)
        self.ln(2)

    def footer(self) -> None:
        self.set_y(-12)
        self.set_font("ArialPL", size=8)
        self.set_text_color(100, 100, 100)
        self.cell(0, 8, f"Strona {self.page_no()}/{{nb}}", align="C")
        self.set_text_color(0, 0, 0)


def h1(pdf: OpisPDF, text: str) -> None:
    pdf.ln(3)
    pdf.set_font("ArialPL", size=14)
    pdf.multi_cell(0, 7.5, text, **NX)


def h3(pdf: OpisPDF, text: str) -> None:
    pdf.ln(1.5)
    pdf.set_font("ArialPL", size=11)
    pdf.multi_cell(0, 6, text, **NX)


def body(pdf: OpisPDF, text: str) -> None:
    pdf.set_font("ArialPL", size=10)
    pdf.multi_cell(0, 5.4, text, **NX)
    pdf.ln(0.8)


def bullet(pdf: OpisPDF, text: str) -> None:
    pdf.set_font("ArialPL", size=10)
    pdf.multi_cell(0, 5.4, f"• {text}", **NX)


def mono(pdf: OpisPDF, text: str) -> None:
    pdf.set_font("ArialPL", size=8.5)
    pdf.set_fill_color(245, 245, 245)
    pdf.multi_cell(0, 4.8, text, fill=True, **NX)
    pdf.ln(1)


def build() -> None:
    pdf = OpisPDF(format="A4", unit="mm")
    pdf.alias_nb_pages()
    pdf.set_auto_page_break(auto=True, margin=16)
    pdf.add_font("ArialPL", "", FONT)
    pdf.set_margins(16, 16, 16)
    pdf.add_page()

    pdf.set_font("ArialPL", size=17)
    pdf.multi_cell(0, 9, "Opis projektu — Baza danych Szpital", **NX)
    pdf.set_font("ArialPL", size=10.5)
    pdf.multi_cell(
        0,
        5.8,
        "Projekt zaliczeniowy: baza danych szpitala na Microsoft SQL Server (T-SQL). "
        "Opcjonalnie dołączone jest proste GUI w Pythonie do CRUD na tabeli Lek.",
        **NX,
    )
    pdf.ln(2)

    # ----- 1 -----
    h1(pdf, "1. Podstawowe założenia projektu")
    h3(pdf, "Cel")
    body(
        pdf,
        "Chciałem mieć bazę, w której da się obsłużyć typowy cykl pobytu w szpitalu — "
        "od przyjęcia pacjenta na łóżko, przez przeniesienia i diagnozy, aż po podania leków "
        "i wypis. Obok tego: oddziały, sale, dyżury personelu i podstawowa ewidencja zabiegów.",
    )
    h3(pdf, "Główne założenia")
    body(
        pdf,
        "Baza jest w pełni relacyjna, z kluczami obcymi i ograniczeniami CHECK tam, gdzie da się "
        "to zapisać w schemacie. Osoby są zamodelowane przez dziedziczenie: wspólna tabela Osoba "
        "oraz Pacjent, Lekarz i Pielegniarka z tym samym OsobaID.",
    )
    body(
        pdf,
        "Część atrybutów zmienia się w czasie. Zajętość łóżka, diagnoza czy dyżur mają przedział "
        "DataOd/DataDo (NULL na końcu oznacza wpis nadal otwarty). Dla leków użyłem tabeli "
        "temporalnej (Lek + LekHistoria), żeby dało się odtworzyć stan magazynu „jak było wtedy”.",
    )
    body(
        pdf,
        "Reguły typu „nie wypisuj bez diagnozy głównej” albo „nie zajmuj zajętego łóżka” siedzą "
        "w procedurach i wyzwalaczach, a nie tylko w aplikacji. Skrypty są napisane tak, żeby "
        "dało się je odpalić ponownie (DROP IF EXISTS, batche rozdzielone GO).",
    )
    h3(pdf, "Możliwości")
    body(
        pdf,
        "Z poziomu T-SQL można przyjąć pacjenta na wolne sprawne łóżko, przenieść go, dodać "
        "diagnozę ICD-10, zarejestrować podanie leku (ze zmniejszeniem stanu) i wypisać — o ile "
        "jest otwarta diagnoza główna. Są widoki pod raporty (kto leży, jak zajęte są oddziały, "
        "grafik dyżurów) oraz skrypt backupów FULL + DIFF + LOG z odtworzeniem na Szpital_test. "
        "GUI pozwala przeglądać i edytować leki bez ręcznego SQL.",
    )
    h3(pdf, "Ograniczenia przyjęte przy projektowaniu")
    body(
        pdf,
        "Świadomie uprościłem kilka rzeczy. Pacjent może mieć tylko jedną aktywną hospitalizację; "
        "hospitalizacja i łóżko — co najwyżej jedno otwarte przypisanie naraz. Nie budowałem "
        "pełnego systemu klinicznego — zależy mi na poprawnym modelu i logice po stronie "
        "SQL Servera. Nazwy obiektów są bez polskich znaków (wymóg czytelności w T-SQL); "
        "PESEL trzymam jako CHAR(11), daty z czasem jako DATETIME2(0).",
    )

    # ----- 2 -----
    h1(pdf, "2. Diagram ER")
    body(
        pdf,
        "Diagram jest w docs/ER.drawio (eksport PNG poniżej). Pokazuje encje, atrybuty i związki, "
        "w tym dziedziczenie osób.",
    )
    body(
        pdf,
        "W skrócie: oddział ma sale, sala ma łóżka; hospitalizacja łączy pacjenta z lekarzem "
        "prowadzącym i z historią łóżek; diagnozy wiszą na hospitalizacji i na słowniku Choroba "
        "(ICD-10); podania leków łączą hospitalizację, lek i pielęgniarkę; dyżur to osoba + oddział "
        "+ przedział czasu; zabiegi są powiązane z hospitalizacją przez ZabiegPacjenta.",
    )
    if DIAGRAM.exists():
        pdf.ln(1)
        pdf.image(str(DIAGRAM), w=pdf.epw)
        pdf.ln(1.5)
        pdf.set_font("ArialPL", size=8)
        pdf.set_text_color(80, 80, 80)
        pdf.multi_cell(0, 4, "Rys. 1. Diagram ER / schemat relacji", **NX)
        pdf.set_text_color(0, 0, 0)

    # ----- 3 -----
    h1(pdf, "3. Schemat bazy danych (diagram relacji)")
    body(
        pdf,
        "Docelowy schemat tabel (kolumny, typy, PK/FK) jest w docs/SCHEMAT.md. Na diagramie "
        "w draw.io widać już tabele i klucze obce, więc ten sam rysunek pełni też rolę diagramu "
        "relacji po implementacji — nie robiłem osobnej wersji tylko pod PDF.",
    )
    h3(pdf, "Tabele")
    body(
        pdf,
        "W bazie jest 16 tabel użytkowych plus automatyczna LekHistoria z versioningu.",
    )
    body(
        pdf,
        "Osoba trzyma PESEL, imię, nazwisko, datę urodzenia itd. Pacjent dokłada grupę krwi "
        "i uczulenia, Lekarz — PWZ i specjalizację, Pielegniarka — numer PWZP. Struktura szpitala "
        "to Oddzial → Sala → Lozko.",
    )
    body(
        pdf,
        "Hospitalizacja opisuje pobyt (DataPrzyjecia, opcjonalnie DataWypisu, tryb, status). "
        "HistoriaLozek mówi, na którym łóżku pacjent leżał i kiedy. Diagnoza wskazuje kod ICD-10 "
        "i czy rozpoznanie jest główne, czy współistniejące. Lek to magazyn (po włączeniu "
        "temporalności: okres ValidFrom/ValidTo). PodanieLeku, Dyzur, Zabieg i ZabiegPacjenta "
        "domykają pozostałe procesy.",
    )
    body(pdf, "Definicje DDL: sql/01_tabele.sql; SYSTEM_VERSIONING: sql/07_temporalne.sql.")

    # ----- 4 -----
    h1(pdf, "4. Dodatkowe więzy integralności danych")
    body(pdf, "Poza kluczami głównymi i obcymi:")
    h3(pdf, "CHECK")
    body(
        pdf,
        "Dla historii łóżek, diagnoz i dyżurów: DataDo jest NULL albo późniejsze niż DataOd. "
        "Analogicznie wypis nie może być wcześniejszy niż przyjęcie. Stan magazynowy nie spada "
        "poniżej zera, ilość w podaniu musi być dodatnia. Są też CHECK-i na typ łóżka, tryb "
        "i status hospitalizacji, typ diagnozy, płeć, grupę krwi oraz format PESEL (11 cyfr).",
    )
    h3(pdf, "Unikalność")
    body(
        pdf,
        "PESEL, numery PWZ/PWZP i nazwa oddziału są unikalne; numer sali — w ramach oddziału. "
        "Ważniejsze są trzy indeksy filtrowane: w danym momencie łóżko może mieć tylko jeden "
        "otwarty wpis, hospitalizacja tylko jedną bieżącą lokalizację, a pacjent tylko jedną "
        "hospitalizację bez wypisu. Bez tego łatwo byłoby „położyć” dwóch pacjentów na to samo "
        "łóżko samym INSERT-em.",
    )
    h3(pdf, "Poza schematem")
    body(
        pdf,
        "Część reguł jest w kodzie procedur i triggerów: wypis bez diagnozy głównej jest "
        "odrzucany, dyżury tej samej osoby nie mogą się nakładać, przy podaniu leku schodzi stan "
        "(albo leci błąd), a hospitalizacji z historią łóżek nie da się skasować zwykłym DELETE. "
        "Nowa diagnoza główna zamyka poprzednią otwartą główną, żeby nie wisiały dwie naraz.",
    )

    # ----- 5 -----
    h1(pdf, "5. Utworzone indeksy")
    body(pdf, "Plik: sql/02_indeksy.sql.")
    body(
        pdf,
        "Filtrowane UNIQUE (WHERE DataDo IS NULL / DataWypisu IS NULL) pilnują otwartych wpisów — "
        "to nie jest optymalizacja „na prędkość”, tylko twarda reguła biznesowa wymuszona "
        "przez silnik.",
    )
    body(
        pdf,
        "Pozostałe indeksy są pod typowe zapytania i widoki: Hospitalizacja(PacjentID) "
        "i Hospitalizacja(Status) pod listę obecnych oraz historię pacjenta; "
        "Diagnoza(HospitalizacjaID) i Diagnoza(KodICD10) pod szczegóły pobytu i statystyki "
        "rozpoznań; Dyzur(OsobaID, DataOd) pod grafik i sprawdzanie nakładania; "
        "Osoba(Nazwisko, Imie) pod wyszukiwanie; PodanieLeku(HospitalizacjaID) pod leki "
        "w ramach pobytu.",
    )

    # ----- 6 -----
    h1(pdf, "6. Opis stworzonych widoków")
    body(
        pdf,
        "W sql/04_widoki_funkcje.sql są cztery funkcje i siedem widoków (razem 11 obiektów "
        "pod wymaganie „widoki lub funkcje”).",
    )
    h3(pdf, "Funkcje")
    body(
        pdf,
        "fn_Wiek liczy pełne lata na wskazany dzień. fn_CzasPobytu — ile dni minęło od przyjęcia "
        "do wypisu (albo do „teraz”, jeśli pacjent jeszcze leży). fn_WolneLozka(@OddzialID) "
        "zwraca sprawne łóżka bez otwartego wpisu w historii. fn_HistoriaLozekPacjenta(@PacjentID) "
        "składa ścieżkę łóżek po wszystkich hospitalizacjach pacjenta.",
    )
    h3(pdf, "Widoki")
    body(
        pdf,
        "vw_ObecniPacjenci to aktualny stan: kto jest przyjęty i na którym łóżku. "
        "vw_ZajetoscOddzialow porównuje liczbę sprawnych łóżek z zajętymi i liczy procent. "
        "vw_WolneLozka robi to samo w skali całego szpitala. vw_HistoriaPacjenta łączy "
        "hospitalizacje z łóżkami i diagnozami — wygodne przy pokazywaniu jednego pacjenta. "
        "vw_ObciazenieLekarzy pokazuje, ilu aktywnych pacjentów ma każdy lekarz. "
        "vw_NajczestszeRozpoznania agreguje diagnozy główne po ICD-10. vw_GrafikDyzurow "
        "wypłaszcza dyżury z imieniem, nazwiskiem i oddziałem.",
    )

    # ----- 7 -----
    h1(pdf, "7. Opis procedur składowanych")
    body(
        pdf,
        "Sześć procedur w sql/05_procedury.sql. Każda zaczyna od walidacji parametrów, działa "
        "w transakcji (XACT_ABORT, TRY/CATCH) i przy błędzie rzuca THROW z własnym numerem.",
    )
    body(
        pdf,
        "sp_PrzyjmijPacjenta zakłada hospitalizację i pierwszy wpis w HistoriaLozek, ale tylko "
        "gdy pacjent nie ma już otwartego pobytu, a łóżko jest sprawne i wolne. "
        "sp_PrzeniesPacjenta wstawia nowe otwarte przypisanie — domknięcie poprzedniego robi "
        "wyzwalacz INSTEAD OF (inaczej filtrowany UNIQUE by się wyłożył). sp_DodajDiagnoze "
        "dopina rozpoznanie ICD-10. sp_PodajLek rejestruje podanie; stan magazynowy docina "
        "trigger (procedura i tak sprawdza dostępność wcześniej, żeby dostać czytelniejszy "
        "komunikat). sp_WypiszPacjenta ustawia datę wypisu i status, o ile jest otwarta diagnoza "
        "główna. sp_RaportOddzialu zwraca kilka zbiorów wynikowych: zajętość, obecnych pacjentów "
        "i dyżury na dziś.",
    )

    # ----- 8 -----
    h1(pdf, "8. Opis wyzwalaczy")
    body(
        pdf,
        "Sześć triggerów w sql/06_triggery.sql, pisanych set-based po inserted/deleted "
        "(bez założenia, że wstawiany jest jeden wiersz).",
    )
    body(
        pdf,
        "trg_HistoriaLozek_Przeniesienie (INSTEAD OF INSERT) zamyka poprzedni otwarty wpis "
        "hospitalizacji i wstawia nowy; jeśli łóżko jest już zajęte przez kogoś innego — błąd. "
        "Musiał być INSTEAD OF, bo unikalny indeks filtrowany odpala się przed AFTER.",
    )
    body(
        pdf,
        "trg_Hospitalizacja_Wypis (AFTER UPDATE) przy ustawieniu DataWypisu sprawdza diagnozę "
        "główną, zamyka bieżące łóżko i otwarte diagnozy. trg_Diagnoza_Glowna (AFTER INSERT) "
        "przy nowej głównej domyka starą główną. trg_Dyzur_Nakladanie (AFTER INSERT/UPDATE) "
        "nie pozwala na nachodzące się przedziały dla tej samej osoby. trg_PodanieLeku_Stan "
        "(AFTER INSERT) zmniejsza StanMagazynowy albo cofa operację, gdy leku brakuje. "
        "trg_Hospitalizacja_BlokadaUsuniecia (INSTEAD OF DELETE) blokuje usuwanie hospitalizacji, "
        "które mają już historię łóżek — żeby nie gubić ścieżki pobytu.",
    )

    # ----- 9 -----
    h1(pdf, "9. Skrypt tworzący bazę danych")
    body(pdf, "Kolejność skryptów:")
    for i, s in enumerate(
        [
            "sql/01_tabele.sql — baza Szpital, tabele, PK/FK/CHECK/DEFAULT",
            "sql/02_indeksy.sql — indeksy filtrowane i wspierające",
            "sql/03_dane.sql — przykładowe dane",
            "sql/04_widoki_funkcje.sql — funkcje i widoki",
            "sql/05_procedury.sql — procedury",
            "sql/06_triggery.sql — wyzwalacze",
            "sql/07_temporalne.sql — SYSTEM_VERSIONING na Lek",
            "sql/08_backup.sql — FULL, DIFF, LOG i restore na Szpital_test",
            "sql/09_zapytania.sql — zapytania demonstracyjne",
        ],
        1,
    ):
        bullet(pdf, f"{i}. {s}")
    pdf.ln(0.5)
    body(
        pdf,
        "Do sprawdzenia zachowania są też tests/test_widoki.sql, tests/test_procedury.sql "
        "i tests/test_triggery.sql. Cały DDL/DML zostawiłem w tych plikach zamiast wklejać tu "
        "kilkaset linii — w opisie ważniejsza jest kolejność i rola każdego kroku.",
    )
    h3(pdf, "Przykład indeksu filtrowanego")
    mono(
        pdf,
        "CREATE UNIQUE NONCLUSTERED INDEX UX_Hospitalizacja_Pacjent_Otwarte\n"
        "    ON dbo.Hospitalizacja (PacjentID)\n"
        "    WHERE DataWypisu IS NULL;",
    )

    # ----- 10 -----
    h1(pdf, "10. Typowe zapytania")
    body(
        pdf,
        "Zebrane w sql/09_zapytania.sql. Na obronie zwykle wystarczy kilka z nich.",
    )
    h3(pdf, "Obecni pacjenci")
    mono(pdf, "SELECT * FROM dbo.vw_ObecniPacjenci ORDER BY DataPrzyjecia;")
    h3(pdf, "Wolne łóżka na kardiologii (OddzialID = 1)")
    mono(pdf, "SELECT * FROM dbo.fn_WolneLozka(1);")
    h3(pdf, "Historia pacjenta")
    mono(
        pdf,
        "SELECT * FROM dbo.vw_HistoriaPacjenta WHERE PacjentID = 1;\n"
        "SELECT * FROM dbo.fn_HistoriaLozekPacjenta(1);",
    )
    h3(pdf, "Zajętość, rozpoznania, obciążenie, grafik")
    mono(
        pdf,
        "SELECT * FROM dbo.vw_ZajetoscOddzialow ORDER BY ProcentZajecia DESC;\n"
        "SELECT * FROM dbo.vw_NajczestszeRozpoznania;\n"
        "SELECT * FROM dbo.vw_ObciazenieLekarzy;\n"
        "SELECT * FROM dbo.vw_GrafikDyzurow ORDER BY DataOd;",
    )
    h3(pdf, "Raport i historia temporalna leku")
    mono(
        pdf,
        "EXEC dbo.sp_RaportOddzialu @OddzialID = 1;\n\n"
        "SELECT LekID, Nazwa, StanMagazynowy, ValidFrom, ValidTo\n"
        "FROM dbo.Lek FOR SYSTEM_TIME ALL\n"
        "WHERE LekID = 1\n"
        "ORDER BY ValidFrom;",
    )
    h3(pdf, "Wiek i długość pobytu")
    mono(
        pdf,
        "SELECT o.Imie, o.Nazwisko,\n"
        "       dbo.fn_Wiek(o.DataUrodzenia, CAST(SYSDATETIME() AS DATE)) AS Wiek,\n"
        "       dbo.fn_CzasPobytu(h.DataPrzyjecia, h.DataWypisu) AS DniPobytu\n"
        "FROM dbo.Hospitalizacja AS h\n"
        "JOIN dbo.Osoba AS o ON o.OsobaID = h.PacjentID\n"
        "WHERE h.DataWypisu IS NULL;",
    )
    h3(pdf, "Demo pod obronę")
    body(
        pdf,
        "Przyjęcie → przeniesienie na inne łóżko → próba zajęcia już zajętego (oczekiwany błąd) "
        "→ wypis → vw_HistoriaPacjenta.",
    )

    pdf.output(str(OUT))
    print(f"Zapisano: {OUT}")


if __name__ == "__main__":
    build()
