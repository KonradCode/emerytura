unit podatki;

{$mode ObjFPC}{$H+}


interface

uses
  Classes, SysUtils;

type

  { TPodatek }
  TPodatek = class

  private

  const
    GROSZE: Currency = 100;
    ROK_DOMYSLNY = '2022';
    MIESIECY_W_ROKU: Currency = 12;
    KOLUMNA_ROK = 0;
    KOLUMNA_KWOTA_WOLNA = 1; // roczna kwota zmniejszająca podatek (PLN)
    KOLUMNA_ZDROWOTNA = 2;
    KOLUMNA_ZDROWOTNA_ODLICZNA = 3;
    KOLUMNA_PODATEK_PROG_1 = 4;
    KOLUMNA_PROG_KWOTA = 5;
    KOLUMNA_PODATEK_PROG_2 = 6;
    PODATEK_ROK_START = 0;
    PODATEK_ROK_STOP = 6;
    PLIK_PODATKI = 'podatki.csv';

    PODATKI_TABELA: array[0..4, PODATEK_ROK_START..PODATEK_ROK_STOP] of string = (
      //Rok | Kwota zmniejszajaca podatek | Składka | Składka |  Stawka 1 | Próg 2  | Stawka 2
      //    | (PLN)       | zdrow.  | odlicz. | (%)      | (PLN)   | (%)
      ('2009', '556,02', '9', '7,75', '18', '85528', '32'),
      ('2019', '548,30', '9', '7,75', '17,75', '85528', '32'),
      ('2020', '525,12', '9', '7,75', '17', '85528', '32'),
      ('2021', '525,12', '9', '7,75', '17', '85528', '32'),
      ('2022', '3600', '9', '0', '12', '120000', '32'));



  type
    PodatekWRoku = array [PODATEK_ROK_START..PODATEK_ROK_STOP] of string;
    TPodatekParametry = record
      KwotaZmniejszajacaRok: currency;
      SkladkaZdrowotnaProc: currency;
      SkladkaOdliczalnaProc: currency;
      Prog1Proc: currency;
      Prog2Kwota: currency;
      Prog2Proc: currency;
    end;

  var
    fPodatkiAktywne: array of PodatekWRoku;
    fWybranyPodatek: PodatekWRoku;
    fCalaSkladkaZdrowotna: currency;
    fOdliczalnaSkladkaZdrowotna: currency;
    fKwotaPodatku, fKwotaPodatkuProg1, fKwotaPodatkuProg2: currency;
    fkwotaObnizajacaPodatekRok: currency;

    procedure Wyczysc;
    procedure ZaladujDomyslnePodatki;
    procedure DodajWpisPodatku(var Lista: array of PodatekWRoku; var Licznik: integer; const Wiersz: PodatekWRoku);
    function OdczytajParametry(const Wiersz: PodatekWRoku): TPodatekParametry;

    procedure UstawPodatek(ARok: string = ROK_DOMYSLNY);
    procedure ObliczCalaSkladkeZdrowotna(ABrutto: currency);
    procedure ObliczOdliczalnaSkladkeZdrowotna(ABrutto: currency);
    procedure UstawKwoteWolna;

  public
    constructor Create;
    procedure Clear;
    procedure PrzeladujPodatki;
    function PobierzDostepneLata: TStringArray;

    function UstalPodatekStary(ARok: string = ROK_DOMYSLNY): PodatekWRoku;
    function UstalPodatek(ARok: string = ROK_DOMYSLNY): PodatekWRoku;

    function PodajProcentProgu_1(ARok: string): currency;
    function PodajProcentProgu_2(ARok: string): currency;
    function ObliczSkladkeZdrowotna(ABrutto: currency;
      AskladkaProcent: currency): currency;

    function ObliczNaleznosciMiesiacGPT(ABrutto, ABruttoRok: currency;
      ARok: string = ROK_DOMYSLNY): currency;
    function ObliczNaleznosciRokGPT(ABruttoRok: currency; ARok: string): currency;

    function ObliczPodatekProg_1(podstawaOpodatkowania, kwotaWolna: currency;
      pierwszyProgProcent: currency): currency;
    function ObliczNaleznosciMiesiac(ABrutto, ABruttoRok: currency;
      ARok: string = ROK_DOMYSLNY): currency;

  end;


implementation

uses Funkcje;

{ TPodatek }

procedure TPodatek.Wyczysc;
begin
  FWybranyPodatek := Default(PodatekWRoku);
  fCalaSkladkaZdrowotna := 0;
  fOdliczalnaSkladkaZdrowotna := 0;
  fKwotaPodatku := 0;
  fKwotaPodatkuProg1 := 0;
  fKwotaPodatkuProg2 := 0;
  fkwotaObnizajacaPodatekRok := 0;
end;

constructor TPodatek.Create;
begin
  Wyczysc;
  PrzeladujPodatki;
end;

procedure TPodatek.Clear;
begin
  Wyczysc;
end;

procedure TPodatek.ZaladujDomyslnePodatki;
var
  i: integer;
begin
  SetLength(fPodatkiAktywne, Length(PODATKI_TABELA));
  for i := Low(PODATKI_TABELA) to High(PODATKI_TABELA) do
    fPodatkiAktywne[i - Low(PODATKI_TABELA)] := PODATKI_TABELA[i];
end;

procedure TPodatek.DodajWpisPodatku(var Lista: array of PodatekWRoku;
  var Licznik: integer; const Wiersz: PodatekWRoku);
var
  i, rokNowy, rokIstniejacy: integer;
  tmpCurr: currency;
begin
  if not TryStrToInt(Trim(Wiersz[KOLUMNA_ROK]), rokNowy) then
    Exit;
  for i := PODATEK_ROK_START + 1 to PODATEK_ROK_STOP do
    if not TryStrToCurrPL(Wiersz[i], tmpCurr) then
      Exit;

  for i := 0 to Licznik - 1 do
  begin
    if Lista[i][KOLUMNA_ROK] = Trim(Wiersz[KOLUMNA_ROK]) then
    begin
      Lista[i] := Wiersz;
      Exit;
    end;
  end;

  i := Licznik;
  while (i > 0) and TryStrToInt(Lista[i - 1][KOLUMNA_ROK], rokIstniejacy) and
        (rokIstniejacy > rokNowy) do
  begin
    Lista[i] := Lista[i - 1];
    Dec(i);
  end;
  Lista[i] := Wiersz;
  Inc(Licznik);
end;

procedure TPodatek.PrzeladujPodatki;
var
  sciezka: string;
  lista: TStringList;
  wczytane: array of PodatekWRoku;
  pola: TStringArray;
  wiersz: PodatekWRoku;
  i, k, licznik: integer;
  linia: string;
begin
  ZaladujDomyslnePodatki;

  sciezka := ZnajdzPlikKonfig(PLIK_PODATKI);
  if sciezka = '' then
    Exit;

  lista := TStringList.Create;
  try
    try
      lista.LoadFromFile(sciezka);
      SetLength(wczytane, lista.Count);
      licznik := 0;
      for i := 0 to lista.Count - 1 do
      begin
        linia := Trim(lista[i]);
        if linia = '' then
          Continue;
        pola := linia.Split([';']);
        if Length(pola) >= (PODATEK_ROK_STOP - PODATEK_ROK_START + 1) then
        begin
          for k := PODATEK_ROK_START to PODATEK_ROK_STOP do
            wiersz[k] := Trim(pola[k]);
          DodajWpisPodatku(wczytane, licznik, wiersz);
        end;
      end;

      if licznik > 0 then
      begin
        SetLength(wczytane, licznik);
        fPodatkiAktywne := wczytane;
      end;
    except
      ZaladujDomyslnePodatki;
    end;
  finally
    lista.Free;
  end;
end;

function TPodatek.PobierzDostepneLata: TStringArray;
var
  i: integer;
begin
  Result := nil;
  SetLength(Result, Length(fPodatkiAktywne));
  for i := 0 to High(fPodatkiAktywne) do
    Result[i] := fPodatkiAktywne[i][KOLUMNA_ROK];
end;

function TPodatek.OdczytajParametry(const Wiersz: PodatekWRoku): TPodatekParametry;
begin
  Result.KwotaZmniejszajacaRok := StrToCurrPL(Wiersz[KOLUMNA_KWOTA_WOLNA]);
  Result.SkladkaZdrowotnaProc := StrToCurrPL(Wiersz[KOLUMNA_ZDROWOTNA]);
  Result.SkladkaOdliczalnaProc := StrToCurrPL(Wiersz[KOLUMNA_ZDROWOTNA_ODLICZNA]);
  Result.Prog1Proc := StrToCurrPL(Wiersz[KOLUMNA_PODATEK_PROG_1]);
  Result.Prog2Kwota := StrToCurrPL(Wiersz[KOLUMNA_PROG_KWOTA]);
  Result.Prog2Proc := StrToCurrPL(Wiersz[KOLUMNA_PODATEK_PROG_2]);
end;

procedure TPodatek.UstawPodatek(ARok: string);
begin
  FWybranyPodatek := UstalPodatek(ARok);
end;

procedure TPodatek.UstawKwoteWolna;
begin
  fkwotaObnizajacaPodatekRok := StrToCurrPL(FWybranyPodatek[KOLUMNA_KWOTA_WOLNA]);
end;

function TPodatek.UstalPodatekStary(ARok: string): PodatekWRoku;
var
  wiersz: integer;
begin
  Result := Default(PodatekWRoku);
  for wiersz := 0 to High(fPodatkiAktywne) do
    if fPodatkiAktywne[wiersz][KOLUMNA_ROK] = ARok then
    begin
      Result := fPodatkiAktywne[wiersz];
      Exit;
    end;
end;

function TPodatek.UstalPodatek(ARok: string): PodatekWRoku;
var
  wiersz, rok, rokWiersza, znalezionyRok: integer;
begin
  if Length(fPodatkiAktywne) = 0 then
    ZaladujDomyslnePodatki;

  if not TryStrToInt(Trim(ARok), rok) then
    rok := StrToInt(ROK_DOMYSLNY);
  znalezionyRok := 0;

  // Sprawdzanie tabeli w poszukiwaniu dokładnego roku lub najbliższego wcześniejszego
  for wiersz := 0 to High(fPodatkiAktywne) do
  begin
    if not TryStrToInt(fPodatkiAktywne[wiersz][KOLUMNA_ROK], rokWiersza) then
      Continue;
    if rokWiersza = rok then
    begin
      znalezionyRok := wiersz;
      Break;
    end
    else if rokWiersza < rok then
      znalezionyRok := wiersz;
  end;

  Result := fPodatkiAktywne[znalezionyRok];
end;

procedure TPodatek.ObliczCalaSkladkeZdrowotna(ABrutto: currency);
begin
  FCalaSkladkaZdrowotna := RoundTax(
    ABrutto * StrToCurrPL(FWybranyPodatek[KOLUMNA_ZDROWOTNA])) / GROSZE;
end;

procedure TPodatek.ObliczOdliczalnaSkladkeZdrowotna(ABrutto: currency);
begin
  FOdliczalnaSkladkaZdrowotna :=
    RoundTax(ABrutto * StrToCurrPL(FWybranyPodatek[KOLUMNA_ZDROWOTNA_ODLICZNA])) / GROSZE;
end;

function TPodatek.ObliczSkladkeZdrowotna(ABrutto: currency;
  AskladkaProcent: currency): currency;
begin
  Result := RoundTax(ABrutto * AskladkaProcent) / GROSZE;
end;

function TPodatek.ObliczPodatekProg_1(podstawaOpodatkowania, kwotaWolna: currency;
  pierwszyProgProcent: currency): currency;
begin
  Result := RoundTax((podstawaOpodatkowania * pierwszyProgProcent) / GROSZE - kwotaWolna);
end;

function TPodatek.PodajProcentProgu_1(ARok: string): currency;
begin
  UstawPodatek(ARok);
  Result := StrToCurrPL(FWybranyPodatek[KOLUMNA_PODATEK_PROG_1]);
end;

function TPodatek.PodajProcentProgu_2(ARok: string): currency;
begin
  UstawPodatek(ARok);
  Result := StrToCurrPL(FWybranyPodatek[KOLUMNA_PODATEK_PROG_2]);
end;

function TPodatek.ObliczNaleznosciMiesiac(ABrutto, ABruttoRok: currency;
  ARok: string): currency;
var
  param: TPodatekParametry;
  podstawaOpodatkowania, kwotaNaleznosci, kwotaWolna, kwotaProguMiesiac,
  skladkaZdrowotnaOdliczalna, skladkaZdrowotna: currency;
begin
  if ABrutto <= 0 then
    Exit(0);

  param := OdczytajParametry(UstalPodatek(ARok));
  kwotaWolna := param.KwotaZmniejszajacaRok / MIESIECY_W_ROKU;
  podstawaOpodatkowania := RoundTax(ABrutto);
  kwotaProguMiesiac := param.Prog2Kwota / MIESIECY_W_ROKU;

  if ABruttoRok <= param.Prog2Kwota then
    kwotaNaleznosci := RoundTax((podstawaOpodatkowania * param.Prog1Proc) / GROSZE - kwotaWolna)
  else
    kwotaNaleznosci := RoundTax(((kwotaProguMiesiac * param.Prog1Proc) +
      ((podstawaOpodatkowania - kwotaProguMiesiac) * param.Prog2Proc)) / GROSZE - kwotaWolna);

  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  if param.SkladkaOdliczalnaProc <> 0 then
    skladkaZdrowotnaOdliczalna := RoundTax(ABrutto * param.SkladkaOdliczalnaProc) / GROSZE
  else
    skladkaZdrowotnaOdliczalna := 0;

  kwotaNaleznosci := kwotaNaleznosci - skladkaZdrowotnaOdliczalna;
  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  skladkaZdrowotna := RoundTax(ABrutto * param.SkladkaZdrowotnaProc) / GROSZE;
  Result := kwotaNaleznosci + skladkaZdrowotna;
end;

function TPodatek.ObliczNaleznosciMiesiacGPT(ABrutto, ABruttoRok: currency;
  ARok: string): currency;
var
  param: TPodatekParametry;
  podstawaOpodatkowania, kwotaNaleznosci, kwotaWolna,
  kwotaProguMiesiac, skladkaZdrowotnaOdliczalna, skladkaZdrowotna: currency;
begin
  if ABrutto <= 0 then
    Exit(0);

  param := OdczytajParametry(UstalPodatek(ARok));

  skladkaZdrowotna := RoundTax(ABrutto * param.SkladkaZdrowotnaProc) / GROSZE;
  skladkaZdrowotnaOdliczalna := RoundTax(ABrutto * param.SkladkaOdliczalnaProc) / GROSZE;

  kwotaWolna := param.KwotaZmniejszajacaRok / MIESIECY_W_ROKU;
  podstawaOpodatkowania := RoundTax(ABrutto);
  kwotaProguMiesiac := param.Prog2Kwota / MIESIECY_W_ROKU;

  if ABruttoRok <= param.Prog2Kwota then
    kwotaNaleznosci := RoundTax((podstawaOpodatkowania * param.Prog1Proc) /
      GROSZE - kwotaWolna)
  else
    kwotaNaleznosci := RoundTax(((kwotaProguMiesiac * param.Prog1Proc) / GROSZE) +
      ((podstawaOpodatkowania - kwotaProguMiesiac) * param.Prog2Proc) /
      GROSZE - kwotaWolna);

  // Zaliczka na PIT nie może być ujemna (nie może obniżać składki zdrowotnej)
  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  kwotaNaleznosci := kwotaNaleznosci - skladkaZdrowotnaOdliczalna;
  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  Result := kwotaNaleznosci + skladkaZdrowotna;
end;

function TPodatek.ObliczNaleznosciRokGPT(ABruttoRok: currency; ARok: string): currency;
var
  param: TPodatekParametry;
  podstawaOpodatkowania, kwotaNaleznosci,
  skladkaZdrowotnaOdliczalna, skladkaZdrowotna: currency;
begin
  if ABruttoRok <= 0 then
    Exit(0);

  param := OdczytajParametry(UstalPodatek(ARok));

  skladkaZdrowotna := RoundTax(ABruttoRok * param.SkladkaZdrowotnaProc) / GROSZE;
  skladkaZdrowotnaOdliczalna := RoundTax(ABruttoRok * param.SkladkaOdliczalnaProc) / GROSZE;

  podstawaOpodatkowania := RoundTax(ABruttoRok);
  if podstawaOpodatkowania <= 0 then
    Exit(0);

  if ABruttoRok <= param.Prog2Kwota then
    kwotaNaleznosci := RoundTax((podstawaOpodatkowania * param.Prog1Proc) /
      GROSZE - param.KwotaZmniejszajacaRok)
  else
    kwotaNaleznosci := RoundTax(((param.Prog2Kwota * param.Prog1Proc) / GROSZE) -
      param.KwotaZmniejszajacaRok +
      ((podstawaOpodatkowania - param.Prog2Kwota) * param.Prog2Proc) / GROSZE);

  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  kwotaNaleznosci := kwotaNaleznosci - skladkaZdrowotnaOdliczalna;
  if kwotaNaleznosci < 0 then
    kwotaNaleznosci := 0;

  Result := kwotaNaleznosci + skladkaZdrowotna;
end;

end.
