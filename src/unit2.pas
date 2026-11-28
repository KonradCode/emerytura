unit Unit2;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type

  { TForm2 }

  TForm2 = class(TForm)
    ButtonObliczProcenty: TButton;
    CheckBoxArt15aa: TCheckBox;
    CheckBoxInwalidztwo15: TCheckBox;
    EditCywilneNieskladkoweLata: TEdit;
    EditCywilneNieskladkoweMiesiace: TEdit;
    EditCywilneSkladkoweLata: TEdit;
    EditCywilneSkladkoweMiesiace: TEdit;
    EditWarunkiSzczegolneLata: TEdit;
    Label4: TLabel;
    Label5: TLabel;
    LabelCywNieskl: TLabel;
    LabelCywNiesklLat: TLabel;
    LabelCywNiesklMies: TLabel;
    LabelCywSkl: TLabel;
    LabelCywSklLat: TLabel;
    LabelCywSklMies: TLabel;
    LabelLata: TLabel;
    LabelSystemInfo: TLabel;
    LabelWarunki: TLabel;
    LabelWarunkiLat: TLabel;
    EditLata: TEdit;
    EditMiesiace: TEdit;
    procedure ButtonObliczProcentyClick(Sender: TObject);
    procedure CheckBoxArt15aaChange(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure EditMiesiaceChange(Sender: TObject);
  private
    procedure OdswiezTrybSystemu;
  public
    procedure WyczyscPola;
  end;

var
  ObliczanieWyslugiForm: TForm2;

implementation

uses Unit1, wysluga;

{$R *.lfm}

{ TForm2 }

procedure TForm2.WyczyscPola;
begin
  EditLata.Text := '0';
  EditMiesiace.Text := '0';
  EditCywilneSkladkoweLata.Text := '0';
  EditCywilneSkladkoweMiesiace.Text := '0';
  EditCywilneNieskladkoweLata.Text := '0';
  EditCywilneNieskladkoweMiesiace.Text := '0';
  EditWarunkiSzczegolneLata.Text := '0';
  CheckBoxArt15aa.Checked := False;
  CheckBoxInwalidztwo15.Checked := False;
end;

procedure TForm2.OdswiezTrybSystemu;
var
  Sys: TSystemEmerytalny;
  SklAktywne, NiesklAktywne: Boolean;
begin
  Sys := Form1.FWysluga.SystemEmerytalny;
  case Sys of
    sePrzed1999:
      LabelSystemInfo.Caption := 'System: przed 02.01.1999 (min. 15 lat = 40%, +2,6%/rok)';
    se1999do2012:
      LabelSystemInfo.Caption := 'System: 1999–2012 (min. 15 lat = 40%, +2,6%/rok)';
    seOd2013:
      LabelSystemInfo.Caption := 'System: od 01.01.2013 (min. 25 lat = 60%, +3,0%/rok)';
  end;

  CheckBoxArt15aa.Enabled := (Sys = se1999do2012);
  if Sys <> se1999do2012 then
    CheckBoxArt15aa.Checked := False;

  SklAktywne := (Sys = sePrzed1999) or ((Sys = se1999do2012) and CheckBoxArt15aa.Checked);
  NiesklAktywne := (Sys = sePrzed1999);

  LabelCywSkl.Enabled := SklAktywne;
  EditCywilneSkladkoweLata.Enabled := SklAktywne;
  LabelCywSklLat.Enabled := SklAktywne;
  EditCywilneSkladkoweMiesiace.Enabled := SklAktywne;
  LabelCywSklMies.Enabled := SklAktywne;

  LabelCywNieskl.Enabled := NiesklAktywne;
  EditCywilneNieskladkoweLata.Enabled := NiesklAktywne;
  LabelCywNiesklLat.Enabled := NiesklAktywne;
  EditCywilneNieskladkoweMiesiace.Enabled := NiesklAktywne;
  LabelCywNiesklMies.Enabled := NiesklAktywne;
end;

procedure TForm2.FormShow(Sender: TObject);
begin
  OdswiezTrybSystemu;
end;

procedure TForm2.CheckBoxArt15aaChange(Sender: TObject);
begin
  OdswiezTrybSystemu;
end;

procedure TForm2.ButtonObliczProcentyClick(Sender: TObject);
var
  lata, miesiace: integer;
  cywSklLata, cywSklMies, cywNiesklLata, cywNiesklMies, warunkiLata: integer;
  minLat: integer;
begin
  if (not TryStrToInt(Trim(EditLata.Text), lata)) or (lata < 0) then
  begin
    ShowMessage('Podaj poprawną liczbę lat służby (liczba całkowita >= 0).');
    Exit;
  end;
  if (not TryStrToInt(Trim(EditMiesiace.Text), miesiace)) or (miesiace < 0) or (miesiace > 12) then
  begin
    ShowMessage('Podaj poprawną liczbę miesięcy służby (0 - 12).');
    Exit;
  end;

  if (not TryStrToInt(Trim(EditCywilneSkladkoweLata.Text), cywSklLata)) or (cywSklLata < 0) then
    cywSklLata := 0;
  if (not TryStrToInt(Trim(EditCywilneSkladkoweMiesiace.Text), cywSklMies)) or (cywSklMies < 0) or (cywSklMies > 12) then
    cywSklMies := 0;
  if (not TryStrToInt(Trim(EditCywilneNieskladkoweLata.Text), cywNiesklLata)) or (cywNiesklLata < 0) then
    cywNiesklLata := 0;
  if (not TryStrToInt(Trim(EditCywilneNieskladkoweMiesiace.Text), cywNiesklMies)) or (cywNiesklMies < 0) or (cywNiesklMies > 12) then
    cywNiesklMies := 0;
  if (not TryStrToInt(Trim(EditWarunkiSzczegolneLata.Text), warunkiLata)) or (warunkiLata < 0) then
    warunkiLata := 0;

  Form1.FWysluga.Inwalidztwo15 := CheckBoxInwalidztwo15.Checked;
  Form1.FWysluga.UwzglednijArt15aa := CheckBoxArt15aa.Checked;
  Form1.FWysluga.UstawOkresyDodatkowe(
    cywSklLata, cywSklMies, cywNiesklLata, cywNiesklMies, warunkiLata);

  Form1.FWysluga.Oblicz(lata, miesiace);
  Form1.EditWysluga.Text := FormatFloat('0.##', Form1.FWysluga.Wypisz);
  if lata >= 32 then
    Form1.CheckBox32Lata.Checked := True;

  minLat := Form1.FWysluga.MinimalneLataSluzby;
  if lata < minLat then
    ShowMessage(Format('W wybranym systemie minimalny staż do emerytury wynosi %d lat (bieżąca wysługa = 0%%).' +
      LineEnding + 'Po wpisaniu pełnych danych prognoza przyszłych lat pojawi się w zakładce "Przyszła emerytura".', [minLat]));

  Self.Close;
end;

procedure TForm2.FormDeactivate(Sender: TObject);
begin
  // Nie nadpisuj wysługi na Form1 przy utracie fokusu bez kliknięcia "Oblicz procenty"
end;

procedure TForm2.EditMiesiaceChange(Sender: TObject);
var
  miesiace: integer;
begin
  if (Sender is TEdit) and TryStrToInt(Trim(TEdit(Sender).Text), miesiace) and (miesiace > 12) then
    TEdit(Sender).Text := '12';
end;

end.
