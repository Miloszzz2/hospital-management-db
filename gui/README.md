# GUI — CRUD tabeli Lek

Python 3 + tkinter/ttk + pymssql. Cały interfejs budowany kodem.

## Wymagania
- Baza `Szpital` (skrypty SQL do etapu 7)
- Python **3.12+** z Tk **8.6+** (nie systemowy 3.9 / Tk 8.5)

## Setup (uv)

```bash
cd gui
rm -rf .venv
uv venv --python 3.13
source .venv/bin/activate
uv pip install -r requirements.txt
cp .env.example .env   # uzupełnij DB_PASSWORD
python app.py
```

Sprawdzenie Tk:
```bash
python -c "import tkinter as tk; print(tk.TkVersion)"
```

## Operacje
Przeglądanie, dodanie, edycja, usunięcie leku. Usunięcie leku użytego w `PodanieLeku` pokazuje błąd FK.
