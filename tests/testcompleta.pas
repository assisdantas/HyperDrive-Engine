unit TestCompleta;

{ A demonstração completa como aplicação: todos os componentes no mesmo form, com a borda original
  removida, filtrando os mesmos dados. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Clipbrd, Windows, testregistry, HyeTestCase, HyePeriodButton, HyeNotification,
  UCompleta;

type

  { TTestCompleta }

  TTestCompleta = class(THyeTestCase)
  private
    FScreen: TfrmCompleta;
    procedure Wait(AMilliseconds: Integer);
    procedure TypeIn(AControl: TWinControl; const AText: string);
    function Orders: Integer;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure OpensFiltered;
    procedure PeriodFilters;
    procedure ClearedPeriodShowsAll;
    procedure SearchFilters;
    procedure NumberFilters;
    procedure MinimumFilters;
    procedure FiltersCombine;
    procedure NothingFound;
    procedure LargestCardGoesToOrder;
    procedure RefreshWaitsAndNotifies;
    procedure NotificationOverGrid;
    procedure CardsFollowMaximize;
    procedure CloseWhileSearching;
  end;

implementation

procedure TTestCompleta.SetUp;
begin
  inherited SetUp;
  FScreen := TfrmCompleta.Create(nil);
  FScreen.Show;
  Pump(3);
end;

procedure TTestCompleta.TearDown;
begin
  FreeAndNil(FScreen);
  inherited TearDown;
end;

procedure TTestCompleta.Wait(AMilliseconds: Integer);
var
  Limit: QWord;
begin
  Limit := GetTickCount64 + QWord(AMilliseconds);
  while GetTickCount64 < Limit do
  begin
    Application.ProcessMessages;
    Sleep(5);
  end;
end;

procedure TTestCompleta.TypeIn(AControl: TWinControl; const AText: string);
var
  C: WideChar;
begin
  for C in UTF8Decode(AText) do
    SendMessageW(AControl.Handle, WM_CHAR, Ord(C), 1);
end;

function TTestCompleta.Orders: Integer;
begin
  Result := StrToInt(FScreen.crdPedidos.Value);
end;

procedure TTestCompleta.OpensFiltered;
begin
  AssertTrue(FScreen.drePeriodo.StartDate <> 0);
  AssertEquals(Trunc(FScreen.drePeriodo.EndDate - FScreen.drePeriodo.StartDate) + 1, Orders);
end;

procedure TTestCompleta.PeriodFilters;
begin
  FScreen.drePeriodo.ApplyPeriod(ptHoje);
  AssertEquals(1, Orders);
end;

procedure TTestCompleta.ClearedPeriodShowsAll;
begin
  FScreen.drePeriodo.Clear;
  AssertEquals(400, Orders);
end;

procedure TTestCompleta.SearchFilters;
begin
  FScreen.drePeriodo.Clear;
  FScreen.edtCliente.SetFocus;
  TypeIn(FScreen.edtCliente.Edit, 'SÃO');
  AssertEquals('ainda esperando', 400, Orders);
  Wait(700);
  AssertEquals('sem diferenciar maiúscula, com acento', 100, Orders);
end;

procedure TTestCompleta.NumberFilters;
begin
  FScreen.drePeriodo.Clear;
  FScreen.edtPedido.SetFocus;
  TypeIn(FScreen.edtPedido, '1399');
  FScreen.edtMinimo.SetFocus;
  AssertEquals(1, Orders);
  AssertTrue(Pos('1399', FScreen.crdMaior.Detail) > 0);
end;

procedure TTestCompleta.MinimumFilters;
var
  All: Integer;
begin
  All := Orders;
  FScreen.edtMinimo.Value := 500;
  FScreen.FilterChange(nil);
  AssertTrue((Orders > 0) and (Orders < All));
end;

procedure TTestCompleta.FiltersCombine;
begin
  FScreen.drePeriodo.Clear;
  FScreen.edtCliente.Text := 'mercado';
  FScreen.edtCliente.SearchNow;
  AssertEquals(100, Orders);
  FScreen.edtPedido.Value := 1001;   // da padaria
  FScreen.FilterChange(nil);
  AssertEquals(0, Orders);
end;

procedure TTestCompleta.NothingFound;
begin
  FScreen.edtCliente.Text := 'xyz';
  FScreen.edtCliente.SearchNow;
  AssertEquals('0', FScreen.crdPedidos.Value);
  AssertEquals('traço', '', FScreen.crdMaior.Value);
  FScreen.crdMaiorClick(nil);
  FScreen.btnCopiar.Click;
  AssertEquals('avisa', 1, FScreen.HyeNotification1.Count);
end;

procedure TTestCompleta.LargestCardGoesToOrder;
begin
  FScreen.crdMaior.OnClick(FScreen.crdMaior);
  AssertTrue(Pos('Pedido ' + FScreen.dsPedidos.DataSet.FieldByName('NUMPED').AsString + ',',
    FScreen.crdMaior.Detail) = 1);
end;

procedure TTestCompleta.RefreshWaitsAndNotifies;
begin
  FScreen.btnAtualizar.Click;
  AssertFalse('a espera acabou', FScreen.HyeLoadingPanel1.Waiting);
  AssertTrue('a janela voltou', IsWindowEnabled(FScreen.Handle));
  AssertEquals(1, FScreen.HyeNotification1.Count);
end;

// O form de borda tem a barra removida: o aviso precisa ficar dentro da área visível.
procedure TTestCompleta.NotificationOverGrid;
var
  I: Integer;
  Box: TControl;
begin
  FScreen.HyeNotification1.Show('a', nkError);
  Box := nil;
  for I := 0 to FScreen.ControlCount - 1 do
    if FScreen.Controls[I].Owner is THyeNotification then
      Box := FScreen.Controls[I];
  AssertNotNull(Box);
  AssertTrue(Box.BoundsRect.Bottom <= FScreen.ClientHeight);
  AssertTrue(Box.BoundsRect.Right <= FScreen.ClientWidth);
  AssertTrue('por cima da grade', GetWindow(TWinControl(Box).Handle, GW_HWNDPREV) = 0);
end;

procedure TTestCompleta.CardsFollowMaximize;
var
  Before: Integer;
begin
  Before := FScreen.crdMaior.Width;
  FScreen.HyePanelTitle1.ToggleMaximize;
  Pump;
  AssertTrue(FScreen.crdMaior.Width > Before);
  AssertTrue('dentro do painel', FScreen.crdMaior.BoundsRect.Right <= FScreen.pnlCartoes.ClientWidth);
  FScreen.HyePanelTitle1.ToggleMaximize;
  Pump;
  AssertEquals(Before, FScreen.crdMaior.Width);
end;

procedure TTestCompleta.CloseWhileSearching;
begin
  FScreen.edtCliente.SetFocus;
  TypeIn(FScreen.edtCliente.Edit, 'bar');
  FScreen.HyeNotification1.Show('a');
  FreeAndNil(FScreen);
  Wait(700);
end;

initialization
  RegisterTest(TTestCompleta);
end.
