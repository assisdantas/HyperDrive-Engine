program demointervalo;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UIntervalo;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Intervalo de datas';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmIntervalo, frmIntervalo);
  Application.Run;
end.
