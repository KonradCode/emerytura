unit podstawa;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils,fphttpclient;

type
  { Tpodstawa }

   TPodstawa = class
    private
    const
    PROCENTY: Currency = 100;

    var
    fPodstawa: currency;


    public
    constructor Create;
    procedure Clear;
    procedure UstawPodstawe(Apodstawa: currency= 0);
    procedure UstawPodstaweStr(Apodstawa: string);
    function ObliczPodstawe(const Apodstawa: currency;const Adodatek15: currency= 0): currency;
    function ObliczPodstaweStr(Apodstawa, Adodatek15: string): string;
    function PobierzPodstawe(): currency;
    function PobierzPodstaweStr(): string;

   end;

   { TPodstawaWaloryzowana }

   TPodstawaWaloryzowana = class (TPodstawa)

   type
   TWaloryzacjeWLatach =array of array of string;


   private

  const
    TABELA_WALORYZACJI: TWaloryzacjeWLatach = (        // roczna waloryzacja podstawy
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
      ('2026', '104,90')
      );

  URL_WALORYZACJE = 'https://raw.githubusercontent.com/KonradCode/Data/main/Emerytura/waloryzacje.csv';
  URL_PODATKI = 'https://raw.githubusercontent.com/KonradCode/Data/main/Emerytura/podatki.csv';
  URL_LATEST_RELEASE = 'https://api.github.com/repos/KonradCode/emerytura/releases/latest';
  URL_RELEASES_PAGE = 'https://github.com/KonradCode/emerytura/releases';
  LOKALNY_PLIK_WALORYZACJE = 'waloryzacje.csv';
  LOKALNY_PLIK_WALORYZACJE_LEGACY = 'waloryzacje.txt';

   var
   fTabelaWaloryzacji: TWaloryzacjeWLatach;

   procedure UstawWaloryzacje;
   procedure WczytajTabeleWaloryzacjiZPliku(const NazwaPliku: string;
  out Dane: TWaloryzacjeWLatach);

   function PelnaSciezkaPlikuWaloryzacji: string;
   function PobierzTabeleWaloryzacjiZInternetu(const Url, LokalnaSciezka: string): Boolean;
   procedure AktualizujTabeleWaloryzacji;
   function PobierzPlik(const Url, LokalnaSciezka: string): Boolean;


   public
   constructor Create;
   { Zachowane wyłącznie dla dawnego menu Testuj:
   function WypiszWaloryzacje(): TWaloryzacjeWLatach;
   }
   function PobierzTabeleWaloryzacji: Boolean;

   end;

  TWersjaWydaniaInfo = record
    Sprawdzono: Boolean;
    JestNowaWersja: Boolean;
    NowaWersja: string;
    TagName: string;
    NazwaWydania: string;
    NazwaPlikuInstalatora: string;
    AdresPobierania: string;
    StronaWydania: string;
    KomunikatBledu: string;
  end;

function SprawdzDostepDoKonfiguracjiOnline(out Komunikat: string): Boolean;
function PobierzKonfiguracjeOnline(out WaloryzacjeOK, PodatkiOK: Boolean): Boolean;
function WyodrebnijWersje(const Tekst: string): string;
function PorownajWersje(const WersjaA, WersjaB: string): Integer;
function SprawdzNowaWersjeProgramu(const BiezacaWersja: string; out Info: TWersjaWydaniaInfo): Boolean;
function PobierzPlikBinarny(const Url, LokalnaSciezka: string; out Blad: string): Boolean;





implementation
uses opensslsockets,  // do SSL
  Windows,  //logowanie zdarzen
  fpjson, jsonparser, StrUtils,
  Funkcje;

{ TPodstawaWaloryzowana }


// stara procedura - podstawowa - ustawienie waloryzacji
procedure TPodstawaWaloryzowana.UstawWaloryzacje;
begin
    fTabelaWaloryzacji:=TABELA_WALORYZACJI;
end;

constructor TPodstawaWaloryzowana.Create;
begin

  OutputDebugString('Start TPodstawaWaloryzowana.Create');
  inherited Create;
  UstawWaloryzacje;
  AktualizujTabeleWaloryzacji;
  OutputDebugString('Po TPodstawaWaloryzowana.Create');
end;

{ Zachowane wyłącznie dla dawnego menu Testuj:
function TPodstawaWaloryzowana.WypiszWaloryzacje(): TWaloryzacjeWLatach;
begin
  Result:=fTabelaWaloryzacji;
end;
}

function SprawdzZdalnyPlikCSV(Client: TFPHTTPClient; const Url: string): Boolean;
var
  Strumien: TStringStream;
begin
  Result := False;
  Strumien := TStringStream.Create('');
  try
    Client.Get(Url, Strumien);
    Result := (Client.ResponseStatusCode = 200) and
      (Trim(Strumien.DataString) <> '') and
      (Pos(';', Strumien.DataString) > 0);
  finally
    Strumien.Free;
  end;
end;

function CzyPoprawnyCSV(const Tresc: string; MinKolumn: Integer): Boolean;
var
  Lista: TStringList;
  I, K, RokNum: Integer;
  Linia: string;
  Pola: TStringArray;
  WartoscNum: Currency;
  WszystkiePolaOK: Boolean;
begin
  Result := False;
  if (Trim(Tresc) = '') or (Pos(';', Tresc) = 0) then
    Exit;

  Lista := TStringList.Create;
  try
    Lista.Text := Tresc;
    for I := 0 to Lista.Count - 1 do
    begin
      Linia := Trim(Lista[I]);
      if Linia = '' then
        Continue;
      Pola := Linia.Split([';']);
      if Length(Pola) >= MinKolumn then
      begin
        if not TryStrToInt(Trim(Pola[0]), RokNum) then
          Continue;
        WszystkiePolaOK := True;
        for K := 1 to MinKolumn - 1 do
        begin
          if not TryStrToCurrPL(Pola[K], WartoscNum) then
          begin
            WszystkiePolaOK := False;
            Break;
          end;
        end;
        if WszystkiePolaOK then
          Exit(True);
      end;
    end;
  finally
    Lista.Free;
  end;
end;

function PobierzIZapiszKonfigCSV(const Url, NazwaLokalna: string; MinKolumn: Integer): Boolean;
var
  Client: TFPHTTPClient;
  Strumien: TStringStream;
  Sciezka: string;
begin
  Result := False;
  Client := TFPHTTPClient.Create(nil);
  Strumien := TStringStream.Create('');
  try
    try
      Client.AllowRedirect := True;
      Client.ConnectTimeout := 4000;
      Client.IOTimeout := 6000;
      Client.Get(Url, Strumien);

      if (Client.ResponseStatusCode <> 200) or (not CzyPoprawnyCSV(Strumien.DataString, MinKolumn)) then
        Exit(False);

      Sciezka := SciezkaZapisuKonfig(NazwaLokalna);
      Strumien.SaveToFile(Sciezka);
      Result := True;
    except
      on E: Exception do
        OutputDebugString(PChar('Błąd pobierania konfiguracji (' + NazwaLokalna + '): ' + E.Message));
    end;
  finally
    Strumien.Free;
    Client.Free;
  end;
end;

function PobierzKonfiguracjeOnline(out WaloryzacjeOK, PodatkiOK: Boolean): Boolean;
begin
  WaloryzacjeOK := PobierzIZapiszKonfigCSV(
    TPodstawaWaloryzowana.URL_WALORYZACJE,
    TPodstawaWaloryzowana.LOKALNY_PLIK_WALORYZACJE, 2);
  PodatkiOK := PobierzIZapiszKonfigCSV(
    TPodstawaWaloryzowana.URL_PODATKI,
    'podatki.csv', 7);
  Result := WaloryzacjeOK and PodatkiOK;
end;

function SprawdzDostepDoKonfiguracjiOnline(out Komunikat: string): Boolean;
var
  Client: TFPHTTPClient;
  MaWaloryzacje, MaPodatki: Boolean;
begin
  Result := False;
  Komunikat := 'Brak połączenia z internetem lub repozytorium konfiguracji.';
  Client := TFPHTTPClient.Create(nil);
  try
    try
      Client.AllowRedirect := True;
      Client.ConnectTimeout := 3000;
      Client.IOTimeout := 4000;
      MaWaloryzacje := SprawdzZdalnyPlikCSV(Client, TPodstawaWaloryzowana.URL_WALORYZACJE);
      MaPodatki := SprawdzZdalnyPlikCSV(Client, TPodstawaWaloryzowana.URL_PODATKI);
      Result := MaWaloryzacje and MaPodatki;
      if Result then
        Komunikat := 'Dostęp online OK (waloryzacje.csv i podatki.csv dostępne w GitHub Data/Emerytura).'
      else if MaWaloryzacje or MaPodatki then
        Komunikat := 'Częściowy dostęp do plików konfiguracyjnych w GitHub Data/Emerytura.'
      else
        Komunikat := 'Brak dostępu do plików konfiguracyjnych w GitHub Data/Emerytura.';
    except
      on E: Exception do
        Komunikat := 'Brak dostępu online: ' + E.Message;
    end;
  finally
    Client.Free;
  end;
end;

function WyodrebnijWersje(const Tekst: string): string;
var
  I, StartIdx: Integer;
  MaKropke: Boolean;
  Kandydat: string;
begin
  Result := '';
  I := 1;
  while I <= Length(Tekst) do
  begin
    if Tekst[I] in ['0'..'9'] then
    begin
      StartIdx := I;
      MaKropke := False;
      while (I <= Length(Tekst)) and (Tekst[I] in ['0'..'9', '.']) do
      begin
        if Tekst[I] = '.' then
          MaKropke := True;
        Inc(I);
      end;
      Kandydat := Copy(Tekst, StartIdx, I - StartIdx);
      while (Length(Kandydat) > 0) and (Kandydat[Length(Kandydat)] = '.') do
        Delete(Kandydat, Length(Kandydat), 1);
      if MaKropke and (Pos('.', Kandydat) > 0) then
        Exit(Kandydat);
    end
    else
      Inc(I);
  end;
end;

function PorownajWersje(const WersjaA, WersjaB: string): Integer;
var
  PolaA, PolaB: TStringArray;
  I, ValA, ValB: Integer;
begin
  PolaA := WersjaA.Split(['.']);
  PolaB := WersjaB.Split(['.']);
  for I := 0 to 3 do
  begin
    ValA := 0;
    ValB := 0;
    if I < Length(PolaA) then
      TryStrToInt(Trim(PolaA[I]), ValA);
    if I < Length(PolaB) then
      TryStrToInt(Trim(PolaB[I]), ValB);
    if ValA > ValB then
      Exit(1);
    if ValA < ValB then
      Exit(-1);
  end;
  Result := 0;
end;

function SprawdzNowaWersjeProgramu(const BiezacaWersja: string;
  out Info: TWersjaWydaniaInfo): Boolean;
var
  Client: TFPHTTPClient;
  Strumien: TStringStream;
  Dane: TJSONData;
  Obj, AssetObj: TJSONObject;
  Assets: TJSONArray;
  I: Integer;
  AssetName, AssetUrl, WersjaTag, WersjaAsset, NajnowszaWersja: string;
begin
  Result := False;
  Info := Default(TWersjaWydaniaInfo);
  Info.StronaWydania := TPodstawaWaloryzowana.URL_RELEASES_PAGE;

  Client := TFPHTTPClient.Create(nil);
  Strumien := TStringStream.Create('');
  try
    try
      Client.AllowRedirect := True;
      Client.ConnectTimeout := 3500;
      Client.IOTimeout := 4500;
      Client.AddHeader('User-Agent', 'Emka-Symulator');
      Client.AddHeader('Accept', 'application/vnd.github+json');
      Client.Get(TPodstawaWaloryzowana.URL_LATEST_RELEASE, Strumien);

      if Client.ResponseStatusCode <> 200 then
      begin
        Info.KomunikatBledu := Format('HTTP %d podczas sprawdzania aktualizacji.', [Client.ResponseStatusCode]);
        Exit(False);
      end;

      Dane := GetJSON(Strumien.DataString);
      try
        if not (Dane is TJSONObject) then
          Exit(False);
        Obj := TJSONObject(Dane);
        Info.TagName := Obj.Get('tag_name', '');
        Info.NazwaWydania := Trim(Obj.Get('name', ''));
        if Obj.Get('html_url', '') <> '' then
          Info.StronaWydania := Obj.Get('html_url', '');

        WersjaTag := WyodrebnijWersje(Info.TagName);
        WersjaAsset := '';

        if Obj.Find('assets', Assets) then
        begin
          for I := 0 to Assets.Count - 1 do
          begin
            if not (Assets.Items[I] is TJSONObject) then
              Continue;
            AssetObj := TJSONObject(Assets.Items[I]);
            AssetName := AssetObj.Get('name', '');
            AssetUrl := AssetObj.Get('browser_download_url', '');
            if EndsText('.exe', AssetName) and (AssetUrl <> '') then
            begin
              Info.NazwaPlikuInstalatora := AssetName;
              Info.AdresPobierania := AssetUrl;
              WersjaAsset := WyodrebnijWersje(AssetName);
              Break;
            end;
          end;
        end;

        NajnowszaWersja := WersjaTag;
        if (WersjaAsset <> '') and ((NajnowszaWersja = '') or (PorownajWersje(WersjaAsset, NajnowszaWersja) > 0)) then
          NajnowszaWersja := WersjaAsset;

        Info.NowaWersja := NajnowszaWersja;
        Info.Sprawdzono := NajnowszaWersja <> '';
        if Info.Sprawdzono then
          Info.JestNowaWersja := PorownajWersje(NajnowszaWersja, BiezacaWersja) > 0;
        Result := Info.Sprawdzono;
      finally
        Dane.Free;
      end;
    except
      on E: Exception do
        Info.KomunikatBledu := E.Message;
    end;
  finally
    Strumien.Free;
    Client.Free;
  end;
end;

function PobierzPlikBinarny(const Url, LokalnaSciezka: string; out Blad: string): Boolean;
var
  Client: TFPHTTPClient;
  Plik: TFileStream;
begin
  Result := False;
  Blad := '';
  Client := TFPHTTPClient.Create(nil);
  try
    try
      Client.AllowRedirect := True;
      Client.ConnectTimeout := 5000;
      Client.IOTimeout := 25000;
      Client.AddHeader('User-Agent', 'Emka-Symulator');

      Plik := TFileStream.Create(LokalnaSciezka, fmCreate);
      try
        Client.Get(Url, Plik);
        Result := (Client.ResponseStatusCode = 200) and (Plik.Size > 0);
        if not Result then
          Blad := Format('Serwer zwrócił kod HTTP %d.', [Client.ResponseStatusCode]);
      finally
        Plik.Free;
      end;
    except
      on E: Exception do
        Blad := E.Message;
    end;
    if (not Result) and FileExists(LokalnaSciezka) then
      SysUtils.DeleteFile(LokalnaSciezka);
  finally
    Client.Free;
  end;
end;


function TPodstawaWaloryzowana.PelnaSciezkaPlikuWaloryzacji: string;
begin
  Result := SciezkaZapisuKonfig(LOKALNY_PLIK_WALORYZACJE);
end;

procedure TPodstawaWaloryzowana.WczytajTabeleWaloryzacjiZPliku(const NazwaPliku: string;
  out Dane: TWaloryzacjeWLatach);
var
  Linia, Rok, Wartosc: string;
  Lista: TStringList;
  I, SepPos, Licznik, RokNum: Integer;
  WartoscNum: Currency;
begin
  Dane := nil;
  if not FileExists(NazwaPliku) then
    raise Exception.Create('Brak pliku: ' + NazwaPliku);

  Lista := TStringList.Create;
  try
    Lista.LoadFromFile(NazwaPliku);
    SetLength(Dane, Lista.Count);
    Licznik := 0;
    for I := 0 to Lista.Count - 1 do
    begin
      Linia := Trim(Lista[I]);
      if Linia = '' then
        Continue;
      SepPos := Pos(';', Linia);
      if SepPos > 1 then
      begin
        Rok := Trim(Copy(Linia, 1, SepPos - 1));
        Wartosc := Trim(Copy(Linia, SepPos + 1, MaxInt));
        if TryStrToInt(Rok, RokNum) and TryStrToCurrPL(Wartosc, WartoscNum) then
        begin
          Dane[Licznik] := [Rok, Wartosc];
          Inc(Licznik);
        end;
      end;
    end;
    SetLength(Dane, Licznik);
  finally
    Lista.Free;
  end;
end;

function TPodstawaWaloryzowana.PobierzPlik(const Url, LokalnaSciezka: string): Boolean;
var
  Client: TFPHTTPClient;
  StrumienPamieci: TStringStream;
begin
  Result := False;
  Client := TFPHTTPClient.Create(nil);
  StrumienPamieci := TStringStream.Create('');
  try
    try
      Client.AllowRedirect := True;
      Client.Get(Url, StrumienPamieci);

      if (Trim(StrumienPamieci.DataString) = '') or (Pos(';', StrumienPamieci.DataString) = 0) then
        raise Exception.Create('Pobrany plik nie zawiera poprawnych danych waloryzacji.');

      StrumienPamieci.SaveToFile(LokalnaSciezka);
      OutputDebugString(PChar('Pobrano i zapisano plik: ' + LokalnaSciezka));
      Result := True;
    except
      on E: Exception do
        OutputDebugString(PChar('Błąd pobierania (plik nie został utworzony): ' + E.Message));
    end;
  finally
    StrumienPamieci.Free;
    Client.Free;
  end;
end;

// -----------------------------------------------------
// Funkcja – pobranie pliku z internetu (na żądanie)
// -----------------------------------------------------
function TPodstawaWaloryzowana.PobierzTabeleWaloryzacjiZInternetu(const Url, LokalnaSciezka: string): Boolean;
begin
  OutputDebugString(PChar('Pobieranie pliku z ' + Url));
  Result := PobierzPlik(Url, LokalnaSciezka);
  if Result then
    OutputDebugString(PChar('Zapisano plik do: ' + LokalnaSciezka));
end;
// -----------------------------------------------------
// Główna procedura – aktualizacja danych tabeli
// -----------------------------------------------------
procedure TPodstawaWaloryzowana.AktualizujTabeleWaloryzacji;
var
  Sciezka: string;
begin
  Sciezka := ZnajdzPlikKonfig(LOKALNY_PLIK_WALORYZACJE, LOKALNY_PLIK_WALORYZACJE_LEGACY);

  if (Sciezka <> '') and FileExists(Sciezka) then
  begin
    try
      WczytajTabeleWaloryzacjiZPliku(Sciezka, fTabelaWaloryzacji);
      if Length(fTabelaWaloryzacji) > 0 then
        Exit;
    except
      on E: Exception do
        OutputDebugString(PChar('Błąd odczytu lokalnego pliku: ' + E.Message));
    end;
  end;

  // jeśli nie ma pliku lub coś poszło nie tak
  fTabelaWaloryzacji := TABELA_WALORYZACJI;
end;


// -----------------------------------------------------
// Funkcja – pobierz na żądanie i zapisz lokalnie
// -----------------------------------------------------
function TPodstawaWaloryzowana.PobierzTabeleWaloryzacji: Boolean;
var
  Sciezka: string;
begin
  Result := False;
  Sciezka := PelnaSciezkaPlikuWaloryzacji;
  if PobierzTabeleWaloryzacjiZInternetu(URL_WALORYZACJE, Sciezka) then
  begin
    try
      WczytajTabeleWaloryzacjiZPliku(Sciezka, fTabelaWaloryzacji);
      OutputDebugString(PChar('Pobrano i zaktualizowano dane waloryzacji.'));
      Result := Length(fTabelaWaloryzacji) > 0;
    except
      on E: Exception do
        OutputDebugString(PChar('Błąd przy wczytywaniu pobranego pliku: ' + E.Message));
    end;
  end
  else
  begin
    OutputDebugString(PChar('Nie udało się pobrać danych z internetu – używam poprzednich lub wbudowanych.'));
    AktualizujTabeleWaloryzacji;
  end;
end;


{ koniec - TPodstawaWaloryzowana }


// klasa podstawowa  Tpodstawa
constructor TPodstawa.Create;
begin
  Clear;
end;

procedure TPodstawa.Clear;
begin
 fPodstawa := 0;
end;

procedure TPodstawa.UstawPodstawe(Apodstawa: currency);
begin
  fPodstawa:=APodstawa;
end;

procedure TPodstawa.UstawPodstaweStr(Apodstawa: string);
var podstawa:currency;
begin
  if TryStrToCurrPL(Apodstawa, podstawa) then UstawPodstawe(podstawa)
  else  UstawPodstawe(0);

end;

function TPodstawa.PobierzPodstawe: currency;
begin
 Result:=fPodstawa;
end;

function TPodstawa.PobierzPodstaweStr: string;
begin
  Result := Format('%.2f', [fPodstawa]); // Wynik z dwiema cyframi po przecinku
end;



function TPodstawa.ObliczPodstawe(const Apodstawa: currency;const Adodatek15: currency= 0): currency;
var
  trzynastka: Int64;
begin
  if Apodstawa > 0 then
  begin
    trzynastka := RoundTax((Apodstawa / 12.0) * PROCENTY);
    fPodstawa := RoundTax(Apodstawa * PROCENTY + trzynastka + (Adodatek15 * PROCENTY)) / PROCENTY;
  end
  else
    fPodstawa := 0;

  Result := fPodstawa;
end;

function TPodstawa.ObliczPodstaweStr(Apodstawa, Adodatek15: string): string;
var
  Podstawa, Dodatek, Wynik: Currency;
begin
  if not TryStrToCurrPL(Apodstawa, Podstawa) then
    Podstawa := 0;
  if not TryStrToCurrPL(Adodatek15, Dodatek) then
    Dodatek := 0;

  Wynik := ObliczPodstawe(Podstawa, Dodatek);
  Result := FormatFloat('#,##0.00', Wynik);
end;





end.
