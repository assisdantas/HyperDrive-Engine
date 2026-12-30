program demoavisos;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UAvisos;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Avisos';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmAvisos, frmAvisos);
  Application.Run;
end.
