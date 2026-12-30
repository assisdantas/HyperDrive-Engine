unit UPesquisa;

{ Demonstração do THyeSearchEdit, com uma lista no lugar da consulta. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LazUTF8, Forms, Controls, StdCtrls, HyeSearchEdit;

type

  { TfrmPesquisa }

  TfrmPesquisa = class(TForm)
    HyeSearchEdit1: THyeSearchEdit;
    lblAjuda: TLabel;
    lblSituacao: TLabel;
    lstResultado: TListBox;
    procedure FormCreate(Sender: TObject);
    procedure HyeSearchEdit1Search(Sender: TObject; const ATerm: string);
  private
    FCount: Integer;
  end;

var
  frmPesquisa: TfrmPesquisa;

implementation

{$R *.lfm}

const
  PRODUTOS: array[0..11] of string = ('Açúcar cristal 1 kg', 'Arroz branco 5 kg', 'Arroz integral 1 kg',
    'Café torrado 500 g', 'Café solúvel 100 g', 'Farinha de trigo 1 kg', 'Feijão carioca 1 kg',
    'Feijão preto 1 kg', 'Leite integral 1 l', 'Macarrão espaguete 500 g', 'Óleo de soja 900 ml',
    'Sal refinado 1 kg');

procedure TfrmPesquisa.FormCreate(Sender: TObject);
begin
  HyeSearchEdit1.SearchNow;
end;

procedure TfrmPesquisa.HyeSearchEdit1Search(Sender: TObject; const ATerm: string);
var
  Produto: string;
begin
  Inc(FCount);
  lstResultado.Items.BeginUpdate;
  try
    lstResultado.Clear;
    for Produto in PRODUTOS do
      if (ATerm = '') or (Pos(UTF8LowerCase(ATerm), UTF8LowerCase(Produto)) > 0) then
        lstResultado.Items.Add(Produto);
  finally
    lstResultado.Items.EndUpdate;
  end;
  lblSituacao.Caption := Format('Pesquisas feitas: %d. Encontrados: %d.', [FCount, lstResultado.Count]);
end;

end.
