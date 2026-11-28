unit Unit3;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls;

type

  { TForm3 }

  TForm3 = class(TForm)
    Image1: TImage;
    StaticText1: TStaticText;
    procedure FormCreate(Sender: TObject);
  private

  public

  end;

var
  Form3: TForm3;

implementation

uses Funkcje;

{$R *.lfm}

{ TForm3 }

procedure TForm3.FormCreate(Sender: TObject);
var
  WersjaTekst: string;
begin
  WersjaTekst := 'Wersja ' + PobierzWersjeProgramu + LineEnding +
    'Kompilacja: ' + PobierzInfoKompilacji;
  StaticText1.Caption := StringReplace(StaticText1.Caption, 'wersja', WersjaTekst, [rfReplaceAll]);
end;

end.

