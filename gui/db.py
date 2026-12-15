"""
Warstwa dostępu do bazy: pymssql + CRUD na tabeli Lek (temporalnej).
Kolumn ValidFrom/ValidTo nie odczytujemy w liście ani nie ustawiamy przy INSERT/UPDATE.
pymssql nie wymaga ODBC Driver / OpenSSL po stronie macOS.
"""

from __future__ import annotations

import os
from contextlib import contextmanager
from typing import Any, Iterator

import pymssql
from dotenv import load_dotenv

load_dotenv()


def _parse_server(server: str) -> tuple[str, int]:
    """localhost,1433 → (localhost, 1433)."""
    host, _, port = server.partition(",")
    return host.strip() or "localhost", int(port.strip() or "1433")


@contextmanager
def polaczenie() -> Iterator[pymssql.Connection]:
    """Krótkie połączenie z commit/rollback."""
    host, port = _parse_server(os.getenv("DB_SERVER", "localhost,1433"))
    conn = pymssql.connect(
        server=host,
        port=port,
        user=os.getenv("DB_USER", "sa"),
        password=os.getenv("DB_PASSWORD", ""),
        database=os.getenv("DB_DATABASE", "Szpital"),
        autocommit=False,
    )
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def pobierz_leki() -> list[dict[str, Any]]:
    sql = """
        SELECT LekID, Nazwa, SubstancjaCzynna, Postac, StanMagazynowy
        FROM dbo.Lek
        ORDER BY LekID
    """
    with polaczenie() as conn:
        cur = conn.cursor(as_dict=True)
        cur.execute(sql)
        return list(cur.fetchall())


def dodaj_lek(nazwa: str, substancja: str, postac: str, stan: int) -> int:
    sql = """
        INSERT INTO dbo.Lek (Nazwa, SubstancjaCzynna, Postac, StanMagazynowy)
        OUTPUT INSERTED.LekID
        VALUES (%s, %s, %s, %s)
    """
    with polaczenie() as conn:
        cur = conn.cursor()
        cur.execute(sql, (nazwa, substancja, postac, stan))
        row = cur.fetchone()
        return int(row[0])


def edytuj_lek(lek_id: int, nazwa: str, substancja: str, postac: str, stan: int) -> None:
    sql = """
        UPDATE dbo.Lek
        SET Nazwa = %s, SubstancjaCzynna = %s, Postac = %s, StanMagazynowy = %s
        WHERE LekID = %s
    """
    with polaczenie() as conn:
        cur = conn.cursor()
        cur.execute(sql, (nazwa, substancja, postac, stan, lek_id))
        if cur.rowcount == 0:
            raise LookupError(f"Nie znaleziono leku o ID={lek_id}.")


def usun_lek(lek_id: int) -> None:
    sql = "DELETE FROM dbo.Lek WHERE LekID = %s"
    with polaczenie() as conn:
        cur = conn.cursor()
        cur.execute(sql, (lek_id,))
        if cur.rowcount == 0:
            raise LookupError(f"Nie znaleziono leku o ID={lek_id}.")


def komunikat_bledu(exc: BaseException) -> str:
    """Wyciąga czytelny tekst z wyjątku pymssql (w tym THROW z triggerów)."""
    if isinstance(exc, pymssql.Error):
        parts = [str(a) for a in exc.args if a is not None]
        return "\n".join(parts) if parts else str(exc)
    return str(exc)
