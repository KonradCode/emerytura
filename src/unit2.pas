unit Unit2;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type

  { TForm2 }

  TForm2 = class(TForm)
    ButtonObliczProcenty: TButton;
    Label4: TLabel;
    Label5: TLabel;
    EditLata: TEdit;
    EditMiesiace: TEdit;
    procedure ButtonObliczProcentyClick(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure EditMiesiaceChange(Sender: TObject);
  private

  public

  end;

var
  ObliczanieWyslugiForm: TForm2;

implementation

uses Unit1;

{$R *.lfm}

{ TForm2 }

procedure TForm2.ButtonObliczProcentyClick(Sender: TObject);
var
  lata, miesiace: integer;
begin
  if (not TryStrToInt(Trim(EditLata.Text), lata)) or (lata < 0) then
  begin
    ShowMessage('Podaj poprawną liczbę lat służby (liczba całkowita >= 0).');
    Exit;
  end;

  if (not TryStrToInt(Trim(EditMiesiace.Text), miesiace)) or (miesiace < 0) or (miesiace > 12) then
  begin
    ShowMessage('Podaj poprawną liczbę miesięcy (0 - 12).');
    Exit;
  end;

  Form1.FWysluga.oblicz(lata, miesiace);
  Form1.EditWysluga.Text := Form1.FWysluga.wypiszStr;
  if lata >= 32 then
    Form1.CheckBox32Lata.Checked := True;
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
  if TryStrToInt(Trim(EditMiesiace.Text), miesiace) and (miesiace > 12) then
    EditMiesiace.Text := '12';
end;

end.
