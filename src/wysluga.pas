unit wysluga;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSystemEmerytalny = (
    sePrzed1999,    // art. 15: min. 15 lat = 40%, +2,6%/rok + okresy cywilne
    se1999do2012,   // art. 15a / 15aa: min. 15 lat = 40%, +2,6%/rok (15aa: +1,3% po 25 latach)
    seOd2013        // art. 18b/18e/18f: min. 25 lat = 60%, +3,0%/rok, podstawa z 10 lat
  );

  { Twysluga }
  Twysluga = class
  private

  const
    WYSLUGA_PRZYSZLA_START = 0;
    WYSLUGA_PRZYSZLA_KONIEC = 14;
    LATA_SLUZBY_MIN_STARY = 15;
    LATA_SLUZBY_MIN_NOWY = 25;
    MNOZNIK_ROCZNY_STARY = 2.6;
    MNOZNIK_ROCZNY_NOWY = 3.0;
    PROCENT_MIN_STARY = 40;
    PROCENT_MIN_NOWY = 60;
    PROCENT_MAX_PODSTAWOWY = 75;
    PROCENT_MAX_INWALIDZTWO = 80;

  type
    wysluga15Lat = array[WYSLUGA_PRZYSZLA_START..WYSLUGA_PRZYSZLA_KONIEC] of currency;

  var
    fSystem: TSystemEmerytalny;
    fInwalidztwo15: boolean;
    fUwzglednijArt15aa: boolean;
    fLat, fMiesiecy: integer;
    fCywilneSkladkoweLata, fCywilneSkladkoweMiesiace: integer;
    fCywilneNieskladkoweLata, fCywilneNieskladkoweMiesiace: integer;
    fWarunkiSzczegolneLata: integer;
    fwysluga15: wysluga15Lat;
    fWysluga: currency;

    procedure Ustaw(lata, miesiace: integer);
    procedure UstawSystem(const Value: TSystemEmerytalny);
    procedure Wyczysc;
    function WyliczDodatki(ALataSluzby: integer): currency;
    function Wylicz(lata, miesiace: integer): currency;
    procedure Wylicz15Lat;
    procedure Wylicz15LatDla0;
    function CzyTablicaDomyslna(const Tablica: wysluga15Lat): boolean;

  public
    constructor Create;
    procedure Clear;
    function MinimalneLataSluzby: integer;
    function MaksymalnyProcent: currency;
    function RocznyPrzyrostProcent: currency;
    procedure UstawOkresyDodatkowe(ACywilneSkladkoweLata, ACywilneSkladkoweMies,
      ACywilneNieskladkoweLata, ACywilneNieskladkoweMies,
      AWarunkiSzczegolneLata: integer);
    function Oblicz(lata, miesiace: integer): currency;
    procedure WyliczWysluge15;
    procedure UstawWyslugeStr(Awysluga: string);
    function Wypisz: currency;
    function WypiszStr: string;
    function Wypisz15lat: wysluga15Lat;
    function WypiszWyslugeZaRok(ARok: integer): currency;
    function Wypisz15latStr: string;

    property SystemEmerytalny: TSystemEmerytalny read fSystem write UstawSystem;
    property Inwalidztwo15: boolean read fInwalidztwo15 write fInwalidztwo15;
    property UwzglednijArt15aa: boolean read fUwzglednijArt15aa write fUwzglednijArt15aa;
  end;


implementation

uses Funkcje;

constructor Twysluga.Create;
begin
  fSystem := sePrzed1999;
  Wyczysc();
end;

procedure Twysluga.Clear;
begin
  Wyczysc();
end;

procedure Twysluga.Wyczysc;
begin
  fLat := 0;
  fMiesiecy := 0;
  fCywilneSkladkoweLata := 0;
  fCywilneSkladkoweMiesiace := 0;
  fCywilneNieskladkoweLata := 0;
  fCywilneNieskladkoweMiesiace := 0;
  fWarunkiSzczegolneLata := 0;
  fInwalidztwo15 := False;
  fUwzglednijArt15aa := False;
  fWysluga := 0;
  fwysluga15 := Default(wysluga15Lat);
end;

procedure Twysluga.Ustaw(lata, miesiace: integer);
begin
  fLat := lata;
  fMiesiecy := miesiace;
end;

procedure Twysluga.UstawSystem(const Value: TSystemEmerytalny);
begin
  if fSystem <> Value then
  begin
    fSystem := Value;
    fwysluga15 := Default(wysluga15Lat);
  end;
end;

function Twysluga.MinimalneLataSluzby: integer;
begin
  if fSystem = seOd2013 then
    Result := LATA_SLUZBY_MIN_NOWY
  else
    Result := LATA_SLUZBY_MIN_STARY;
end;

function Twysluga.MaksymalnyProcent: currency;
begin
  if fInwalidztwo15 then
    Result := PROCENT_MAX_INWALIDZTWO
  else
    Result := PROCENT_MAX_PODSTAWOWY;
end;

function Twysluga.RocznyPrzyrostProcent: currency;
begin
  if fSystem = seOd2013 then
    Result := MNOZNIK_ROCZNY_NOWY
  else
    Result := MNOZNIK_ROCZNY_STARY;
end;

procedure Twysluga.UstawOkresyDodatkowe(ACywilneSkladkoweLata,
  ACywilneSkladkoweMies, ACywilneNieskladkoweLata,
  ACywilneNieskladkoweMies, AWarunkiSzczegolneLata: integer);
begin
  fCywilneSkladkoweLata := ACywilneSkladkoweLata;
  fCywilneSkladkoweMiesiace := ACywilneSkladkoweMies;
  fCywilneNieskladkoweLata := ACywilneNieskladkoweLata;
  fCywilneNieskladkoweMiesiace := ACywilneNieskladkoweMies;
  fWarunkiSzczegolneLata := AWarunkiSzczegolneLata;
end;

function Twysluga.WyliczDodatki(ALataSluzby: integer): currency;
var
  skladkowe, nieskladkowe: Double;
begin
  Result := 0;
  skladkowe := fCywilneSkladkoweLata + fCywilneSkladkoweMiesiace / 12.0;
  nieskladkowe := fCywilneNieskladkoweLata + fCywilneNieskladkoweMiesiace / 12.0;

  case fSystem of
    sePrzed1999:
      begin
        if skladkowe > 0 then
        begin
          if skladkowe <= 3.0 then
            Result := Result + skladkowe * 2.6
          else
            Result := Result + (3.0 * 2.6) + ((skladkowe - 3.0) * 1.3);
        end;
        if nieskladkowe > 0 then
          Result := Result + nieskladkowe * 0.7;
      end;
    se1999do2012:
      begin
        if fUwzglednijArt15aa and (ALataSluzby >= LATA_SLUZBY_MIN_NOWY) and (skladkowe > 0) then
          Result := Result + skladkowe * 1.3;
      end;
    seOd2013:
      ; // nowy system nie dolicza okresów cywilnych
  end;

  if fWarunkiSzczegolneLata > 0 then
    Result := Result + fWarunkiSzczegolneLata * 0.5;
  if fInwalidztwo15 then
    Result := Result + 15;
end;

function Twysluga.Wylicz(lata, miesiace: integer): currency;
var
  minLat: integer;
  startProc, przyrost, maxProc, suma: currency;
begin
  minLat := MinimalneLataSluzby;
  if lata < minLat then
    Exit(0);

  if fSystem = seOd2013 then
    startProc := PROCENT_MIN_NOWY
  else
    startProc := PROCENT_MIN_STARY;

  przyrost := RocznyPrzyrostProcent;
  maxProc := MaksymalnyProcent;

  suma := startProc + (lata - minLat) * przyrost + miesiace * (przyrost / 12);
  suma := suma + WyliczDodatki(lata);

  if suma > maxProc then
    suma := maxProc;
  Result := suma;
end;

procedure Twysluga.Wylicz15Lat;
var
  i: integer;
  nastepna, przyrost, maxProc: currency;
begin
  przyrost := RocznyPrzyrostProcent;
  maxProc := MaksymalnyProcent;

  nastepna := fWysluga + przyrost;
  if nastepna > maxProc then
    nastepna := maxProc;
  fwysluga15[0] := nastepna;
  for i := WYSLUGA_PRZYSZLA_START + 1 to WYSLUGA_PRZYSZLA_KONIEC do
  begin
    nastepna := fwysluga15[i - 1] + przyrost;
    if nastepna > maxProc then
      nastepna := maxProc;
    fwysluga15[i] := nastepna;
  end;
end;

procedure Twysluga.Wylicz15LatDla0;
var
  i: integer;
  nastepna, maxProc: currency;
begin
  maxProc := MaksymalnyProcent;
  for i := WYSLUGA_PRZYSZLA_START to WYSLUGA_PRZYSZLA_KONIEC do
  begin
    nastepna := Wylicz(fLat + 1 + i, fMiesiecy);
    if nastepna > maxProc then
      nastepna := maxProc;
    fwysluga15[i] := nastepna;
  end;
end;

function Twysluga.CzyTablicaDomyslna(const Tablica: wysluga15Lat): boolean;
var
  I: integer;
begin
  for I := Low(Tablica) to High(Tablica) do
  begin
    if Tablica[I] <> Default(currency) then
      Exit(False);
  end;
  Result := True;
end;

function Twysluga.Oblicz(lata, miesiace: integer): currency;
begin
  fwysluga15 := Default(wysluga15Lat);
  Ustaw(lata, miesiace);
  fWysluga := Wylicz(lata, miesiace);

  if CzyTablicaDomyslna(fwysluga15) then
    WyliczWysluge15;

  Result := fWysluga;
end;

procedure Twysluga.WyliczWysluge15;
var
  i: integer;
begin
  if fWysluga <= 0 then
    Wylicz15LatDla0
  else if fWysluga >= MaksymalnyProcent then
    for i := Low(fwysluga15) to High(fwysluga15) do
      fwysluga15[i] := fWysluga
  else
    Wylicz15Lat;
end;

procedure Twysluga.UstawWyslugeStr(Awysluga: string);
var
  nowaWysluga: currency;
begin
  if not TryStrToCurrPL(Awysluga, nowaWysluga) then
    raise Exception.Create('Nieprawidłowy format danych w wysłudze.');

  if nowaWysluga <> fWysluga then
  begin
    fLat := 0;
    fMiesiecy := 0;
  end;
  fWysluga := nowaWysluga;
end;

function Twysluga.Wypisz: currency;
begin
  Result := fWysluga;
end;

function Twysluga.WypiszStr: string;
begin
  Result := CurrToStr(fWysluga);
end;

function Twysluga.Wypisz15lat: wysluga15Lat;
begin
  Result := fwysluga15;
end;

function Twysluga.WypiszWyslugeZaRok(ARok: integer): currency;
begin
  WyliczWysluge15;
  if (ARok >= WYSLUGA_PRZYSZLA_START) and (ARok <= WYSLUGA_PRZYSZLA_KONIEC) then
    Result := fwysluga15[ARok]
  else
    Result := 0;
end;

function Twysluga.Wypisz15latStr: string;
var
  i: integer;
begin
  Result := '';
  for i := 0 to High(fwysluga15) do
    Result := Result + Format('Element %d: %.2f', [i, fwysluga15[i]]) + sLineBreak;
end;

end.
