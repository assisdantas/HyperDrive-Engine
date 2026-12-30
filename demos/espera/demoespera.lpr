program demoespera;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UEspera;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Painel de espera';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmEspera, frmEspera);
  Application.Run;
end.
