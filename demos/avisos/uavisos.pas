unit UAvisos;

{ Demonstração do THyeNotification. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, HyeNotification;

type

  { TfrmAvisos }

  TfrmAvisos = class(TForm)
    btnAlerta: TButton;
    btnErro: TButton;
    btnFechar: TButton;
    btnInformacao: TButton;
    btnSucesso: TButton;
    HyeNotification1: THyeNotification;
    lblAjuda: TLabel;
    memTexto: TMemo;
    procedure btnAlertaClick(Sender: TObject);
    procedure btnErroClick(Sender: TObject);
    procedure btnFecharClick(Sender: TObject);
    procedure btnInformacaoClick(Sender: TObject);
    procedure btnSucessoClick(Sender: TObject);
  private
    FCount: Integer;
  end;

var
  frmAvisos: TfrmAvisos;

implementation

{$R *.lfm}

procedure TfrmAvisos.btnSucessoClick(Sender: TObject);
begin
  Inc(FCount);
  HyeNotification1.Show(Format('Pedido %d gravado.', [FCount]), nkSuccess);
end;

procedure TfrmAvisos.btnInformacaoClick(Sender: TObject);
begin
  HyeNotification1.Show('Consulta atualizada: 42 registros.');
end;

procedure TfrmAvisos.btnAlertaClick(Sender: TObject);
begin
  HyeNotification1.Show('3 itens estão com o preço abaixo da tabela. Confira antes de fechar o pedido.', nkWarning);
end;

procedure TfrmAvisos.btnErroClick(Sender: TObject);
begin
  HyeNotification1.Show('Não foi possível enviar o e-mail do pedido.', nkError);
end;

procedure TfrmAvisos.btnFecharClick(Sender: TObject);
begin
  HyeNotification1.Clear;
end;

end.
