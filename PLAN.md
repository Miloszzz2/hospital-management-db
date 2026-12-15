# Projekt Szpital — plan

Baza danych szpitala: oddziały, łóżka i hospitalizacje.
System: Microsoft SQL Server (T-SQL). GUI: Python + tkinter + pymssql.

## Decyzje

- 14 tabel (12 bazowych + Zabieg, ZabiegPacjenta)
- GUI w zakresie (CRUD na tabeli Lek)
- Jeden etap = jedna sesja = jeden commit (commit na prośbę)
- Nie zmieniać `docs/SCHEMAT.md` bez wyraźnej prośby

## Checklista oceny

| Wymaganie | Cel w projekcie |
|-----------|-----------------|
| Min. 10 tabel | 16 tabel |
| Dane zmienne w czasie | HistoriaLozek, Diagnoza + temporalna Lek |
| Dziedziczenie | Osoba → Pacjent / Lekarz / Pielegniarka |
| 10 widoków lub funkcji | 7 widoków + 4 funkcje = 11 |
| Min. 5 procedur | 6 |
| Min. 5 wyzwalaczy | 6 |
| Strategia backupów | pełna + różnicowa + log, restore |
| Diagram ER + schemat relacji, opis PDF | docs/ER.drawio, docs/opis/ |
| GUI (opcjonalnie) | Python + tkinter + pymssql, CRUD Lek |

## Etapy

0. Setup (struktura, reguły, SCHEMAT, README)
1. Tabele (`sql/01_tabele.sql`)
2. Indeksy (`sql/02_indeksy.sql`)
3. Dane (`sql/03_dane.sql`)
4. Widoki i funkcje (`sql/04_widoki_funkcje.sql`)
5. Procedury (`sql/05_procedury.sql`)
6. Wyzwalacze (`sql/06_triggery.sql`)
7. Tabela temporalna (`sql/07_temporalne.sql`)
8. Backupy (`sql/08_backup.sql`)
9. Zapytania (`sql/09_zapytania.sql`)
10. Dokumentacja do PDF (`docs/opis/`)
11. GUI (`gui/`)

## Obiekty

**Widoki:** vw_ObecniPacjenci, vw_ZajetoscOddzialow, vw_WolneLozka, vw_HistoriaPacjenta, vw_ObciazenieLekarzy, vw_NajczestszeRozpoznania, vw_GrafikDyzurow

**Funkcje:** fn_Wiek, fn_CzasPobytu, fn_WolneLozka, fn_HistoriaLozekPacjenta

**Procedury:** sp_PrzyjmijPacjenta, sp_PrzeniesPacjenta, sp_DodajDiagnoze, sp_PodajLek, sp_WypiszPacjenta, sp_RaportOddzialu

**Wyzwalacze:** trg_HistoriaLozek_Przeniesienie, trg_Hospitalizacja_Wypis, trg_Diagnoza_Glowna, trg_Dyzur_Nakladanie, trg_PodanieLeku_Stan, trg_Hospitalizacja_BlokadaUsuniecia

## Demo na obronę

Przyjęcie → przeniesienie → próba zajęcia zajętego łóżka (błąd) → wypis → historia pacjenta.
