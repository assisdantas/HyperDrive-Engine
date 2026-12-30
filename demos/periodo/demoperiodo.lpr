program demoperiodo;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UPeriodo;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Botão de período';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmPeriodo, frmPeriodo);
  Application.Run;
end.
