unit UValores;

{ Demonstração do THyeCurrencyEdit e do THyeNumberEdit: total de um item de pedido. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, HyeNumberEdit;

type

  { TfrmValores }

  TfrmValores = class(TForm)
    btnLimpar: TButton;
    HyeCurrencyPreco: THyeCurrencyEdit;
    HyeCurrencyTotal: THyeCurrencyEdit;
    HyeNumberCodigo: THyeNumberEdit;
    HyeNumberDesconto: THyeNumberEdit;
    HyeNumberQuantidade: THyeNumberEdit;
    lblAjuda: TLabel;
    lblCodigo: TLabel;
    lblDesconto: TLabel;
    lblPreco: TLabel;
    lblQuantidade: TLabel;
    lblSituacao: TLabel;
    lblTotal: TLabel;
    procedure btnLimparClick(Sender: TObject);
    procedure CampoChange(Sender: TObject);
  end;

var
  frmValores: TfrmValores;

implementation

{$R *.lfm}

// Value pode ser lido enquanto o usuário digita. Campo vazio vale 0.
procedure TfrmValores.CampoChange(Sender: TObject);
begin
  HyeCurrencyTotal.Value := HyeNumberQuantidade.Value * HyeCurrencyPreco.Value
    * (100 - HyeNumberDesconto.Value) / 100;
  if HyeNumberCodigo.ValueEmpty then
    lblSituacao.Caption := 'Informe o código do produto.'
  else
    lblSituacao.Caption := Format('Produto %d', [HyeNumberCodigo.AsInteger]);
end;

procedure TfrmValores.btnLimparClick(Sender: TObject);
begin
  HyeNumberCodigo.Clear;
  HyeNumberQuantidade.Clear;
  HyeCurrencyPreco.Value := 0;
  HyeNumberDesconto.Clear;
  HyeNumberCodigo.SetFocus;
end;

end.
