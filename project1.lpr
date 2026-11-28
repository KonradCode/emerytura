program project1;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF HASAMIGA}
  athreads,
  {$ENDIF}
  Interfaces, // this includes the LCL widgetset  VersionSupport,
  Forms, datetimectrls, Funkcje, Unit1, Unit2, Unit3

  { you can add units after this };

{$R *.res}

begin
  SkonfigurujSciezkeDll('dlls');
  RequireDerivedFormResource:=True;
  Application.Title:='Emka Symulator';
  Application.Scaled:=True;
  Application.Initialize;
  Application.CreateForm(TForm1, Form1);
  Application.CreateForm(TForm2, ObliczanieWyslugiForm);
  Application.CreateForm(TForm3, Form3);
  Application.Run;
end.

