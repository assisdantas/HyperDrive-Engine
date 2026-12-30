unit UCompleta;

{ Consulta com os dois componentes e a unit HyeUtils. Os pedidos são inventados e ficam na
  memória: não precisa de banco. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DB, BufDataset, Forms, Controls, StdCtrls, DBGrids, DateTimePicker,
  HyePanelTitle, HyePeriodButton, HyeUtils;

type

  { TfrmCompleta }

  TfrmCompleta = class(TForm)
    btnPeriodo: THyePeriodButton;
    btnPesquisar: TButton;
    dsPedidos: TDataSource;
    dtpFim: TDateTimePicker;
    dtpInicio: TDateTimePicker;
    grdPedidos: TDBGrid;
    HyePanelTitle1: THyePanelTitle;
    lblPeriodo: TLabel;
    lblTotal: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure grdPedidosTitleClick(Column: TColumn);
    procedure PeriodSelected(Sender: TObject; PeriodType: TPeriodType; StartDate, EndDate: TDate);
    procedure Search(Sender: TObject);
  private
    FOrders: TBufDataset;
    procedure CreateOrders;
    procedure FilterOrder(DataSet: TDataSet; var Accept: Boolean);
  end;

var
  frmCompleta: TfrmCompleta;

implementation

{$R *.lfm}

procedure TfrmCompleta.FormCreate(Sender: TObject);
begin
  CreateOrders;
  btnPeriodo.ApplyPeriod(ptUltimos30Dias);   // dispara OnPeriodSelected, que pesquisa
end;

// Um pedido por dia nos últimos 400 dias, com hora.
procedure TfrmCompleta.CreateOrders;
const
  CUSTOMERS: array[0..3] of string = ('Mercado Central', 'Padaria Aurora', 'Bar da Esquina', 'Loja Horizonte');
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
  Accept := (btnPeriodo.StartDate = 0) or (Moment >= btnPeriodo.StartDate);
  if btnPeriodo.EndDate <> 0 then
    Accept := Accept and (Moment < btnPeriodo.EndDate + 1);
end;

procedure TfrmCompleta.PeriodSelected(Sender: TObject; PeriodType: TPeriodType; StartDate, EndDate: TDate);
begin
  Search(Sender);
end;

procedure TfrmCompleta.Search(Sender: TObject);
begin
  FOrders.Filtered := False;
  FOrders.Filtered := True;
  FOrders.First;
  lblTotal.Caption := 'Total: R$ ' + FormatFloat(',0.00', CalculateGrandTotal(FOrders, 'VALOR'));
end;

procedure TfrmCompleta.grdPedidosTitleClick(Column: TColumn);
begin
  FOrders.IndexFieldNames := Column.FieldName;
  ReOrderField(grdPedidos, Column.FieldName, 'ASC');
end;

end.
