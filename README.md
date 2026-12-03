# Emka — Symulator emerytury mundurowej

Kalkulator wysokości emerytury policyjnej / mundurowej (art. 15, 15a, 15aa oraz 18b–18f ustawy o zaopatrzeniu emerytalnym funkcjonariuszy) napisany w **Lazarus / Free Pascal**.

> Poprzednia wersja kodu (archiwalna) została zachowana w gałęzi `archive/v1-legacy` oraz pod tagiem `v1-legacy`.

## Struktura projektu

- `src/` — aktywne moduły źródłowe i formularze (`.pas`, `.lfm`)
- `konfig/` — zewnętrzne tabele konfiguracyjne CSV (`podatki.csv`, `waloryzacje.csv`)
- `dlls/` — biblioteki OpenSSL 1.1 dla wersji 32-bit i 64-bit (`libcrypto-1_1*.dll`, `libssl-1_1*.dll`)
- `instalator/` — skrypt Inno Setup 6 (`emka.iss`) oraz skrypt budujący (`buduj_instalator.ps1`)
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

![image](https://github.com/user-attachments/assets/d8c338eb-3d83-48ea-9204-9229e5e4ad92)
![image](https://github.com/user-attachments/assets/52f62e55-ad03-4f4c-a7bc-8faae46a94e1)
![image](https://github.com/user-attachments/assets/f589ed13-f390-4095-8f23-a706e259dda2)
