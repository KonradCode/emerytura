unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, Menus,
  StdCtrls, ExtCtrls, Grids, DateTimePicker, podstawaStara, podstawa, podatki
  , emerytura, wysluga;

type
  TStatusOnline = (soSprawdzanie, soOnline, soOffline);

  { TForm1 }

  TForm1 = class(TForm)
    ButtonImport10Lat: TButton;
    ButtonOblicz: TButton;
    ButtonObliczWaloryzacje: TButton;
    ButtonSzablon10Lat: TButton;
    ButtonWaloryzacja: TButton;
    ButtonWyliczWysluge: TButton;
    ButtonWyczysc: TButton;
    ButtonWyczyscWaloryzacje: TButton;
    ButtonWypelnij10Lat: TButton;
    CheckBox10LatZ13: TCheckBox;
    CheckBox32Lata: TCheckBox;
    ComboBoxSystem: TComboBox;
    Edit10LatKwota: TEdit;
    EditEmeryturaBrutto: TEdit;
    EditEmeryturaBruttoRok: TEdit;
    GroupBox5: TGroupBox;
    Label10LatInfo: TLabel;
    Label10LatKwota: TLabel;
    Label19: TLabel;
    Label21: TLabel;
    ComboBoxPodatekRok: TComboBox;
    EditEmeryturaNetto: TEdit;
    EditEmeryturaPodstawa: TEdit;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    GroupBox4: TGroupBox;
    Label1: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    Label15: TLabel;
    Label17: TLabel;
    Label18: TLabel;
    Label2: TLabel;
    Label15plus: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    LabelSystem: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    MenuItem12: TMenuItem;
    MenuItem13: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    // MenuItem8: TMenuItem; // usunięte menu Testuj
    MenuItem9: TMenuItem;
    OpenDialog1: TOpenDialog;
    PageControl1: TPageControl;
    PanelPodstawa10Lat: TPanel;
    PanelPodstawa1M: TPanel;
    PanelWspolneWejscie: TPanel;
    EditPensjaBrutto: TEdit;
    EditKwota15plus: TEdit;
    EditPodwyzkaBrutto: TEdit;
    SaveDialog1: TSaveDialog;
    ScrollBox1: TScrollBox;
    StatusBar1: TStatusBar;
    StringGrid10Lat: TStringGrid;
    StringGridWaloryzacja: TStringGrid;
    StringGridPrzyszleEmerytury: TStringGrid;
    TabSheet1: TTabSheet;
    TabSheet3: TTabSheet;
    TabSheet5: TTabSheet;
    Timer1: TTimer;
    DateTimeWaloryzacja: TDateTimePicker;
    EditWaloryzacjaPodstawa: TEdit;
    EditWaloryzacjaWysluga: TEdit;
    EditWysluga: TEdit;
    EditWyslugaProcent: TEdit;
    procedure MenuItem10Click(Sender: TObject);
    procedure MenuItem12Click(Sender: TObject);
    procedure MenuItem13Click(Sender: TObject);
    procedure MenuItem9Click(Sender: TObject);
    procedure PustyStringNaZero(Sender: TObject);
    procedure ButtonImport10LatClick(Sender: TObject);
    procedure ButtonObliczWaloryzacjeClick(Sender: TObject);
    procedure ButtonSzablon10LatClick(Sender: TObject);
    procedure ButtonWaloryzacjaClick(Sender: TObject);
    procedure ButtonObliczClick(Sender: TObject);
    procedure ButtonWyliczWyslugeClick(Sender: TObject);
    procedure ButtonWyczyscClick(Sender: TObject);
    procedure ButtonWyczyscWaloryzacjeClick(Sender: TObject);
    procedure ButtonWypelnij10LatClick(Sender: TObject);
    procedure CheckBox32LataChange(Sender: TObject);
    procedure ComboBoxSystemChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure MenuItem3Click(Sender: TObject);
    procedure ComboBoxPodatekRokChange(Sender: TObject);
    procedure MenuItem5Click(Sender: TObject);
    procedure MenuItem6Click(Sender: TObject);
    procedure StatusBar1DrawPanel(StatusBar: TStatusBar; Panel: TStatusPanel;
      const Rect: TRect);
    // procedure MenuItem8Click(Sender: TObject); // usunięte menu Testuj



  public    // zeby bylo widoczne w innych modulach
    fProcenty: currency;
    fEmeryturaBrutto, fEmeryturaBruttoRok: currency;  // czy to potrzebne


    fPodstawa: TPodstawaStara;
   // fnPodstawa: TPodstawa;
    fWysluga: Twysluga;

    fEmerytura: TEmerytura;
    fPodatek: TPodatek;



  private
    FOriginalPixelsPerInch : integer;
    fStatusOnline: TStatusOnline;
    fStatusOnlineTekst: string;
    fStatusOnlineOpis: string;
    fInfoWydania: TWersjaWydaniaInfo;
    fOnlineThread: TThread;
    fOnlineLock: TRTLCriticalSection;
    fPendingOnlineOk: Boolean;
    fPendingOnlineMsg: string;
    fPendingWydanie: TWersjaWydaniaInfo;

    procedure WyczyscDaneWejsciowe;
    procedure WyczyscObliczeniaWyswietlane;
    procedure WyczyscObliczeniaWykonane;
    procedure WyczyscWszystkieDane;
    procedure WyczyscPrzyszleEmerytury;
    procedure WyczyscWaloryzacje;
    procedure ZaladujLataPodatkowe;
    procedure InicjujTabele10Lat;
    procedure DopasujSzerokoscKolumn10Lat;
    procedure DopasujWysokoscPodstawy;
    procedure DopasujRozmiarOknaDoEkranu;
    procedure InicjujPasekStanu;
    procedure DopasujSzerokoscPaskaStanu;
    procedure RozpocznijSprawdzanieOnline;
    procedure ZastosujWynikOnline(CzyOnline: Boolean; const Opis: string;
      const TekstPanelu: string = '');
    procedure ZastosujInfoWydania(const Info: TWersjaWydaniaInfo);
    procedure OdbierzStatusOnlineAsync(Data: PtrInt);
    function ObliczEmeryture: boolean;
    procedure ObliczPrzyszleEmerytury;
    function ObliczEmerytureNetto: currency;
    function ObliczEmerytureNetto(emeryturaBrutto, emeryturaBruttoRok:
      currency): currency;
    // funkcja dla przyszlych wyliczen
    function SprawdzWymaganeDane: boolean;
    procedure SzacujWaloryzacje;




  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

uses Unit2, unit3
,Funkcje
,import10lat
,LCLIntf
,Windows
  ;

type
  TSprawdzOnlineThread = class(TThread)
  private
    fForm: TForm1;
  protected
    procedure Execute; override;
  public
    constructor Create(AForm: TForm1);
  end;

{ TSprawdzOnlineThread }

constructor TSprawdzOnlineThread.Create(AForm: TForm1);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  fForm := AForm;
  Start;
end;

procedure TSprawdzOnlineThread.Execute;
var
  Ok: Boolean;
  Komunikat: string;
  Wydanie: TWersjaWydaniaInfo;
begin
  Ok := SprawdzDostepDoKonfiguracjiOnline(Komunikat);
  if Terminated or (not Assigned(fForm)) then
    Exit;

  SprawdzNowaWersjeProgramu(PobierzWersjeProgramu, Wydanie);
  if Terminated or (not Assigned(fForm)) then
    Exit;

  EnterCriticalSection(fForm.fOnlineLock);
  try
    fForm.fPendingOnlineOk := Ok;
    fForm.fPendingOnlineMsg := Komunikat;
    fForm.fPendingWydanie := Wydanie;
  finally
    LeaveCriticalSection(fForm.fOnlineLock);
  end;

  if not Terminated then
    Application.QueueAsyncCall(@fForm.OdbierzStatusOnlineAsync, 0);
end;

{ TForm1 }

function TForm1.SprawdzWymaganeDane: boolean;
var
  KomunikatyBledow: string;
  pensja, podwyzka, dodatek15, wyslugaVal, kwotaRok: currency;
  i: integer;
  blad10Lat: boolean;
begin
  KomunikatyBledow := '';

  if ComboBoxSystem.ItemIndex = 2 then
  begin
    blad10Lat := False;
    for i := 1 to 10 do
    begin
      if (not TryStrToCurrPL(StringGrid10Lat.Cells[1, i], kwotaRok)) or (kwotaRok <= 0) then
      begin
        blad10Lat := True;
        Break;
      end;
    end;
    if blad10Lat then
      KomunikatyBledow := KomunikatyBledow +
        'Wszystkie 10 lat w tabeli podstawy muszą mieć kwotę większą od 0.'#13;
  end
  else
  begin
    // Sprawdzamy pole EditPensjaBrutto
    if (not TryStrToCurrPL(EditPensjaBrutto.Text, pensja)) or (pensja <= 0) then
      KomunikatyBledow := KomunikatyBledow +
        'Wartość w polu "Pensja Brutto" musi być liczbą większą od 0.'#13;

    // Sprawdzamy pole EditPodwyzkaBrutto
    if (not TryStrToCurrPL(EditPodwyzkaBrutto.Text, podwyzka)) or (podwyzka < 0) then
      KomunikatyBledow := KomunikatyBledow +
        'Wartość w polu "Podwyżka Brutto" nie może być mniejsza niż 0.'#13;
  end;

  // Sprawdzamy pole EditKwota15plus
  if (not TryStrToCurrPL(EditKwota15plus.Text, dodatek15)) or (dodatek15 < 0) then
    KomunikatyBledow := KomunikatyBledow +
      'Wartość w polu "Kwota 15+" nie może być mniejsza niż 0.'#13;

  // Sprawdzamy pole EditWysluga
  if (not TryStrToCurrPL(EditWysluga.Text, wyslugaVal)) or (wyslugaVal < 0) or (wyslugaVal > 80) then
    KomunikatyBledow := KomunikatyBledow +
      'Wartość w polu "Wysługa" musi mieścić się między 0 a 80.'#13;

  // Sprawdzamy, czy były błędy
  if KomunikatyBledow <> '' then
  begin
    ShowMessage('Wystąpiły następujące błędy:'#13 + KomunikatyBledow);
    Result := False;
  end
  else
    Result := True;
end;

procedure TForm1.SzacujWaloryzacje;
var
  podstawa, wysluga, emeryturaBrutto, emeryturaBruttoRok, emeryturaNetto,
  naleznosciMiesiac: currency;
  rok, rokWiersza: string;
  waloryzacje: array of array of string;
  i, rekordBiezacy: integer;
begin
  // odczyt i walidacja danych
  if (not TryStrToCurrPL(EditWaloryzacjaPodstawa.Text, podstawa)) or (podstawa <= 0) then
  begin
    ShowMessage('Wprowadzono błędne dane!' + LineEnding +
      'Podstawa emerytury musi być liczbą większą od 0.');
    Exit;
  end;

  if (not TryStrToCurrPL(EditWaloryzacjaWysluga.Text, wysluga)) or (wysluga < 0) or (wysluga > 80) then
  begin
    ShowMessage('Wprowadzono błędne dane!' + LineEnding +
      'Procent wysługi musi mieścić się między 0 a 80.');
    Exit;
  end;

  rok := FormatDateTime('yyyy', DateTimeWaloryzacja.Date);

  // czyszczenie danych wyswietlanych
  StringGridWaloryzacja.RowCount := 1;

  waloryzacje := fPodstawa.WyliczWaloryzacje(podstawa, rok);
  if Length(waloryzacje) = 0 then
  begin
    ShowMessage('Brak danych waloryzacji dla wybranego roku (' + rok + ') lub wybrano rok przyszły.');
    Exit;
  end;

  for i := Low(waloryzacje) to High(waloryzacje) do
  begin
    rokWiersza := waloryzacje[i][0];
    podstawa := StrToCurrPL(waloryzacje[i][2]);
    emeryturaBrutto := FEmerytura.WyliczEmerytureBrutto(podstawa, wysluga);
    emeryturaBruttoRok := FEmerytura.WypiszEmerytureBruttoRok;

    naleznosciMiesiac := FPodatek.ObliczNaleznosciMiesiacGPT(
      emeryturaBrutto, emeryturaBruttoRok, rokWiersza);
    emeryturaNetto := emeryturaBrutto - naleznosciMiesiac;
    rekordBiezacy := StringGridWaloryzacja.RowCount;

    StringGridWaloryzacja.InsertRowWithValues(rekordBiezacy, waloryzacje[i]);
    StringGridWaloryzacja.Cells[3, rekordBiezacy] := CurrToStr(emeryturaBrutto);
    StringGridWaloryzacja.Cells[4, rekordBiezacy] := CurrToStr(emeryturaNetto);
    StringGridWaloryzacja.Cells[5, rekordBiezacy] := CurrToStr(emeryturaBruttoRok);
  end;
end;

procedure TForm1.WyczyscDaneWejsciowe;
var
  i: integer;
begin
  //czyszczenie danych wejsciowych
  ComboBoxSystem.ItemIndex := 0;
  ComboBoxSystemChange(nil);
  EditPensjaBrutto.Text := '0';
  EditPodwyzkaBrutto.Text := '0';
  Edit10LatKwota.Text := '0';
  CheckBox10LatZ13.Checked := True;
  for i := 1 to 10 do
  begin
    StringGrid10Lat.Cells[0, i] := Format('Rok %d', [i]);
    StringGrid10Lat.Cells[1, i] := '0';
  end;
  DopasujSzerokoscKolumn10Lat;
  EditKwota15plus.Text := '0';
  CheckBox32Lata.Checked := False;
  ObliczanieWyslugiForm.WyczyscPola;
  if ComboBoxPodatekRok.Items.Count > 0 then
    ComboBoxPodatekRok.ItemIndex := ComboBoxPodatekRok.Items.Count - 1;
end;

procedure TForm1.WyczyscObliczeniaWyswietlane;
begin
  //wyswietlane wyliczenia
  EditEmeryturaPodstawa.Text := '0';
  EditWysluga.Text := '0';
  EditWyslugaProcent.Text := '0';
  EditEmeryturaBrutto.Text := '0';
  EditEmeryturaBruttoRok.Text := '0';
  EditEmeryturaNetto.Text := '0';

end;

procedure TForm1.WyczyscObliczeniaWykonane;
begin
  // czyszczenie pol
  fEmeryturaBrutto := 0;
  fEmeryturaBruttoRok := 0;
  fProcenty := 0;


  // czyszczenie obiektow
  fPodstawa.Clear();
  fWysluga.Clear();
  fEmerytura.Clear;
  fPodatek.Clear;
end;

procedure TForm1.WyczyscWszystkieDane;
begin
  // wyczyśc wszystkie dane
  WyczyscDaneWejsciowe;
  WyczyscObliczeniaWyswietlane;
  WyczyscObliczeniaWykonane;
  WyczyscPrzyszleEmerytury;
  WyczyscWaloryzacje;

end;

procedure TForm1.WyczyscPrzyszleEmerytury;
var
  wiersz, ostatniWiersz: integer;
begin

  ostatniWiersz := StringGridPrzyszleEmerytury.RowCount - 1;
  for wiersz := 1 to ostatniWiersz do
  begin

    StringGridPrzyszleEmerytury.Cells[1, wiersz] := '';
    StringGridPrzyszleEmerytury.Cells[2, wiersz] := '';
    StringGridPrzyszleEmerytury.Cells[3, wiersz] := '';
    StringGridPrzyszleEmerytury.Cells[4, wiersz] := '';

  end;
end;

procedure TForm1.WyczyscWaloryzacje;
begin
  StringGridWaloryzacja.RowCount := 1;
  EditWaloryzacjaPodstawa.Text := '0';
  EditWaloryzacjaWysluga.Text := '0';
  DateTimeWaloryzacja.Date := Now;
end;


procedure TForm1.ButtonWyliczWyslugeClick(Sender: TObject);
begin
  ObliczanieWyslugiForm.Show;
end;

procedure TForm1.ButtonWyczyscClick(Sender: TObject);
begin
  WyczyscWszystkieDane;
end;

procedure TForm1.ButtonWyczyscWaloryzacjeClick(Sender: TObject);
begin
  WyczyscWaloryzacje;
end;


procedure TForm1.CheckBox32LataChange(Sender: TObject);
begin
  if CheckBox32Lata.Checked then
  begin
    Label15plus.Enabled := True;
    EditKwota15plus.Enabled := True;
  end
  else
  begin
    Label15plus.Enabled := False;
    EditKwota15plus.Enabled := False;
  end;
end;


procedure TForm1.ZaladujLataPodatkowe;
var
  Lata: TStringArray;
  I: integer;
  PoprzedniWybor: string;
begin
  PoprzedniWybor := ComboBoxPodatekRok.Text;
  Lata := fPodatek.PobierzDostepneLata;
  if Length(Lata) = 0 then
    Exit;

  ComboBoxPodatekRok.Items.BeginUpdate;
  try
    ComboBoxPodatekRok.Items.Clear;
    for I := 0 to High(Lata) do
      ComboBoxPodatekRok.Items.Add(Lata[I]);

    I := ComboBoxPodatekRok.Items.IndexOf(PoprzedniWybor);
    if I < 0 then
      I := ComboBoxPodatekRok.Items.Count - 1;
    ComboBoxPodatekRok.ItemIndex := I;
  finally
    ComboBoxPodatekRok.Items.EndUpdate;
  end;
end;

procedure TForm1.InicjujPasekStanu;
var
  KatalogStartowy: string;
begin
  KatalogStartowy := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  if StatusBar1.Panels.Count >= 3 then
  begin
    StatusBar1.Panels[0].Text := 'Wersja: ' + PobierzWersjeProgramu + ' (' +
      {$IFDEF CPU64}'64-bit'{$ELSE}'32-bit'{$ENDIF} + ')';
    StatusBar1.Panels[1].Text := 'Katalog: ' + KatalogStartowy;
    StatusBar1.Panels[2].Text := '';
  end;
  fStatusOnline := soSprawdzanie;
  fStatusOnlineTekst := 'Sprawdzanie online...';
  fStatusOnlineOpis := 'Sprawdzanie dostępu do internetu i konfiguracji online...';
  StatusBar1.Hint := fStatusOnlineOpis;
  DopasujSzerokoscPaskaStanu;
end;

procedure TForm1.DopasujSzerokoscPaskaStanu;
var
  SzerPanel0, SzerPanel2, SzerokoscSrodka, MinPanel0, MinPanel2, MinSrodek, WysPaska: integer;
  Tekst0, Tekst2: string;
begin
  if StatusBar1.Panels.Count < 3 then
    Exit;

  StatusBar1.Canvas.Font.Assign(StatusBar1.Font);
  Tekst0 := StatusBar1.Panels[0].Text;
  Tekst2 := fStatusOnlineTekst;
  if Tekst2 = '' then
    Tekst2 := 'Sprawdzanie online...';

  MinPanel0 := ScaleDesignToForm(175);
  MinPanel2 := ScaleDesignToForm(205);
  MinSrodek := ScaleDesignToForm(140);

  SzerPanel0 := StatusBar1.Canvas.TextWidth(Tekst0) + ScaleDesignToForm(24);
  if SzerPanel0 < MinPanel0 then
    SzerPanel0 := MinPanel0;

  SzerPanel2 := StatusBar1.Canvas.TextWidth(Tekst2) + ScaleDesignToForm(40);
  if SzerPanel2 < MinPanel2 then
    SzerPanel2 := MinPanel2;

  WysPaska := StatusBar1.Canvas.TextHeight('Ag') + ScaleDesignToForm(10);
  if WysPaska < ScaleDesignToForm(29) then
    WysPaska := ScaleDesignToForm(29);
  StatusBar1.Height := WysPaska;

  StatusBar1.Panels[0].Width := SzerPanel0;
  StatusBar1.Panels[2].Width := SzerPanel2;

  SzerokoscSrodka := StatusBar1.ClientWidth - SzerPanel0 - SzerPanel2;
  if SzerokoscSrodka < MinSrodek then
    SzerokoscSrodka := MinSrodek;
  StatusBar1.Panels[1].Width := SzerokoscSrodka;
end;

procedure TForm1.RozpocznijSprawdzanieOnline;
begin
  if Assigned(fOnlineThread) then
  begin
    fOnlineThread.Terminate;
    fOnlineThread.WaitFor;
    FreeAndNil(fOnlineThread);
  end;
  fStatusOnline := soSprawdzanie;
  fStatusOnlineTekst := 'Sprawdzanie online...';
  fStatusOnlineOpis := 'Sprawdzanie dostępu do internetu i konfiguracji online...';
  StatusBar1.Hint := fStatusOnlineOpis;
  StatusBar1.Invalidate;
  fOnlineThread := TSprawdzOnlineThread.Create(Self);
end;

procedure TForm1.ZastosujWynikOnline(CzyOnline: Boolean; const Opis: string;
  const TekstPanelu: string);
begin
  if CzyOnline then
  begin
    fStatusOnline := soOnline;
    if TekstPanelu <> '' then
      fStatusOnlineTekst := TekstPanelu
    else
      fStatusOnlineTekst := 'Online (konfig OK)';
  end
  else
  begin
    fStatusOnline := soOffline;
    if TekstPanelu <> '' then
      fStatusOnlineTekst := TekstPanelu
    else
      fStatusOnlineTekst := 'Offline / brak konfig';
  end;
  fStatusOnlineOpis := Opis;
  if fInfoWydania.Sprawdzono and fInfoWydania.JestNowaWersja then
    StatusBar1.Hint := Opis + LineEnding +
      'Dostępna nowa wersja programu: ' + fInfoWydania.NowaWersja +
      ' (' + fInfoWydania.StronaWydania + ')'
  else
    StatusBar1.Hint := Opis;
  DopasujSzerokoscPaskaStanu;
  StatusBar1.Invalidate;
end;

procedure TForm1.ZastosujInfoWydania(const Info: TWersjaWydaniaInfo);
begin
  fInfoWydania := Info;
  if Info.Sprawdzono and Info.JestNowaWersja then
  begin
    MenuItem13.Enabled := True;
    MenuItem13.Caption := 'Aktualizuj program (' + Info.NowaWersja + ')';
    if StatusBar1.Panels.Count >= 1 then
      StatusBar1.Panels[0].Text := 'Wersja: ' + PobierzWersjeProgramu +
        ' (Nowa: ' + Info.NowaWersja + '!)';
    StatusBar1.Hint := fStatusOnlineOpis + LineEnding +
      'Dostępna nowa wersja programu: ' + Info.NowaWersja +
      ' (' + Info.StronaWydania + ')';
  end
  else
  begin
    MenuItem13.Enabled := False;
    MenuItem13.Caption := 'Aktualizuj program';
    if StatusBar1.Panels.Count >= 1 then
      StatusBar1.Panels[0].Text := 'Wersja: ' + PobierzWersjeProgramu + ' (' +
        {$IFDEF CPU64}'64-bit'{$ELSE}'32-bit'{$ENDIF} + ')';
  end;
  DopasujSzerokoscPaskaStanu;
end;

procedure TForm1.OdbierzStatusOnlineAsync(Data: PtrInt);
var
  Ok: Boolean;
  Komunikat: string;
  Wydanie: TWersjaWydaniaInfo;
begin
  if Data <> 0 then ;
  EnterCriticalSection(fOnlineLock);
  try
    Ok := fPendingOnlineOk;
    Komunikat := fPendingOnlineMsg;
    Wydanie := fPendingWydanie;
  finally
    LeaveCriticalSection(fOnlineLock);
  end;
  ZastosujWynikOnline(Ok, Komunikat);
  ZastosujInfoWydania(Wydanie);
end;

procedure TForm1.DopasujSzerokoscKolumn10Lat;
var
  SzerKol1: integer;
begin
  StringGrid10Lat.AutoSizeColumn(0);
  SzerKol1 := StringGrid10Lat.ClientWidth - StringGrid10Lat.ColWidths[0] - ScaleDesignToForm(4);
  if SzerKol1 < ScaleDesignToForm(220) then
    SzerKol1 := ScaleDesignToForm(220);
  StringGrid10Lat.ColWidths[1] := SzerKol1;
end;

procedure TForm1.InicjujTabele10Lat;
var
  i: integer;
begin
  StringGrid10Lat.Cells[0, 0] := 'Okres';
  StringGrid10Lat.Cells[1, 0] := 'Śr. pensja mies. brutto (PLN)';
  for i := 1 to 10 do
  begin
    StringGrid10Lat.Cells[0, i] := Format('Rok %d', [i]);
    if StringGrid10Lat.Cells[1, i] = '' then
      StringGrid10Lat.Cells[1, i] := '0';
  end;
  DopasujSzerokoscKolumn10Lat;
end;

procedure TForm1.DopasujWysokoscPodstawy;
var
  AktywnyPanel: TPanel;
  RamkaGroupBox, Odstep, SzerCombo: integer;
begin
  Odstep := ScaleDesignToForm(6);
  SzerCombo := GroupBox1.ClientWidth - ComboBoxSystem.Left - Odstep;
  if SzerCombo > ScaleDesignToForm(540) then
    SzerCombo := ScaleDesignToForm(540)
  else if SzerCombo < ScaleDesignToForm(260) then
    SzerCombo := ScaleDesignToForm(260);
  ComboBoxSystem.Width := SzerCombo;

  if ComboBoxSystem.ItemIndex = 2 then
    AktywnyPanel := PanelPodstawa10Lat
  else
    AktywnyPanel := PanelPodstawa1M;

  AktywnyPanel.Top := ComboBoxSystem.Top + ComboBoxSystem.Height + Odstep;
  RamkaGroupBox := GroupBox1.Height - GroupBox1.ClientHeight;
  if RamkaGroupBox < ScaleDesignToForm(20) then
    RamkaGroupBox := ScaleDesignToForm(25);
  GroupBox1.Height := AktywnyPanel.Top + AktywnyPanel.Height +
    PanelWspolneWejscie.Height + RamkaGroupBox + ScaleDesignToForm(4);
end;

procedure TForm1.DopasujRozmiarOknaDoEkranu;
var
  MaxSzer, MaxWys: integer;
begin
  MaxSzer := Screen.WorkAreaWidth - 16;
  MaxWys := Screen.WorkAreaHeight - 16;
  if (MaxSzer > 320) and (Width > MaxSzer) then
    Width := MaxSzer;
  if (MaxWys > 240) and (Height > MaxWys) then
    Height := MaxWys;
  if Left < Screen.WorkAreaLeft then
    Left := Screen.WorkAreaLeft;
  if Top < Screen.WorkAreaTop then
    Top := Screen.WorkAreaTop;
  if Left + Width > Screen.WorkAreaLeft + Screen.WorkAreaWidth then
    Left := Screen.WorkAreaLeft + Screen.WorkAreaWidth - Width;
  if Top + Height > Screen.WorkAreaTop + Screen.WorkAreaHeight then
    Top := Screen.WorkAreaTop + Screen.WorkAreaHeight - Height;
end;

procedure TForm1.ComboBoxSystemChange(Sender: TObject);
begin
  case ComboBoxSystem.ItemIndex of
    1: fWysluga.SystemEmerytalny := se1999do2012;
    2: fWysluga.SystemEmerytalny := seOd2013;
  else
    fWysluga.SystemEmerytalny := sePrzed1999;
  end;

  if ComboBoxSystem.ItemIndex = 2 then
  begin
    PanelPodstawa1M.Visible := False;
    PanelPodstawa10Lat.Visible := True;
  end
  else
  begin
    PanelPodstawa10Lat.Visible := False;
    PanelPodstawa1M.Visible := True;
  end;
  DopasujWysokoscPodstawy;
end;

procedure TForm1.ButtonWypelnij10LatClick(Sender: TObject);
var
  kwota: currency;
  i: integer;
begin
  if (not TryStrToCurrPL(Edit10LatKwota.Text, kwota)) or (kwota <= 0) then
  begin
    ShowMessage('Podaj poprawną kwotę miesięczną większą od 0.');
    Exit;
  end;
  for i := 1 to 10 do
    StringGrid10Lat.Cells[1, i] := FormatFloat('0.00', kwota);
end;

procedure TForm1.ButtonImport10LatClick(Sender: TObject);
var
  Wiersze: TImportWiersz10LatArray;
  Blad, OkresTekst: string;
  StartIdx, Ile, i: integer;
  Wybor: TModalResult;
begin
  if not OpenDialog1.Execute then
    Exit;

  if not WczytajPensje10LatZPliku(OpenDialog1.FileName, Wiersze, Blad) then
  begin
    ShowMessage(Blad);
    Exit;
  end;

  StartIdx := 0;
  Ile := Length(Wiersze);
  if Ile > 10 then
  begin
    Wybor := MessageDlg(
      Format('Plik zawiera dane za %d lat.' + LineEnding +
        'Czy użyć 10 OSTATNICH lat (%s – %s)?' + LineEnding +
        '(Tak = 10 ostatnich lat, Nie = 10 pierwszych lat)',
        [Ile, Wiersze[Ile - 10].Okres, Wiersze[Ile - 1].Okres]),
      mtConfirmation, [mbYes, mbNo, mbCancel], 0);
    if Wybor = mrCancel then
      Exit;
    if Wybor = mrYes then
      StartIdx := Ile - 10;
    Ile := 10;
  end;

  for i := 0 to Ile - 1 do
  begin
    OkresTekst := Trim(Wiersze[StartIdx + i].Okres);
    if OkresTekst = '' then
      OkresTekst := Format('Rok %d', [i + 1]);
    StringGrid10Lat.Cells[0, i + 1] := OkresTekst;
    StringGrid10Lat.Cells[1, i + 1] := FormatFloat('0.00', Wiersze[StartIdx + i].Pensja);
  end;

  for i := Ile + 1 to 10 do
  begin
    StringGrid10Lat.Cells[0, i] := Format('Rok %d', [i]);
    StringGrid10Lat.Cells[1, i] := '0';
  end;

  DopasujSzerokoscKolumn10Lat;

  if Ile < 10 then
    ShowMessage(Format('Zaimportowano %d z 10 wymaganych lat. Uzupełnij pozostałe wiersze ręcznie.', [Ile]))
  else
    ShowMessage(Format('Zaimportowano pensje za 10 lat z pliku: %s', [ExtractFileName(OpenDialog1.FileName)]));
end;

procedure TForm1.ButtonSzablon10LatClick(Sender: TObject);
var
  StaryFiltr, StaryTytul, Blad: string;
begin
  StaryFiltr := SaveDialog1.Filter;
  StaryTytul := SaveDialog1.Title;
  try
    SaveDialog1.Title := 'Zapisz wzór pliku CSV dla 10 lat';
    SaveDialog1.Filter := 'Pliki CSV (*.csv)|*.csv|Wszystkie pliki (*.*)|*.*';
    SaveDialog1.InitialDir := SciezkaEksportu(True);
    SaveDialog1.FileName := 'wzor_10_lat.csv';
    if SaveDialog1.Execute then
    begin
      if ZapiszSzablon10LatCSV(SaveDialog1.FileName, Blad) then
        ShowMessage('Zapisano wzór CSV: ' + SaveDialog1.FileName)
      else
        ShowMessage(Blad);
    end;
  finally
    SaveDialog1.Filter := StaryFiltr;
    SaveDialog1.Title := StaryTytul;
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  InitCriticalSection(fOnlineLock);
  // tworzenie obiektów
  fPodatek := TPodatek.Create;
  fPodstawa := TPodstawaStara.Create;
  fWysluga := Twysluga.Create;
  fEmerytura := TEmerytura.Create;
  InicjujTabele10Lat;
  ComboBoxSystemChange(nil);
  ZaladujLataPodatkowe;
  // zapisanie rozdzielczosci ekranu
  FOriginalPixelsPerInch := Screen.PixelsPerInch;
  DopasujRozmiarOknaDoEkranu;
  InicjujPasekStanu;
  StringGridPrzyszleEmerytury.AutoSizeColumns;
  StringGridWaloryzacja.AutoSizeColumns;
  RozpocznijSprawdzanieOnline;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  if Assigned(fOnlineThread) then
  begin
    fOnlineThread.Terminate;
    fOnlineThread.WaitFor;
    FreeAndNil(fOnlineThread);
  end;
  Application.RemoveAsyncCalls(Self);
  DoneCriticalSection(fOnlineLock);
  FreeAndNil(fPodatek);
  FreeAndNil(fPodstawa);
  FreeAndNil(fWysluga);
  FreeAndNil(fEmerytura);
end;

procedure TForm1.FormResize(Sender: TObject);
begin
  DopasujWysokoscPodstawy;
  DopasujSzerokoscPaskaStanu;
end;

procedure TForm1.StatusBar1DrawPanel(StatusBar: TStatusBar; Panel: TStatusPanel;
  const Rect: TRect);
var
  Cx, Cy, Promien: integer;
  KolorWypelnienia, KolorObwodu: TColor;
  Tekst: string;
  TekstY: integer;
begin
  if Panel.Index <> 2 then
    Exit;

  StatusBar.Canvas.Font.Assign(StatusBar.Font);
  StatusBar.Canvas.Brush.Color := StatusBar.Color;
  StatusBar.Canvas.FillRect(Rect);

  case fStatusOnline of
    soOnline:
      begin
        KolorWypelnienia := RGBToColor(34, 177, 76);
        KolorObwodu := RGBToColor(24, 130, 54);
        Tekst := fStatusOnlineTekst;
      end;
    soOffline:
      begin
        KolorWypelnienia := RGBToColor(220, 53, 69);
        KolorObwodu := RGBToColor(176, 38, 52);
        Tekst := fStatusOnlineTekst;
      end;
  else
    KolorWypelnienia := RGBToColor(230, 162, 60);
    KolorObwodu := RGBToColor(184, 125, 40);
    Tekst := fStatusOnlineTekst;
  end;

  Promien := ScaleDesignToForm(5);
  if Promien < 4 then
    Promien := 4;
  Cx := Rect.Left + Promien + ScaleDesignToForm(6);
  Cy := (Rect.Top + Rect.Bottom) div 2;
  StatusBar.Canvas.Pen.Color := KolorObwodu;
  StatusBar.Canvas.Brush.Color := KolorWypelnienia;
  StatusBar.Canvas.Ellipse(Cx - Promien, Cy - Promien, Cx + Promien + 1, Cy + Promien + 1);

  StatusBar.Canvas.Brush.Style := bsClear;
  StatusBar.Canvas.Font.Color := clWindowText;
  TekstY := (Rect.Top + Rect.Bottom - StatusBar.Canvas.TextHeight(Tekst)) div 2;
  StatusBar.Canvas.TextOut(Cx + Promien + ScaleDesignToForm(7), TekstY, Tekst);
end;

procedure TForm1.MenuItem2Click(Sender: TObject);
begin
  Close;
end;

procedure TForm1.MenuItem3Click(Sender: TObject);
begin
  Form3.Show;
end;

procedure TForm1.ComboBoxPodatekRokChange(Sender: TObject);
begin
  EditEmeryturaNetto.Text := CurrToStr(ObliczEmerytureNetto);
  if fPodstawa.fPodstawa > 0 then
    ObliczPrzyszleEmerytury;
end;

procedure TForm1.MenuItem5Click(Sender: TObject);
begin
  SaveDialog1.InitialDir := SciezkaEksportu(True);
  SaveDialog1.FileName := 'waloryzacja.csv';
  if SaveDialog1.Execute then
    StringGridWaloryzacja.SaveToCSVFile(SaveDialog1.Filename, ';', True)
  else
    ShowMessage('Nie wybrano pliku!');
end;

procedure TForm1.MenuItem6Click(Sender: TObject);
begin
  SaveDialog1.InitialDir := SciezkaEksportu(True);
  SaveDialog1.FileName := 'emerytury.csv';
  if SaveDialog1.Execute then
    StringGridPrzyszleEmerytury.SaveToCSVFile(SaveDialog1.Filename, ';', True)
  else
    ShowMessage('Nie wybrano pliku!');
end;

{ Zachowane wyłącznie dla usuniętego menu Testuj:
procedure TForm1.MenuItem8Click(Sender: TObject);    // do testu waloryzacji
var
  testObj: TPodstawaWaloryzowana;
  wynik: string;
  i: integer;
  tabela: array of array of string;
begin
  testObj := TPodstawaWaloryzowana.Create;
  try
    tabela := testObj.WypiszWaloryzacje();
    wynik := '';
    for i := Low(tabela) to High(tabela) do
    begin
      wynik := wynik + tabela[i][0] + ': ' + tabela[i][1] + LineEnding;
    end;
    ShowMessage('Test ' + LineEnding + wynik);
  finally
    testObj.Free;
  end;
end;
}




procedure TForm1.ButtonWaloryzacjaClick(Sender: TObject);
begin
  PageControl1.TabIndex := 2;
  EditWaloryzacjaPodstawa.Text := EditEmeryturaPodstawa.Text;
  EditWaloryzacjaWysluga.Text := EditWyslugaProcent.Text;
  DateTimewaloryzacja.Date := Now;
end;

procedure TForm1.ButtonObliczWaloryzacjeClick(Sender: TObject);
begin
  SzacujWaloryzacje;
  StringGridWaloryzacja.AutoSizeColumns;
end;

procedure TForm1.ButtonObliczClick(Sender: TObject);
begin
  if ObliczEmeryture then
  begin
    ObliczPrzyszleEmerytury;
    StringGridPrzyszleEmerytury.AutoSizeColumns;
  end;
end;

function TForm1.ObliczEmeryture: boolean;
var
  podstawa, dochody, dodatek15: currency;
  zarobki10Lat: array[0..9] of currency;
  i: integer;
begin
  Result := False;
  if not SprawdzWymaganeDane then Exit;

  case ComboBoxSystem.ItemIndex of
    1: fWysluga.SystemEmerytalny := se1999do2012;
    2: fWysluga.SystemEmerytalny := seOd2013;
  else
    fWysluga.SystemEmerytalny := sePrzed1999;
  end;

  FWysluga.UstawWyslugeStr(EditWysluga.Text);

  if CheckBox32Lata.Checked then
    dodatek15 := StrToCurrPL(EditKwota15plus.Text)
  else
    dodatek15 := 0;

  // obliczenia podstawy
  if ComboBoxSystem.ItemIndex = 2 then
  begin
    for i := 0 to 9 do
      zarobki10Lat[i] := StrToCurrPL(StringGrid10Lat.Cells[1, i + 1]);
    podstawa := fPodstawa.WyliczPodstawe10Lat(zarobki10Lat, CheckBox10LatZ13.Checked, dodatek15);
  end
  else
  begin
    dochody := StrToCurrPL(EditPensjaBrutto.Text) + StrToCurrPL(EditPodwyzkaBrutto.Text);
    podstawa := fPodstawa.wyliczPodstawe(dochody, dodatek15);
  end;

  fEmeryturaBrutto := FEmerytura.WyliczEmerytureBrutto(podstawa, FWysluga.wypisz);
  fEmeryturaBruttoRok := FEmerytura.WypiszEmerytureBruttoRok;

  // wyswietlanie
  EditEmeryturaPodstawa.Text := CurrToStr(podstawa);
  EditWyslugaProcent.Text := EditWysluga.Text;
  EditEmeryturaBrutto.Text := CurrToStr(fEmeryturaBrutto);
  EditEmeryturaBruttoRok.Text := CurrToStr(fEmeryturaBruttoRok);
  EditEmeryturaNetto.Text := CurrToStr(ObliczEmerytureNetto);

  Result := True;
end;

procedure TForm1.ObliczPrzyszleEmerytury;

var
  podstawa, procenty, emeryturaBrutto, emeryturaBruttoRok, emeryturaNetto: currency;
  wiersz, ostatniWiersz: integer;
begin

  WyczyscPrzyszleEmerytury;

  ostatniWiersz := StringGridPrzyszleEmerytury.RowCount - 1;
  for wiersz := 1 to ostatniWiersz do
  begin
    procenty := FWysluga.WypiszWyslugeZaRok(wiersz - 1);

    podstawa := fPodstawa.fPodstawa;
    emeryturaBrutto := FEmerytura.WyliczEmerytureBrutto(podstawa, procenty);
    emeryturaBruttoRok := emeryturaBrutto * 12;
    emeryturaNetto := ObliczEmerytureNetto(emeryturaBrutto, emeryturaBruttoRok);


    StringGridPrzyszleEmerytury.Cells[1, wiersz] := CurrToStr(procenty);
    StringGridPrzyszleEmerytury.Cells[2, wiersz] := CurrToStr(emeryturaNetto);
    StringGridPrzyszleEmerytury.Cells[3, wiersz] := CurrToStr(emeryturaBrutto);
    StringGridPrzyszleEmerytury.Cells[4, wiersz] := CurrToStr(emeryturaBruttoRok);

  end;

end;

function TForm1.ObliczEmerytureNetto: currency;

var
  naleznosciMiesiac, emeryturaNetto: currency;
begin
  //SprawdzWyliczeniaBrutto;
  naleznosciMiesiac := FPodatek.ObliczNaleznosciMiesiacGPT(
    fEmeryturaBrutto, fEmeryturaBruttoRok, ComboBoxPodatekRok.Text);
  //naleznosciMiesiac:=FPodatek.ObliczNaleznosciMiesiac(emeryturaBrutto,emeryturaBruttoRok);
  emeryturaNetto := fEmeryturaBrutto - naleznosciMiesiac;
  Result := emeryturaNetto;
end;

function TForm1.ObliczEmerytureNetto(
  emeryturaBrutto, emeryturaBruttoRok: currency): currency;

var
  naleznosciMiesiac, emeryturaNetto: currency;
begin
  naleznosciMiesiac := FPodatek.ObliczNaleznosciMiesiacGPT(
    emeryturaBrutto, emeryturaBruttoRok, ComboBoxPodatekRok.Text);
  emeryturaNetto := emeryturaBrutto - naleznosciMiesiac;
  Result := emeryturaNetto;
end;

procedure TForm1.PustyStringNaZero(Sender: TObject);
begin
  if (Sender is TEdit) then
  begin
    if TEdit(Sender).Text = '' then
      TEdit(Sender).Text := IntToStr(0);
  end
  else if (Sender is TComboBox) then
  begin
    if TComboBox(Sender).Text = '' then
      TComboBox(Sender).Text := IntToStr(0);
  end;
end;

procedure TForm1.MenuItem9Click(Sender: TObject);
begin
  Self.ScaleBy(110, 100);
  DopasujWysokoscPodstawy;
  DopasujSzerokoscPaskaStanu;
  DopasujRozmiarOknaDoEkranu;
end;

procedure TForm1.MenuItem10Click(Sender: TObject);
begin
  Self.ScaleBy(100, 110);
  DopasujWysokoscPodstawy;
  DopasujSzerokoscPaskaStanu;
end;

procedure TForm1.MenuItem12Click(Sender: TObject);
var
  WaloryzacjeOK, PodatkiOK: Boolean;
begin
  if PobierzKonfiguracjeOnline(WaloryzacjeOK, PodatkiOK) then
  begin
    fPodstawa.PrzeladujWaloryzacje;
    fPodatek.PrzeladujPodatki;
    ZaladujLataPodatkowe;
    if fPodstawa.fPodstawa > 0 then
    begin
      EditEmeryturaNetto.Text := CurrToStr(ObliczEmerytureNetto);
      ObliczPrzyszleEmerytury;
    end;
    ZastosujWynikOnline(True,
      'Konfiguracja zaktualizowana z GitHub Data/Emerytura (waloryzacje.csv, podatki.csv).',
      'Konfiguracja zaktualizowana');
  end
  else
  begin
    if WaloryzacjeOK then
      fPodstawa.PrzeladujWaloryzacje;
    if PodatkiOK then
    begin
      fPodatek.PrzeladujPodatki;
      ZaladujLataPodatkowe;
    end;
    ZastosujWynikOnline(False,
      'Nie udało się pobrać wszystkich plików konfiguracyjnych z GitHub.',
      'Błąd aktualizacji konfig');
    ShowMessage('Nie udało się pobrać pełnej konfiguracji z internetu. Używana jest konfiguracja lokalna.');
  end;
end;

procedure TForm1.MenuItem13Click(Sender: TObject);
var
  SciezkaInstalatora, Blad, NazwaPliku: string;
  Wybor: TModalResult;
begin
  if not (fInfoWydania.Sprawdzono and fInfoWydania.JestNowaWersja) then
  begin
    MenuItem13.Enabled := False;
    Exit;
  end;

  if fInfoWydania.AdresPobierania <> '' then
  begin
    Wybor := MessageDlg(
      'Dostępna jest nowa wersja programu: ' + fInfoWydania.NowaWersja +
      ' (obecna: ' + PobierzWersjeProgramu + ').' + LineEnding +
      'Czy pobrać i uruchomić instalator?',
      mtConfirmation, [mbYes, mbNo], 0);
    if Wybor <> mrYes then
      Exit;

    NazwaPliku := fInfoWydania.NazwaPlikuInstalatora;
    if NazwaPliku = '' then
      NazwaPliku := 'Emka-Setup.exe';
    SciezkaInstalatora := IncludeTrailingPathDelimiter(GetTempDir(False)) + NazwaPliku;

    Screen.Cursor := crHourGlass;
    try
      if PobierzPlikBinarny(fInfoWydania.AdresPobierania, SciezkaInstalatora, Blad) then
      begin
        ShellExecuteW(0, 'open', PWideChar(UnicodeString(SciezkaInstalatora)), nil, nil, SW_SHOWNORMAL);
        Close;
        Exit;
      end;
    finally
      Screen.Cursor := crDefault;
    end;

    if MessageDlg(
      'Nie udało się pobrać instalatora (' + Blad + ').' + LineEnding +
      'Czy otworzyć stronę wydania w przeglądarce?',
      mtWarning, [mbYes, mbNo], 0) = mrYes then
      OpenURL(fInfoWydania.StronaWydania);
  end
  else
    OpenURL(fInfoWydania.StronaWydania);
end;

end.
