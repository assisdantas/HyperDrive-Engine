unit UEspera;

{ Demonstração do THyeLoadingPanel. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, HyeLoadingPanel;

type

  { TfrmEspera }

  TfrmEspera = class(TForm)
    btnConsulta: TButton;
    btnLote: TButton;
    chkBloquear: TCheckBox;
    chkAnel: TCheckBox;
    edtTexto: TEdit;
    HyeLoadingPanel1: THyeLoadingPanel;
    lblTexto: TLabel;
    lblCliques: TLabel;
    procedure btnConsultaClick(Sender: TObject);
    procedure btnLoteClick(Sender: TObject);
    procedure chkAnelChange(Sender: TObject);
    procedure chkBloquearChange(Sender: TObject);
  private
    FCount: Integer;
    procedure CountClick;
  end;

var
  frmEspera: TfrmEspera;

implementation

{$R *.lfm}

procedure TfrmEspera.CountClick;
begin
  Inc(FCount);
  lblCliques.Caption := Format('Vezes executado: %d', [FCount]);
end;

// A aplicação fica parada de verdade, como numa consulta demorada. O anel continua girando.
procedure TfrmEspera.btnConsultaClick(Sender: TObject);
begin
  CountClick;
  HyeLoadingPanel1.Max := 0;
  HyeLoadingPanel1.BeginWait('Consultando pedidos...');
  try
    Sleep(10000);
  finally
    HyeLoadingPanel1.EndWait;
  end;
end;

// Um laço, com texto e progresso. Não é preciso chamar ProcessMessages.
procedure TfrmEspera.btnLoteClick(Sender: TObject);
const
  TOTAL = 120;
var
  I: Integer;
begin
  CountClick;
  HyeLoadingPanel1.Max := TOTAL;
  HyeLoadingPanel1.Position := 0;
  HyeLoadingPanel1.BeginWait('Preparando...');
  try
    for I := 1 to TOTAL do
    begin
      HyeLoadingPanel1.Caption := Format('Fornecedor %d de %d', [I, TOTAL]) + LineEnding + 'Inserindo verba...';
      Sleep(40);
      HyeLoadingPanel1.Position := I;
    end;
  finally
    HyeLoadingPanel1.EndWait;
  end;
end;

procedure TfrmEspera.chkAnelChange(Sender: TObject);
begin
  HyeLoadingPanel1.ShowRing := chkAnel.Checked;
end;

procedure TfrmEspera.chkBloquearChange(Sender: TObject);
begin
  HyeLoadingPanel1.BlockForm := chkBloquear.Checked;
end;

end.
