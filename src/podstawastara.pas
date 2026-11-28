unit podstawaStara;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

type

  { TPodstawaStara z waloryzacją  }
  TPodstawaStara = class
  private

  const
    KOLUMNA_ROK = 0;
    KOLUMNA_WALORYZACJA = 1;
    WALORYZACJA_LATA_START = 0;
    WALORYZACJA_LATA_STOP  = 14;
    GROSZE: Currency = 100;
    PLIK_WALORYZACJE = 'waloryzacje.csv';
    PLIK_WALORYZACJE_LEGACY = 'waloryzacje.txt';


  type
    PodstawaZwaloryzowanaCurr = array of currency;
    PodstawaZwaloryzowanaStr = array of string;
    PodstawyZwaloryzowaneStr = array of array of string;

    waloryzacjaWRoku = array [KOLUMNA_ROK..KOLUMNA_WALORYZACJA] of string;

    tabelaWaloryzacjiWLatach = array[WALORYZACJA_LATA_START..WALORYZACJA_LATA_STOP] of waloryzacjaWRoku;
    TabelaWaloryzacjiPodstawy = array [0..2] of string;
    TabelaWaloryzacjiPodstawyLata = array of TabelaWaloryzacjiPodstawy;

  const
    // roczna waloryzacja podstawy (wartości domyślne / awaryjne)
    TABELA_WALORYZACJI: tabelaWaloryzacjiWLatach = (
      ('2016', '100,24'),
      ('2017', '100,44'),
      ('2018', '102,98'),
      ('2019', '102,86'),
      ('2020', '103,56'),
      ('2021', '104,24'),
      ('2022', '107,00'),
      ('2023', '114,80'),
      ('2024', '112,12'),
      ('2025', '105,50'),
      ('2026', '104,90'),
      ('2027', '100,00'),
      ('2028', '100,00'),
      ('2029', '100,00'),
      ('2030', '100,00')
      );

  var
    fWaloryzacjeAktywne: array of waloryzacjaWRoku;

    procedure wyczysc;
    procedure wylicz(Apodstawa: currency; Adodatek15: currency = 0);
    procedure ZaladujDomyslneWaloryzacje;
    procedure ZastosujWpisWaloryzacji(const ARok, AWartosc: string);


  public

    fPodstawa: currency;
    fTabelaPodstawZwaloryzowanych: PodstawaZwaloryzowanaCurr;   //sama waloryzacja
    fTabelaWaloryzacji: PodstawaZwaloryzowanaStr;
    //cała tabela z rokiem,waloryzacja , podstawa
    constructor Create;
    procedure Clear;
    procedure PrzeladujWaloryzacje;

    function wyliczPodstawe(Apodstawa, Adodatek15: currency): currency;
    function wyliczPodstaweStr(Apodstawa, Adodatek15: string): string;
    function WyliczPodstawe10Lat(const ZarobkiMiesieczne: array of currency;
      DoliczTrzynastke: boolean = True; Adodatek15: currency = 0): currency;
    procedure waloryzujPodstawe(AodRoku: string);
    function wypiszPodstaweStr(): string;
    function ZnajdzWaloryzacjewRoku(ARok: string): WaloryzacjaWRoku;

    function WyliczWaloryzacje(Apodstawa: Currency; ARok: string): PodstawyZwaloryzowaneStr; // wymaga podania roku
    function WaloryzujPodstaweTabela(ARok: string; Apodstawa: Currency): TabelaWaloryzacjiPodstawyLata;

  end;


implementation
uses DateUtils, Funkcje;


constructor TPodstawaStara.Create;
begin
  wyczysc;
  PrzeladujWaloryzacje;
end;

procedure TPodstawaStara.Clear;
begin
  wyczysc();
end;

procedure TPodstawaStara.ZaladujDomyslneWaloryzacje;
var
  i: integer;
begin
  SetLength(fWaloryzacjeAktywne, Length(TABELA_WALORYZACJI));
  for i := Low(TABELA_WALORYZACJI) to High(TABELA_WALORYZACJI) do
    fWaloryzacjeAktywne[i - Low(TABELA_WALORYZACJI)] := TABELA_WALORYZACJI[i];
end;

procedure TPodstawaStara.ZastosujWpisWaloryzacji(const ARok, AWartosc: string);
var
  i, rokNowy, rokIstniejacy: integer;
  wartoscNum: currency;
begin
  if not TryStrToInt(Trim(ARok), rokNowy) then
    Exit;
  if not TryStrToCurrPL(AWartosc, wartoscNum) then
    Exit;

  for i := 0 to High(fWaloryzacjeAktywne) do
  begin
    if fWaloryzacjeAktywne[i][KOLUMNA_ROK] = Trim(ARok) then
    begin
      fWaloryzacjeAktywne[i][KOLUMNA_WALORYZACJA] := Trim(AWartosc);
      Exit;
    end;
  end;

  // Dodaj nowy rok zachowując kolejność chronologiczną
  SetLength(fWaloryzacjeAktywne, Length(fWaloryzacjeAktywne) + 1);
  i := High(fWaloryzacjeAktywne);
  while (i > 0) and TryStrToInt(fWaloryzacjeAktywne[i - 1][KOLUMNA_ROK], rokIstniejacy) and
        (rokIstniejacy > rokNowy) do
  begin
    fWaloryzacjeAktywne[i] := fWaloryzacjeAktywne[i - 1];
    Dec(i);
  end;
  fWaloryzacjeAktywne[i][KOLUMNA_ROK] := Trim(ARok);
  fWaloryzacjeAktywne[i][KOLUMNA_WALORYZACJA] := Trim(AWartosc);
end;

procedure TPodstawaStara.PrzeladujWaloryzacje;
var
  sciezka: string;
  lista: TStringList;
  i, sepPos: integer;
  linia, rok, wartosc: string;
begin
  ZaladujDomyslneWaloryzacje;

  sciezka := ZnajdzPlikKonfig(PLIK_WALORYZACJE, PLIK_WALORYZACJE_LEGACY);
  if sciezka = '' then
    Exit;

  lista := TStringList.Create;
  try
    try
      lista.LoadFromFile(sciezka);
      for i := 0 to lista.Count - 1 do
      begin
        linia := Trim(lista[i]);
        if linia = '' then
          Continue;
        sepPos := Pos(';', linia);
        if sepPos > 1 then
        begin
          rok := Trim(Copy(linia, 1, sepPos - 1));
          wartosc := Trim(Copy(linia, sepPos + 1, MaxInt));
          ZastosujWpisWaloryzacji(rok, wartosc);
        end;
      end;
    except
      // W razie błędu odczytu pliku zachowujemy wbudowaną tabelę
      ZaladujDomyslneWaloryzacje;
    end;
  finally
    lista.Free;
  end;
end;


procedure TPodstawaStara.wylicz(Apodstawa: currency; Adodatek15: currency = 0);
var
  trzynastka: Int64;
begin
  fPodstawa := 0;
  trzynastka := 0;

  if Apodstawa > 0 then
  begin
    trzynastka := RoundTax((Apodstawa / 12.0) * GROSZE);
    Apodstawa := Apodstawa * GROSZE + trzynastka;
    fPodstawa := RoundTax(Apodstawa + (Adodatek15 * GROSZE)) / GROSZE;
  end;
end;

function TPodstawaStara.WyliczPodstawe(Apodstawa, Adodatek15: currency): currency;
begin
  wylicz(Apodstawa, Adodatek15);
  Result := fPodstawa;
end;

function TPodstawaStara.WyliczPodstaweStr(Apodstawa, Adodatek15: string): string;
begin
  wylicz(StrToCurrPL(Apodstawa), StrToCurrPL(Adodatek15));
  Result := CurrToStr(fPodstawa);
end;

function TPodstawaStara.WyliczPodstawe10Lat(
  const ZarobkiMiesieczne: array of currency; DoliczTrzynastke: boolean;
  Adodatek15: currency): currency;
var
  i: integer;
  suma, srednia: currency;
begin
  fPodstawa := 0;
  if Length(ZarobkiMiesieczne) = 0 then
    Exit(0);

  suma := 0;
  for i := Low(ZarobkiMiesieczne) to High(ZarobkiMiesieczne) do
    suma := suma + ZarobkiMiesieczne[i];

  if suma <= 0 then
    Exit(0);

  srednia := RoundTax((suma / Length(ZarobkiMiesieczne)) * GROSZE) / GROSZE;
  if DoliczTrzynastke then
    wylicz(srednia, Adodatek15)
  else
    fPodstawa := RoundTax((srednia + Adodatek15) * GROSZE) / GROSZE;

  Result := fPodstawa;
end;



procedure TPodstawaStara.waloryzujPodstawe(AodRoku: string);
begin
  if AodRoku = '' then ; // zachowane dla kompatybilności interfejsu
  fTabelaWaloryzacji := Default(PodstawaZwaloryzowanaStr);
  fTabelaPodstawZwaloryzowanych := nil;
end;



function TPodstawaStara.WypiszPodstaweStr: string;
begin
  Result := CurrToStr(fPodstawa);
end;


procedure TPodstawaStara.wyczysc;
begin
  fPodstawa := 0;
  fTabelaPodstawZwaloryzowanych := Default(PodstawaZwaloryzowanaCurr);
  fTabelaWaloryzacji := Default(PodstawaZwaloryzowanaStr);
end;

function TPodstawaStara.ZnajdzWaloryzacjewRoku(ARok: string): WaloryzacjaWRoku;
var
  wiersz: integer;
begin
  Result := Default(WaloryzacjaWRoku);
  for wiersz := 0 to High(fWaloryzacjeAktywne) do
    if fWaloryzacjeAktywne[wiersz][KOLUMNA_ROK] = Trim(ARok) then
    begin
      Result := fWaloryzacjeAktywne[wiersz];
      Exit;
    end;
end;

function TPodstawaStara.WaloryzujPodstaweTabela(ARok: string; APodstawa: Currency): TabelaWaloryzacjiPodstawyLata;
var
  wiersze: PodstawyZwaloryzowaneStr;
  i: integer;
begin
  Result := nil;
  wiersze := WyliczWaloryzacje(APodstawa, ARok);
  SetLength(Result, Length(wiersze));
  for i := 0 to High(wiersze) do
  begin
    Result[i][0] := wiersze[i][0];
    Result[i][1] := wiersze[i][1];
    Result[i][2] := wiersze[i][2];
  end;
end;

function TPodstawaStara.WyliczWaloryzacje(Apodstawa: Currency; ARok: string): PodstawyZwaloryzowaneStr;
var
  i, idx: Integer;
  aktualnyRok, startRok, rokWiersza: Integer;
  startIdx: Integer;
  waloryzacjaProcent: Currency;
  nowaPodstawa: Currency;
  wynik: PodstawyZwaloryzowaneStr;
begin
  Result := nil;
  if Apodstawa <= 0 then
    Exit;

  if not TryStrToInt(Trim(ARok), startRok) then
    Exit;

  aktualnyRok := YearOf(Now);
  if startRok > aktualnyRok then
    Exit;

  // Znalezienie indeksu startowego w tabeli
  startIdx := -1;
  for i := 0 to High(fWaloryzacjeAktywne) do
  begin
    if TryStrToInt(fWaloryzacjeAktywne[i][KOLUMNA_ROK], rokWiersza) and (rokWiersza = startRok) then
    begin
      startIdx := i;
      Break;
    end;
  end;

  if startIdx < 0 then
    Exit;

  nowaPodstawa := Apodstawa;
  wynik := nil;

  // Obliczanie waloryzacji dla każdego roku aż do aktualnego roku
  for i := startIdx to High(fWaloryzacjeAktywne) do
  begin
    if not TryStrToInt(fWaloryzacjeAktywne[i][KOLUMNA_ROK], rokWiersza) then
      Continue;
    if rokWiersza > aktualnyRok then
      Break;

    waloryzacjaProcent := StrToCurrPL(fWaloryzacjeAktywne[i][KOLUMNA_WALORYZACJA], 100);
    nowaPodstawa := RoundTax(nowaPodstawa * waloryzacjaProcent) / GROSZE;

    idx := Length(wynik);
    SetLength(wynik, idx + 1, 3);
    wynik[idx][0] := fWaloryzacjeAktywne[i][KOLUMNA_ROK];
    wynik[idx][1] := fWaloryzacjeAktywne[i][KOLUMNA_WALORYZACJA];
    wynik[idx][2] := FormatFloat('0.00', nowaPodstawa);

    if rokWiersza = aktualnyRok then
      Break;
  end;

  Result := wynik;
end;

end.
