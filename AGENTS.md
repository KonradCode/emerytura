# Reguły projektu Emka

## Budowanie binarek i instalatora

- Każde budowanie binarek (`emka-w64.exe`, `emka-w32.exe`) musi kończyć się również wygenerowaniem instalatora Inno Setup (`instalator/output/Emka-Setup-<wersja>.exe`).
- Przed rozpoczęciem budowania (jeśli użytkownik nie określił tego wprost w poleceniu) **poinformuj użytkownika o bieżącym numerze wersji** z `project1.lpi` i **zapytaj, czy podbić numer `BuildNr`** (`-Rebuild` bez `-NoBump`) czy budować na obecnej wersji (`-Rebuild -NoBump`).
- Użyj skryptu `instalator/buduj_instalator.ps1`:
  - z podbiciem wersji (`BuildNr + 1`): `powershell -ExecutionPolicy Bypass -File .\instalator\buduj_instalator.ps1 -Rebuild`
  - na obecnej wersji: `powershell -ExecutionPolicy Bypass -File .\instalator\buduj_instalator.ps1 -Rebuild -NoBump`
- Skrypt automatycznie wyszukuje instalację Lazarusa (`instalator/znajdz_lazarusa.ps1`) oraz Inno Setup 6 (`ISCC.exe`), kompiluje tryby `Release` (64-bit) oraz `Win32` (32-bit) i buduje instalator.
