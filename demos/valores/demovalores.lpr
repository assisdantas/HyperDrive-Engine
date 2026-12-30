program demovalores;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UValores;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Campos de valor e de número';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmValores, frmValores);
  Application.Run;
end.
