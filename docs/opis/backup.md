# Strategia kopii zapasowych — baza Szpital

## Model odzyskiwania
Baza pracuje w trybie **FULL RECOVERY**, co umożliwia kopie logu transakcji i odtwarzanie do wskazanego momentu (point-in-time).

## Częstotliwość

| Typ | Częstotliwość | Plik (przykład) |
|-----|---------------|-----------------|
| Pełna (FULL) | co tydzień (np. niedziela 02:00) | `Szpital_full.bak` |
| Różnicowa (DIFF) | codziennie (np. 02:30) | `Szpital_diff.bak` |
| Log transakcji | co godzinę | `Szpital_log.trn` |

## Miejsce przechowywania
- Katalog lokalny serwera SQL (np. `/var/opt/mssql/data/` w Dockerze lub `C:\SQLBackups\` w Windows).
- Rekomendacja: druga kopia na osobnym nośniku / udziale sieciowym (reguła 3-2-1).
- Pliki `.bak` / `.trn` nie powinny trafiać do repozytorium gita (zob. `.gitignore`).

## Test odtwarzania
Skrypt `sql/08_backup.sql` wykonuje:
1. BACKUP DATABASE (FULL), DIFFERENTIAL, BACKUP LOG
2. RESTORE VERIFYONLY
3. RESTORE na bazę `Szpital_test` (FULL WITH NORECOVERY → DIFF → LOG WITH RECOVERY)

Test restore należy powtarzać okresowo (np. raz w miesiącu) i odnotować wynik w dokumentacji.

## RPO / RTO (dane medyczne)
- **RPO** (Recovery Point Objective): przy logu co godzinę — do ok. 1 godziny utraty danych; dla danych medycznych docelowo krócej (np. 15 min) w środowisku produkcyjnym.
- **RTO** (Recovery Time Objective): odtworzenie FULL+DIFF+LOG na bazę testową powinno zamykać się w dziesiątkach minut; w produkcji planować RTO ≤ 1–2 h zależnie od rozmiaru bazy.
- Uzasadnienie: hospitalizacje i podania leków to dane krytyczne dla ciągłości leczenia — utrata dobowa jest niedopuszczalna, stąd FULL + DIFF + LOG zamiast samego Simple/pełnej kopii.

## Harmonogram

### SQL Server Agent (Standard/Enterprise)
Joby: `Szpital_Full` (tygodniowo), `Szpital_Diff` (codziennie), `Szpital_Log` (co godzinę), wywołujące `sqlcmd` / kroki T-SQL z `08_backup.sql`.

### Express (brak Agenta): Harmonogram zadań Windows / cron + sqlcmd
```bash
sqlcmd -S localhost,1433 -U sa -P '***' -i sql/08_backup.sql
```
Na macOS/Linux z Dockerem: `docker exec` + `sqlcmd` w kontenerze albo cron na hoście.
