# Hospital Management Database

A relational database for a hospital (wards, beds, stays) built on Microsoft SQL Server with T-SQL, plus a small Python GUI for managing the `Lek` (medication) table.

![ERD](docs/Diagram.drawio.png)

Table and column names in the schema are Polish identifiers (for example `Pacjent` = patient, `Lozko` = bed, `Hospitalizacja` = hospital stay). They're kept as they are in the code.

## What it shows

- **16 tables** with class-table inheritance: `Osoba` (person) is the parent of `Pacjent`, `Lekarz` (doctor) and `Pielegniarka` (nurse).
- **Constraints** in the schema: primary and foreign keys, `UNIQUE`, `CHECK` (dates, PESEL format, blood group, stock levels) and `DEFAULT`s.
- **Filtered unique indexes** that enforce business rules: one open bed assignment per bed, one open bed per stay, one active stay per patient.
- **4 functions and 7 views** for reports, such as current patients, ward occupancy and free beds.
- **6 stored procedures** (admit, transfer, add diagnosis, administer medication, discharge, ward report). The five that change data validate inputs inside a transaction and use `TRY...CATCH` + `THROW`. The ward report checks the ward id and uses `TRY...CATCH` + `THROW`, without opening a transaction.
- **6 triggers**, written set-based on `inserted`/`deleted`, for transfers, closing the previous main diagnosis, discharge rules, overlapping shifts, medication stock and blocking deletes.
- **Temporal table**: `Lek` uses `SYSTEM_VERSIONING` with a `LekHistoria` history table.
- **Backups**: FULL + DIFFERENTIAL + LOG backups, `RESTORE VERIFYONLY`, and a restore to a test database.
- **SQL test scripts** for views, procedures and triggers.
- **GUI**: Python + tkinter + pymssql, CRUD on the `Lek` table.

## Repo structure

```
sql/        schema, indexes, sample data, views, procedures, triggers, temporal table, backups, queries
tests/      SQL test scripts
gui/        optional Python GUI (tkinter + pymssql)
docs/       ERD (ER.drawio, Diagram.drawio.png), schema description, project write-up (Polish)
```

## Requirements

- SQL Server (local or Docker)
- A T-SQL client: the MSSQL extension in VS Code/Cursor, or Azure Data Studio
- (optional, for the GUI) Python 3.12+ with Tk 8.6+

## SQL Server in Docker

```bash
docker run -e "ACCEPT_EULA=Y" -e "MSSQL_SA_PASSWORD=Your_strong_Password123" \
  -p 1433:1433 --name szpital-sql \
  -d mcr.microsoft.com/mssql/server:2022-latest
```

Connect to `localhost,1433` as `sa` with the password above.

## Running the scripts

Run the files **in this order**:

1. `sql/01_tabele.sql`: database and tables
2. `sql/02_indeksy.sql`: indexes
3. `sql/03_dane.sql`: sample data
4. `sql/04_widoki_funkcje.sql`: functions and views
5. `sql/05_procedury.sql`: stored procedures
6. `sql/06_triggery.sql`: triggers
7. `sql/07_temporalne.sql`: system versioning on `Lek`
8. `sql/08_backup.sql`: backup and restore (adjust paths to your setup)
9. `sql/09_zapytania.sql`: typical queries

## Tests

Run after the matching stages:

- `tests/test_widoki.sql`
- `tests/test_procedury.sql`
- `tests/test_triggery.sql`

## Example queries

From `sql/09_zapytania.sql`:

```sql
-- Current patients in the hospital
SELECT * FROM dbo.vw_ObecniPacjenci
ORDER BY DataPrzyjecia;

-- Free beds in the cardiology ward (OddzialID = 1)
SELECT * FROM dbo.fn_WolneLozka(1);
```

## GUI

See `gui/README.md`. Short version:

```bash
cd gui
rm -rf .venv
uv venv --python 3.13
source .venv/bin/activate
uv pip install -r requirements.txt
cp .env.example .env   # fill in DB_PASSWORD
python app.py
```

## Documentation

The rest of the docs are in Polish:

- Schema: `docs/SCHEMAT.md`
- ER diagram source: `docs/ER.drawio`
- Project write-up (PDF): `docs/opis/opis_projektu.pdf` (Markdown source: `docs/opis/opis_projektu.md`)
- Backup strategy: `docs/opis/backup.md`
