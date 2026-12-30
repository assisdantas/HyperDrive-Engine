program democartoes;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UCartoes;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Cartões de informação';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmCartoes, frmCartoes);
  Application.Run;
end.
