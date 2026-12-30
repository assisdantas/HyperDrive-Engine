program demopesquisa;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, UPesquisa;

{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Title := 'Campo de pesquisa';
  Application.Scaled := True;
  Application.Initialize;
  Application.CreateForm(TfrmPesquisa, frmPesquisa);
  Application.Run;
end.
