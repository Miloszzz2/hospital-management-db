# Baza danych Szpital

Projekt zaliczeniowy: oddziały, łóżka i hospitalizacje na Microsoft SQL Server (T-SQL).
Opcjonalne GUI: Python + tkinter + pyodbc (CRUD na tabeli `Lek`).

## Wymagania

- SQL Server (lokalnie lub Docker)
- Klient T-SQL: rozszerzenie MSSQL w VS Code/Cursor albo Azure Data Studio
- (opcjonalnie) Python 3 — folder `gui/` (pymssql)

## SQL Server w Dockerze

```bash
docker run -e "ACCEPT_EULA=Y" -e "MSSQL_SA_PASSWORD=Your_strong_Password123" \
  -p 1433:1433 --name szpital-sql \
  -d mcr.microsoft.com/mssql/server:2022-latest
```

Połączenie: `localhost,1433`, login `sa`, hasło jak powyżej.

## Uruchamianie skryptów (kolejność)

Uruchamiaj pliki **po kolei**:

1. `sql/01_tabele.sql` — baza i tabele
2. `sql/02_indeksy.sql` — indeksy
3. `sql/03_dane.sql` — dane testowe
4. `sql/04_widoki_funkcje.sql` — funkcje i widoki
5. `sql/05_procedury.sql` — procedury
6. `sql/06_triggery.sql` — wyzwalacze
7. `sql/07_temporalne.sql` — system versioning na `Lek`
8. `sql/08_backup.sql` — backup i restore (ścieżki dostosuj do środowiska)
9. `sql/09_zapytania.sql` — typowe zapytania

## Testy

Po odpowiednich etapach:

- `tests/test_widoki.sql`
- `tests/test_procedury.sql`
- `tests/test_triggery.sql`

## Dokumentacja

- Model: `docs/SCHEMAT.md`
- Diagram ER: `docs/ER.drawio`
- Plan: `PLAN.md`
- Opis projektu (PDF): `docs/opis/opis_projektu.pdf` (źródło MD: `docs/opis/opis_projektu.md`)

## GUI

Zobacz `gui/README.md`.
