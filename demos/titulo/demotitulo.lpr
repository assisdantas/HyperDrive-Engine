program demotitulo;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UTitulo;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Barra de título';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmTitulo, frmTitulo);
  Application.Run;
end.
