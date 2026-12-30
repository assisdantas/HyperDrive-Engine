program democompleta;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UCompleta;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Consulta de pedidos';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmCompleta, frmCompleta);
  Application.Run;
end.
