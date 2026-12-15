"""
Aplikacja GUI (tkinter + ttk + pymssql): CRUD na tabeli Lek.
"""

from __future__ import annotations

import tkinter as tk
from pathlib import Path
from tkinter import messagebox, ttk

import db

ICON_PATH = Path(__file__).resolve().parent / "icon.png"


class AplikacjaLeki(tk.Tk):
    def __init__(self) -> None:
        super().__init__()
        self.title("Szpital — zarządzanie lekami")
        self.geometry("880x560")
        self.minsize(720, 480)
        self.configure(bg="#f4f6f8")
        self._ustaw_ikone()

        self._lek_id: int | None = None
        self._setup_style()
        self._build_ui()
        self.after(100, self.odswiez)

    def _ustaw_ikone(self) -> None:
        # Klasyczny rozmiar okna: 128px (nie pełne 1024).
        base = Path(__file__).resolve().parent
        for name in ("icon_128.png", "icon_dock.png", "icon.png"):
            icon_file = base / name
            if icon_file.is_file():
                break
        else:
            return
        try:
            icon = tk.PhotoImage(file=str(icon_file))
            self.iconphoto(True, icon)
            self._icon = icon
        except tk.TclError:
            pass

    def _setup_style(self) -> None:
        style = ttk.Style(self)
        if "clam" in style.theme_names():
            style.theme_use("clam")
        style.configure("Title.TLabel", font=("Helvetica", 16, "bold"), background="#1565c0", foreground="white")
        style.configure("TFrame", background="#f4f6f8")
        style.configure("TLabel", background="#f4f6f8", foreground="#222222")
        style.configure("TLabelframe", background="#f4f6f8", foreground="#222222")
        style.configure("TLabelframe.Label", background="#f4f6f8", foreground="#222222")
        style.configure("Treeview", rowheight=26, font=("Helvetica", 11))
        style.configure("Treeview.Heading", font=("Helvetica", 11, "bold"))
        style.configure("TButton", padding=(10, 6))

    def _build_ui(self) -> None:
        title = ttk.Label(self, text="  Szpital — leki", style="Title.TLabel")
        title.pack(fill=tk.X)

        root = ttk.Frame(self, padding=12)
        root.pack(fill=tk.BOTH, expand=True)

        # Lista
        list_frame = ttk.Frame(root)
        list_frame.pack(fill=tk.BOTH, expand=True)

        cols = ("LekID", "Nazwa", "SubstancjaCzynna", "Postac", "StanMagazynowy")
        self.tree = ttk.Treeview(list_frame, columns=cols, show="headings", selectmode="browse")
        headings = {
            "LekID": ("ID", 60),
            "Nazwa": ("Nazwa", 200),
            "SubstancjaCzynna": ("Substancja czynna", 220),
            "Postac": ("Postać", 120),
            "StanMagazynowy": ("Stan", 80),
        }
        for key, (text, width) in headings.items():
            self.tree.heading(key, text=text)
            self.tree.column(key, width=width, anchor=tk.W if key != "StanMagazynowy" else tk.E)

        scroll = ttk.Scrollbar(list_frame, orient=tk.VERTICAL, command=self.tree.yview)
        self.tree.configure(yscrollcommand=scroll.set)
        self.tree.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scroll.pack(side=tk.RIGHT, fill=tk.Y)
        self.tree.bind("<<TreeviewSelect>>", self._on_select)

        # Formularz
        form = ttk.LabelFrame(root, text="Formularz", padding=10)
        form.pack(fill=tk.X, pady=(12, 8))

        self.var_nazwa = tk.StringVar()
        self.var_subst = tk.StringVar()
        self.var_postac = tk.StringVar()
        self.var_stan = tk.StringVar()

        self._row(form, 0, "Nazwa", self.var_nazwa)
        self._row(form, 1, "Substancja czynna", self.var_subst)
        self._row(form, 2, "Postać", self.var_postac)
        self._row(form, 3, "Stan magazynowy", self.var_stan)

        # Przyciski
        btns = ttk.Frame(root)
        btns.pack(fill=tk.X)
        ttk.Button(btns, text="Dodaj", command=self.dodaj).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(btns, text="Zapisz zmiany", command=self.zapisz).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(btns, text="Usuń", command=self.usun).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(btns, text="Odśwież", command=self.odswiez).pack(side=tk.LEFT, padx=(0, 6))
        ttk.Button(btns, text="Wyczyść", command=self.wyczysc).pack(side=tk.LEFT)

        self.status = ttk.Label(root, text="")
        self.status.pack(fill=tk.X, pady=(10, 0))

    @staticmethod
    def _row(parent: ttk.LabelFrame, row: int, label: str, var: tk.StringVar) -> None:
        ttk.Label(parent, text=label, width=18).grid(row=row, column=0, sticky=tk.W, pady=3, padx=(0, 8))
        ttk.Entry(parent, textvariable=var).grid(row=row, column=1, sticky=tk.EW, pady=3)
        parent.columnconfigure(1, weight=1)

    def odswiez(self) -> None:
        try:
            leki = db.pobierz_leki()
        except Exception as exc:
            messagebox.showerror("Błąd bazy", db.komunikat_bledu(exc))
            self.status.config(text="Błąd połączenia z bazą.")
            return

        for i in self.tree.get_children():
            self.tree.delete(i)
        for lek in leki:
            self.tree.insert(
                "",
                tk.END,
                iid=str(lek["LekID"]),
                values=(
                    lek["LekID"],
                    lek["Nazwa"],
                    lek["SubstancjaCzynna"],
                    lek["Postac"],
                    lek["StanMagazynowy"],
                ),
            )
        self.status.config(text=f"{len(leki)} leków")

    def _on_select(self, _event: object = None) -> None:
        sel = self.tree.selection()
        if not sel:
            return
        vals = self.tree.item(sel[0], "values")
        self._lek_id = int(vals[0])
        self.var_nazwa.set(vals[1])
        self.var_subst.set(vals[2])
        self.var_postac.set(vals[3])
        self.var_stan.set(vals[4])

    def wyczysc(self) -> None:
        self._lek_id = None
        self.var_nazwa.set("")
        self.var_subst.set("")
        self.var_postac.set("")
        self.var_stan.set("")
        self.tree.selection_remove(self.tree.selection())

    def _waliduj(self) -> tuple[str, str, str, int] | None:
        nazwa = self.var_nazwa.get().strip()
        subst = self.var_subst.get().strip()
        postac = self.var_postac.get().strip()
        stan_s = self.var_stan.get().strip()
        if not nazwa:
            messagebox.showwarning("Walidacja", "Nazwa nie może być pusta.")
            return None
        if not subst:
            messagebox.showwarning("Walidacja", "Substancja czynna jest wymagana.")
            return None
        if not postac:
            messagebox.showwarning("Walidacja", "Postać jest wymagana.")
            return None
        try:
            stan = int(stan_s)
        except ValueError:
            messagebox.showwarning("Walidacja", "Stan magazynowy musi być liczbą całkowitą.")
            return None
        if stan < 0:
            messagebox.showwarning("Walidacja", "Stan magazynowy musi być >= 0.")
            return None
        return nazwa, subst, postac, stan

    def dodaj(self) -> None:
        dane = self._waliduj()
        if not dane:
            return
        try:
            new_id = db.dodaj_lek(*dane)
            messagebox.showinfo("Sukces", f"Dodano lek ID={new_id}.")
            self.odswiez()
            self.wyczysc()
        except Exception as exc:
            messagebox.showerror("Błąd bazy", db.komunikat_bledu(exc))

    def zapisz(self) -> None:
        if self._lek_id is None:
            messagebox.showwarning("Uwaga", "Wybierz lek z listy.")
            return
        dane = self._waliduj()
        if not dane:
            return
        try:
            db.edytuj_lek(self._lek_id, *dane)
            messagebox.showinfo("Sukces", "Zapisano zmiany.")
            self.odswiez()
        except Exception as exc:
            messagebox.showerror("Błąd bazy", db.komunikat_bledu(exc))

    def usun(self) -> None:
        if self._lek_id is None:
            messagebox.showwarning("Uwaga", "Wybierz lek z listy.")
            return
        if not messagebox.askyesno("Potwierdzenie", f"Usunąć lek ID={self._lek_id}?"):
            return
        try:
            db.usun_lek(self._lek_id)
            messagebox.showinfo("Sukces", "Usunięto lek.")
            self.odswiez()
            self.wyczysc()
        except Exception as exc:
            messagebox.showerror("Błąd bazy", db.komunikat_bledu(exc))


def main() -> None:
    AplikacjaLeki().mainloop()


if __name__ == "__main__":
    main()
