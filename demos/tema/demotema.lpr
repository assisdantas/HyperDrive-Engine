program demotema;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UTema;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Tema da aplicação';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmTema, frmTema);
  Application.Run;
end.
