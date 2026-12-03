# Emka — Symulator emerytury mundurowej

Kalkulator wysokości emerytury policyjnej / mundurowej (art. 15, 15a, 15aa oraz 18b–18f ustawy o zaopatrzeniu emerytalnym funkcjonariuszy) napisany w **Lazarus / Free Pascal**.

> Poprzednia wersja kodu (archiwalna) została zachowana w gałęzi `archive/v1-legacy` oraz pod tagiem `v1-legacy`.

## Struktura projektu

- `src/` — aktywne moduły źródłowe i formularze (`.pas`, `.lfm`)
- `konfig/` — zewnętrzne tabele konfiguracyjne CSV (`podatki.csv`, `waloryzacje.csv`)
- `dlls/` — biblioteki OpenSSL 1.1 dla wersji 32-bit i 64-bit (`libcrypto-1_1*.dll`, `libssl-1_1*.dll`)
- `instalator/` — skrypt Inno Setup 6 (`emka.iss`) oraz skrypty budujące (`buduj_instalator.ps1`, `znajdz_lazarusa.ps1`)
- `skrypty/` — narzędzia pomocnicze (`zrob_zrzuty.ps1` do automatycznego odświeżania zrzutów ekranu w `docs/images/`)
- `docs/images/` — aktualne zrzuty ekranu aplikacji do `README.md`
- `project1.lpi`, `project1.lpr`, `project1.ico`, `project1.res` — plik projektu i zasoby Lazarusa

## Kompilacja (Lazarus / FPC)

```powershell
# Wersja 64-bit (emka-w64.exe)
C:\lazarus\lazbuild.exe -B --bm=Release project1.lpi

# Wersja 32-bit (emka-w32.exe)
C:\lazarus\lazbuild.exe -B --bm=Win32 project1.lpi
```

## Budowanie instalatora (Inno Setup 6)

```powershell
powershell -ExecutionPolicy Bypass -File .\instalator\buduj_instalator.ps1 -Rebuild
```

Instalator `Emka-Setup-<wersja>.exe` zapisywany jest w `instalator/output/` i automatycznie dobiera wersję 32-bit lub 64-bit podczas instalacji.

## Przykładowe wyliczenia

### Wyliczenie emerytury (art. 15 / 15a)
![Wyliczenie emerytury (art. 15)](docs/images/01-wyliczenie-emerytury.png)

### System od 01.01.2013 r. (art. 18 — 10 lat oraz import Excel / CSV)
![System art. 18 - tabela 10 lat i import Excel/CSV](docs/images/02-art18-10-lat.png)

### Przyszła emerytura (prognoza 15 lat)
![Przyszła emerytura](docs/images/03-przyszla-emerytura.png)

### Symulacja waloryzacji
![Symulacja waloryzacji](docs/images/04-symulacja-waloryzacji.png)
