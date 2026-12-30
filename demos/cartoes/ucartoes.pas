unit UCartoes;

{ Demonstração do THyeInfoCard: uma linha de cartões que divide a largura do form. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, HyeInfoCard;

type

  { TfrmCartoes }

  TfrmCartoes = class(TForm)
    btnAtualizar: TButton;
    chkErros: TCheckBox;
    crdBloqueados: THyeInfoCard;
    crdErros: THyeInfoCard;
    crdNegativos: THyeInfoCard;
    crdSaldo: THyeInfoCard;
    lblAjuda: TLabel;
    lblSituacao: TLabel;
    pnlCartoes: TPanel;
    procedure btnAtualizarClick(Sender: TObject);
    procedure chkErrosChange(Sender: TObject);
    procedure crdNegativosClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    FNegative: Boolean;
    procedure ShowCards;
  end;

var
  frmCartoes: TfrmCartoes;

implementation

{$R *.lfm}

procedure TfrmCartoes.FormCreate(Sender: TObject);
begin
  ShowCards;
end;

procedure TfrmCartoes.ShowCards;
const
  SALDOS: array[Boolean] of Currency = (1284350.75, -18220.4);
  CORES: array[Boolean] of TColor = (clGreen, clRed);
begin
  crdSaldo.Value := 'R$ ' + FormatCurr('#,##0.00', SALDOS[FNegative]);
  crdSaldo.ValueColor := CORES[FNegative];
  crdSaldo.Detail := '42 contas em 3 filiais';
  crdNegativos.Value := '5';
  crdNegativos.Detail := 'Pior: -8.412,30';
  crdBloqueados.Value := '12';
  crdBloqueados.Detail := 'R$ 96.300,00 em pedidos';
end;

procedure TfrmCartoes.btnAtualizarClick(Sender: TObject);
begin
  FNegative := not FNegative;
  ShowCards;
end;

procedure TfrmCartoes.chkErrosChange(Sender: TObject);
begin
  crdErros.Visible := chkErros.Checked;
end;

procedure TfrmCartoes.crdNegativosClick(Sender: TObject);
begin
  lblSituacao.Caption := 'Clicou em: ' + (Sender as THyeInfoCard).Caption;
end;

end.
