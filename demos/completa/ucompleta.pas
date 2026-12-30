unit UCompleta;

{ Consulta de pedidos com todos os componentes e a unit HyeUtils. Os pedidos são inventados e ficam
  na memória: não precisa de banco. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LazUTF8, Clipbrd, DB, BufDataset, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, DBGrids, HyePanelTitle, HyePeriodButton, HyeDateRangeEdit, HyeSearchEdit, HyeNumberEdit, HyeInfoCard,
  HyeLoadingPanel, HyeNotification, HyeUtils;

type

  { TfrmCompleta }

  TfrmCompleta = class(TForm)
    btnAtualizar: TButton;
    btnCopiar: TButton;
    crdMaior: THyeInfoCard;
    crdPedidos: THyeInfoCard;
    crdTotal: THyeInfoCard;
    drePeriodo: THyeDateRangeEdit;
    dsPedidos: TDataSource;
    edtCliente: THyeSearchEdit;
    edtMinimo: THyeCurrencyEdit;
    edtPedido: THyeNumberEdit;
    grdPedidos: TDBGrid;
    HyeLoadingPanel1: THyeLoadingPanel;
    HyeNotification1: THyeNotification;
    HyePanelTitle1: THyePanelTitle;
    lblCliente: TLabel;
    lblMinimo: TLabel;
    lblPedido: TLabel;
    lblPeriodo: TLabel;
    pnlCartoes: TPanel;
    procedure btnAtualizarClick(Sender: TObject);
    procedure btnCopiarClick(Sender: TObject);
    procedure crdMaiorClick(Sender: TObject);
    procedure edtClienteSearch(Sender: TObject; const ATerm: string);
    procedure FilterChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure grdPedidosTitleClick(Column: TColumn);
  private
    FOrders: TBufDataset;
    FTerm: string;
    FLargest: Integer;      // número do pedido de maior valor
    procedure CreateOrders;
    procedure FilterOrder(DataSet: TDataSet; var Accept: Boolean);
    procedure ShowOrders;
    procedure ShowCards;
  end;

var
  frmCompleta: TfrmCompleta;

implementation

{$R *.lfm}

procedure TfrmCompleta.FormCreate(Sender: TObject);
begin
  CreateOrders;
  drePeriodo.ApplyPeriod(ptUltimos30Dias);   // dispara OnChange, que filtra
end;

// Um pedido por dia nos últimos 400 dias, com hora.
procedure TfrmCompleta.CreateOrders;
const
  CUSTOMERS: array[0..3] of string = ('Mercado Central', 'Padaria São João', 'Bar da Esquina', 'Loja Horizonte');
var
  I: Integer;
begin
  FOrders := TBufDataset.Create(Self);
  FOrders.FieldDefs.Add('NUMPED', ftInteger);
  FOrders.FieldDefs.Add('DATA', ftDateTime);
  FOrders.FieldDefs.Add('CLIENTE', ftString, 60);
  FOrders.FieldDefs.Add('VALOR', ftFloat);
  FOrders.CreateDataset;
  for I := 0 to 399 do
    FOrders.AppendRecord([1000 + I, Date - 399 + I + EncodeTime(8 + I mod 10, I mod 60, 0, 0),
      CUSTOMERS[I mod 4], 50 + (I * 37) mod 900 + 0.5]);
  TFloatField(FOrders.FieldByName('VALOR')).DisplayFormat := ',0.00';
  FOrders.OnFilterRecord := @FilterOrder;
  dsPedidos.DataSet := FOrders;
end;

// Campo vazio (0) não limita. O fim compara com o dia seguinte, porque DATA tem hora.
procedure TfrmCompleta.FilterOrder(DataSet: TDataSet; var Accept: Boolean);
var
  Moment: TDateTime;
begin
  Moment := DataSet.FieldByName('DATA').AsDateTime;
  Accept := (drePeriodo.StartDate = 0) or (Moment >= drePeriodo.StartDate);
  if drePeriodo.EndDate <> 0 then
    Accept := Accept and (Moment < drePeriodo.EndDate + 1);
  if edtPedido.AsInteger > 0 then
    Accept := Accept and (DataSet.FieldByName('NUMPED').AsInteger = edtPedido.AsInteger);
  Accept := Accept and (DataSet.FieldByName('VALOR').AsCurrency >= edtMinimo.Value);
  if FTerm <> '' then
    Accept := Accept and (Pos(FTerm, UTF8LowerCase(DataSet.FieldByName('CLIENTE').AsString)) > 0);
end;

procedure TfrmCompleta.ShowOrders;
begin
  if FOrders = nil then
    Exit;
  FOrders.Filtered := False;
  FOrders.Filtered := True;
  FOrders.First;
  ShowCards;
end;

procedure TfrmCompleta.ShowCards;
var
  Count: Integer;
  Largest: Currency;
  Customer: string;
begin
  Count := 0;
  Largest := 0;
  Customer := '';
  FLargest := 0;
  FOrders.DisableControls;
  try
    while not FOrders.EOF do
    begin
      Inc(Count);
      if FOrders.FieldByName('VALOR').AsCurrency > Largest then
      begin
        Largest := FOrders.FieldByName('VALOR').AsCurrency;
        FLargest := FOrders.FieldByName('NUMPED').AsInteger;
        Customer := FOrders.FieldByName('CLIENTE').AsString;
      end;
      FOrders.Next;
    end;
    FOrders.First;
  finally
    FOrders.EnableControls;
  end;
  crdPedidos.Value := IntToStr(Count);
  crdTotal.Value := 'R$ ' + FormatFloat(',0.00', CalculateGrandTotal(FOrders, 'VALOR'));
  if Count = 0 then
  begin
    crdMaior.Value := '';     // aparece um traço
    crdMaior.Detail := '';
  end
  else
  begin
    crdMaior.Value := 'R$ ' + FormatCurr(',0.00', Largest);
    crdMaior.Detail := Format('Pedido %d, %s', [FLargest, Customer]);
  end;
end;

procedure TfrmCompleta.FilterChange(Sender: TObject);
begin
  ShowOrders;
end;

procedure TfrmCompleta.edtClienteSearch(Sender: TObject; const ATerm: string);
begin
  FTerm := UTF8LowerCase(ATerm);
  ShowOrders;
end;

procedure TfrmCompleta.crdMaiorClick(Sender: TObject);
begin
  if FLargest > 0 then
    FOrders.Locate('NUMPED', FLargest, []);
end;

// O Sleep faz o papel da consulta ao banco: a aplicação fica parada, e o anel continua girando.
procedure TfrmCompleta.btnAtualizarClick(Sender: TObject);
begin
  try
    drePeriodo.CheckRange;
  except
    on E: EHyeDateRange do
    begin
      MessageDlg(E.Message, mtWarning, [mbOK], 0);
      Exit;
    end;
  end;
  HyeLoadingPanel1.BeginWait('Consultando pedidos...');
  try
    Sleep(1500);
    ShowOrders;
  finally
    HyeLoadingPanel1.EndWait;
  end;
  HyeNotification1.Show(Format('Consulta atualizada: %s pedidos.', [crdPedidos.Value]));
end;

// Os pedidos filtrados, prontos para colar numa planilha.
procedure TfrmCompleta.btnCopiarClick(Sender: TObject);
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    FOrders.DisableControls;
    try
      FOrders.First;
      while not FOrders.EOF do
      begin
        Lines.Add(FOrders.FieldByName('NUMPED').AsString + #9 + FOrders.FieldByName('DATA').AsString + #9
          + FOrders.FieldByName('CLIENTE').AsString + #9 + FOrders.FieldByName('VALOR').DisplayText);
        FOrders.Next;
      end;
      FOrders.First;
    finally
      FOrders.EnableControls;
    end;
    if Lines.Count = 0 then
    begin
      HyeNotification1.Show('Nenhum pedido para copiar.', nkWarning);
      Exit;
    end;
    Clipboard.AsText := Lines.Text;
    HyeNotification1.Show(Format('%d pedidos copiados.', [Lines.Count]), nkSuccess);
  finally
    Lines.Free;
  end;
end;

procedure TfrmCompleta.grdPedidosTitleClick(Column: TColumn);
begin
  FOrders.IndexFieldNames := Column.FieldName;
  ReOrderField(grdPedidos, Column.FieldName, 'ASC');
end;

end.
