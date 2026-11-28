unit funkcje;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

function RoundTax(Value: Double): Int64;
function TryStrToCurrPL(const S: string; out Value: Currency): Boolean;
function StrToCurrPL(const S: string; const DefaultValue: Currency = 0): Currency;
function KatalogAplikacji: string;
function ZnajdzPlikKonfig(const ANazwaCSV: string; const ALegacyNazwa: string = ''): string;
function SciezkaZapisuKonfig(const ANazwaPliku: string): string;
function SciezkaEksportu(UtworzJesliBrak: Boolean = True): string;
function SkonfigurujSciezkeDll(const APodkatalog: string = 'dlls'): Boolean;
function PobierzWersjeProgramu: string;
function PobierzArchitekture: string;
function PobierzInfoKompilacji: string;

implementation

{$IFDEF WINDOWS}
uses
  Windows;

function SetDllDirectoryW(lpPathName: LPCWSTR): BOOL; stdcall;
  external 'kernel32.dll' name 'SetDllDirectoryW';
function GetFileVersionInfoSizeW(lptstrFilename: LPCWSTR; var lpdwHandle: DWORD): DWORD; stdcall;
  external 'version.dll' name 'GetFileVersionInfoSizeW';
function GetFileVersionInfoW(lptstrFilename: LPCWSTR; dwHandle, dwLen: DWORD; lpData: Pointer): BOOL; stdcall;
  external 'version.dll' name 'GetFileVersionInfoW';
function VerQueryValueW(pBlock: Pointer; lpSubBlock: LPCWSTR; var lplpBuffer: Pointer; var puLen: UINT): BOOL; stdcall;
  external 'version.dll' name 'VerQueryValueW';
{$ENDIF}

function RoundTax(Value: Double): Int64; // zaokrągla zgodnie z regułą podatkową (half-away-from-zero)
begin
  if Value >= 0 then
  begin
    if Frac(Value) >= 0.5 then
      Result := Trunc(Value) + 1
    else
      Result := Trunc(Value);
  end
  else
  begin
    if Frac(Value) <= -0.5 then
      Result := Trunc(Value) - 1
    else
      Result := Trunc(Value);
  end;
end;

function TryStrToCurrPL(const S: string; out Value: Currency): Boolean;
var
  Normalized: string;
begin
  Normalized := Trim(S);
  if Normalized = '' then
  begin
    Value := 0;
    Exit(False);
  end;
  // Normalizacja separatora dziesiętnego niezależnie od ustawień regionalnych systemu
  Normalized := StringReplace(Normalized, '.', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]);
  Normalized := StringReplace(Normalized, ',', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]);
  Result := TryStrToCurr(Normalized, Value);
end;

function StrToCurrPL(const S: string; const DefaultValue: Currency): Currency;
begin
  if not TryStrToCurrPL(S, Result) then
    Result := DefaultValue;
end;

function KatalogAplikacji: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
end;

function ZnajdzPlikKonfig(const ANazwaCSV: string; const ALegacyNazwa: string): string;
var
  Kandydaci: array of string;
  I: Integer;
begin
  Result := '';
  Kandydaci := [
    KatalogAplikacji + 'konfig' + PathDelim + ANazwaCSV,
    'konfig' + PathDelim + ANazwaCSV
  ];
  if ALegacyNazwa <> '' then
  begin
    SetLength(Kandydaci, Length(Kandydaci) + 4);
    Kandydaci[2] := KatalogAplikacji + 'konfig' + PathDelim + ALegacyNazwa;
    Kandydaci[3] := 'konfig' + PathDelim + ALegacyNazwa;
    Kandydaci[4] := KatalogAplikacji + ALegacyNazwa;
    Kandydaci[5] := ALegacyNazwa;
  end;

  for I := Low(Kandydaci) to High(Kandydaci) do
    if FileExists(Kandydaci[I]) then
      Exit(Kandydaci[I]);
end;

function SciezkaZapisuKonfig(const ANazwaPliku: string): string;
var
  KatalogKonfig: string;
begin
  KatalogKonfig := KatalogAplikacji + 'konfig';
  if not DirectoryExists(KatalogKonfig) then
    ForceDirectories(KatalogKonfig);
  Result := IncludeTrailingPathDelimiter(KatalogKonfig) + ANazwaPliku;
end;

function SciezkaEksportu(UtworzJesliBrak: Boolean): string;
begin
  Result := KatalogAplikacji + 'eksport';
  if UtworzJesliBrak and (not DirectoryExists(Result)) then
    ForceDirectories(Result);
end;

function SkonfigurujSciezkeDll(const APodkatalog: string): Boolean;
{$IFDEF WINDOWS}
var
  SciezkaDll: string;
begin
  Result := False;
  SciezkaDll := KatalogAplikacji + APodkatalog;
  if not DirectoryExists(SciezkaDll) then
  begin
    if DirectoryExists(APodkatalog) then
      SciezkaDll := ExpandFileName(APodkatalog)
    else
      Exit(False);
  end;
  Result := SetDllDirectoryW(PWideChar(UnicodeString(SciezkaDll)));
end;
{$ELSE}
begin
  Result := True;
end;
{$ENDIF}

function PobierzWersjeProgramu: string;
{$IFDEF WINDOWS}
var
  SciezkaExe: UnicodeString;
  Handle, Rozmiar: DWORD;
  Bufor: Pointer;
  InfoWersji: PVSFixedFileInfo;
  Dlugosc: UINT;
begin
  Result := '2.0';
  SciezkaExe := UnicodeString(ParamStr(0));
  Handle := 0;
  Rozmiar := GetFileVersionInfoSizeW(PWideChar(SciezkaExe), Handle);
  if Rozmiar = 0 then
    Exit;

  GetMem(Bufor, Rozmiar);
  try
    if GetFileVersionInfoW(PWideChar(SciezkaExe), Handle, Rozmiar, Bufor) then
    begin
      InfoWersji := nil;
      Dlugosc := 0;
      if VerQueryValueW(Bufor, '\', Pointer(InfoWersji), Dlugosc) and Assigned(InfoWersji) then
        Result := Format('%d.%d.%d.%d', [
          HiWord(InfoWersji^.dwFileVersionMS),
          LoWord(InfoWersji^.dwFileVersionMS),
          HiWord(InfoWersji^.dwFileVersionLS),
          LoWord(InfoWersji^.dwFileVersionLS)
        ]);
    end;
  finally
    FreeMem(Bufor);
  end;
end;
{$ELSE}
begin
  Result := '2.0';
end;
{$ENDIF}

function PobierzArchitekture: string;
begin
  {$IFDEF CPU64}
  Result := '64-bit (x86_64)';
  {$ELSE}
  Result := '32-bit (i386)';
  {$ENDIF}
end;

function PobierzInfoKompilacji: string;
begin
  Result := Format('%s | FPC %s | %s %s', [
    PobierzArchitekture,
    {$I %FPCVERSION%},
    {$I %DATE%},
    {$I %TIME%}
  ]);
end;

end.
