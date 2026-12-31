unit TestUnits;

{ As units avulsas HyeGrid, HyeDraw e HyeSettings, e DistributeWidths, da HyeUtils. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, ExtCtrls, Graphics, Grids, DBGrids, DB, BufDataset, LazFileUtils,
  testregistry, HyeTestCase, HyeTheme, HyeUtils, HyeGrid, HyeDraw, HyeSettings;

type

  { TTestGridUnit }

  TTestGridUnit = class(THyeTestCase)
  private
    FData: TBufDataset;
    FSource: TDataSource;
    FGrid: TDBGrid;
    FClicks, FResizes: Integer;
    FTotal: Boolean;
    FNegative: TColor;
    procedure TitleClicked(Column: TColumn);
    procedure Resized(Sender: TObject);
    procedure DrawCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn; State: TGridDrawState);
    procedure ClickTitle(AColumn: Integer);
    function Order: string;
    procedure Fill;
    function HasColor(AColor: TColor): Boolean;
  protected
    procedure SetUp; override;
  published
    procedure Compare;
    procedure CompareIsConsistent;
    procedure SortText;
    procedure SortCycle;
    procedure SortTotalsStay;
    procedure SortCompanionField;
    procedure SortNumberAndDate;
    procedure SortWideText;
    procedure SortReload;
    procedure SortReopened;
    procedure SortCleared;
    procedure SortKeepsOnTitleClick;
    procedure SortWithoutData;
    procedure SortRestoresManager;
    procedure SortArrowFollowsTheme;
    procedure SortGridFreed;
    procedure FillDB;
    procedure FillNarrow;
    procedure FillHiddenColumn;
    procedure FillAfterDrag;
    procedure FillNewColumns;
    procedure FillText;
    procedure CellTotalAndNegative;
    procedure CellText;
    procedure CardsByWeight;
  end;

  { TTestDrawUnit }

  TTestDrawUnit = class(THyeTestCase)
  private
    FBmp: TBitmap;
    function Ink(X, Y: Integer): Boolean;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure Shapes;
    procedure ColumnBothWays;
    procedure AreaFades;
    procedure Nothing;
  end;

  { TTestSettingsUnit }

  TTestSettingsUnit = class(THyeTestCase)
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure Values;
    procedure BadFile;
    procedure WindowPlace;
    procedure WindowMaximized;
    procedure WindowBorderless;
    procedure WindowOffScreen;
    procedure WindowFirstTime;
  end;

implementation

type
  TOpenGrid = class(TDBGrid);

{ ---------------------------------------------------------------- Grade }

procedure TTestGridUnit.SetUp;
begin
  inherited SetUp;
  FClicks := 0;
  FResizes := 0;
  FTotal := False;
  FForm.SetBounds(60, 60, 800, 400);
  FData := TBufDataset.Create(FForm);
  FData.FieldDefs.Add('NOME', ftString, 40);
  FData.FieldDefs.Add('VALOR', ftFloat);
  FData.FieldDefs.Add('PERIODO', ftString, 40);
  FData.FieldDefs.Add('PERIODO_ORD', ftDate);
  FData.FieldDefs.Add('TIPO', ftInteger);
  FData.FieldDefs.Add('LARGO', ftWideString, 40);
  FData.CreateDataset;
  FSource := TDataSource.Create(FForm);
  FSource.DataSet := FData;
  FGrid := TDBGrid.Create(FForm);
  FGrid.Parent := FForm;
  FGrid.Align := alClient;
  FGrid.DataSource := FSource;
  Fill;
end;

procedure TTestGridUnit.Fill;

  procedure Row(const AName: string; AValue: Double; const APeriod: string; ADay, AKind: Integer);
  begin
    FData.AppendRecord([AName, AValue, APeriod, EncodeDate(2026, 8, ADay), AKind, UTF8Decode(AName)]);
  end;

begin
  Row('10 · BIA', 5, 'Sem. 03/08', 3, 0);
  Row('2 · ANA', -1, 'Sem. 24/08', 24, 0);
  Row('Total', 4, '', 1, 1);
  Row('9 · élio', 30, 'Sem. 10/08', 10, 0);
  FData.First;
end;

procedure TTestGridUnit.TitleClicked(Column: TColumn);
begin
  Inc(FClicks);
end;

procedure TTestGridUnit.Resized(Sender: TObject);
begin
  Inc(FResizes);
end;

procedure TTestGridUnit.DrawCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
begin
  DrawGridCell(FGrid, Rect, DataCol, Column, State, FTotal and (FData.FieldByName('TIPO').AsInteger > 0));
  if (Column.FieldName = 'VALOR') and (Column.Field.AsFloat < 0) then
    FNegative := FGrid.Canvas.Font.Color;
end;

procedure TTestGridUnit.ClickTitle(AColumn: Integer);
begin
  FGrid.OnTitleClick(FGrid.Columns[AColumn]);
end;

function TTestGridUnit.Order: string;
begin
  Result := '';
  FData.First;
  while not FData.EOF do
  begin
    Result := Result + Copy(FData.FieldByName('NOME').AsString, 1, 2).Trim + ' ';
    FData.Next;
  end;
  Result := Result.Trim;
  FData.First;
end;

function TTestGridUnit.HasColor(AColor: TColor): Boolean;
var
  Bmp: TBitmap;
  X, Y: Integer;
begin
  Result := False;
  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(FGrid.Width, 130);
    Bmp.Canvas.FillRect(0, 0, Bmp.Width, Bmp.Height);
    FGrid.PaintTo(Bmp.Canvas, 0, 0);
    for Y := 0 to Bmp.Height - 1 do
      for X := 0 to Bmp.Width - 1 do
        if Bmp.Canvas.Pixels[X, Y] = ColorToRGB(AColor) then
          Exit(True);
  finally
    Bmp.Free;
  end;
end;

procedure TTestGridUnit.Compare;

  procedure Less(const A, B: string);
  begin
    AssertTrue(A + ' < ' + B, CompareNatural(A, B) < 0);
    AssertTrue(B + ' > ' + A, CompareNatural(B, A) > 0);
  end;

begin
  Less('2 · ANA', '10 · BIA');
  Less('987,10', '1.234,56');
  Less('-5', '3');
  Less('-1.000,00', '-2,00');
  Less('99', 'ABC');
  Less('ana', 'Bia');
  Less('élio', 'fabio');
  Less('Nota 9', 'Nota 10');
  Less('Nota', 'Nota 1');
  Less('', 'a');
  Less('A2B3', 'A2B20');
  AssertEquals('iguais', 0, CompareNatural('Ação 07', 'ação 7'));
  AssertEquals('vazios', 0, CompareNatural('', ''));
  Less('9' + StringOfChar('0', 30) + 'x', '10' + StringOfChar('0', 30) + 'x');
end;

// Uma ordem só existe se a comparação for coerente entre três textos quaisquer.
procedure TTestGridUnit.CompareIsConsistent;
const
  TEXTS: array[0..13] of string = ('', '-', '1', '-1', '1,5', '1.000', '01', 'a', 'A1', 'a01', 'é', '10 x', '9 x', '1-2');
var
  A, B, C: string;
begin
  for A in TEXTS do
    for B in TEXTS do
    begin
      AssertEquals(A + '|' + B, Sign(CompareNatural(A, B)), -Sign(CompareNatural(B, A)));
      for C in TEXTS do
        if (CompareNatural(A, B) <= 0) and (CompareNatural(B, C) <= 0) then
          AssertTrue(A + '|' + B + '|' + C, CompareNatural(A, C) <= 0);
    end;
end;

procedure TTestGridUnit.SortText;
begin
  SortByTitle(FGrid);
  FForm.Show;
  ClickTitle(0);
  AssertEquals('2 9 10 To', Order);
end;

procedure TTestGridUnit.SortCycle;
begin
  SortByTitle(FGrid);
  ClickTitle(0);
  AssertEquals('seta para cima', 0, FGrid.Columns[0].Title.ImageIndex);
  ClickTitle(0);
  AssertEquals('To 10 9 2', Order);
  AssertEquals('seta para baixo', 1, FGrid.Columns[0].Title.ImageIndex);
  ClickTitle(0);
  AssertEquals('10 2 To 9', Order);
  AssertEquals('sem seta', -1, FGrid.Columns[0].Title.ImageIndex);
  ClickTitle(0);
  ClickTitle(1);
  AssertEquals('só uma seta', -1, FGrid.Columns[0].Title.ImageIndex);
  AssertEquals('2 To 10 9', Order);
end;

procedure TTestGridUnit.SortTotalsStay;
begin
  SortByTitle(FGrid, 'ORDEM;TIPO');
  ClickTitle(0);
  AssertEquals('2 9 10 To', Order);
  ClickTitle(0);
  AssertEquals('decrescente, com o total no fim', '10 9 2 To', Order);
  ClickTitle(1);
  AssertEquals('2 10 9 To', Order);
  ClickTitle(1);
  AssertEquals('9 10 2 To', Order);
end;

procedure TTestGridUnit.SortCompanionField;
begin
  SortByTitle(FGrid, 'TIPO');
  ClickTitle(2);
  AssertEquals('pela data', '10 9 2 To', Order);
  AssertEquals(0, FGrid.Columns[2].Title.ImageIndex);
end;

procedure TTestGridUnit.SortNumberAndDate;
begin
  SortByTitle(FGrid);
  ClickTitle(1);
  AssertEquals('2 To 10 9', Order);
  ClickTitle(3);
  AssertEquals('To 10 9 2', Order);
end;

procedure TTestGridUnit.SortWideText;
begin
  SortByTitle(FGrid);
  ClickTitle(5);
  AssertEquals('2 9 10 To', Order);
end;

procedure TTestGridUnit.SortReload;
begin
  SortByTitle(FGrid, 'TIPO');
  ClickTitle(0);
  ClickTitle(0);
  ReleaseSort(FData);
  AssertEquals('original', '10 2 To 9', Order);
  AssertEquals('a seta fica', 1, FGrid.Columns[0].Title.ImageIndex);
  FData.AppendRecord(['50 · ZE', 1, '', EncodeDate(2026, 8, 1), 0, 'x']);
  RestoreSort(FSource);
  AssertEquals('50 10 9 2 To', Order);
end;

// Dataset fechado e refeito: o índice não existe mais, e a primeira ordem já é decrescente.
procedure TTestGridUnit.SortReopened;
begin
  SortByTitle(FGrid, 'TIPO');
  ClickTitle(0);
  ClickTitle(0);
  ReleaseSort(FData);
  FData.Close;
  FData.CreateDataset;
  Fill;
  RestoreSort(FSource);
  AssertEquals('10 9 2 To', Order);
end;

procedure TTestGridUnit.SortCleared;
begin
  SortByTitle(FGrid);
  ClickTitle(0);
  ClearSort(FGrid);
  AssertEquals('10 2 To 9', Order);
  AssertEquals(-1, FGrid.Columns[0].Title.ImageIndex);
  ClickTitle(0);
  AssertEquals('recomeça crescente', '2 9 10 To', Order);
end;

procedure TTestGridUnit.SortKeepsOnTitleClick;
begin
  FGrid.OnTitleClick := @TitleClicked;
  SortByTitle(FGrid);
  SortByTitle(FGrid, 'TIPO');   // chamar de novo só troca os campos fixos
  ClickTitle(0);
  AssertEquals(1, FClicks);
end;

procedure TTestGridUnit.SortWithoutData;
begin
  SortByTitle(FGrid);
  FData.Close;
  FGrid.Columns.Add.FieldName := 'NOME';
  ClickTitle(0);
  ReleaseSort(FData);
  RestoreSort(FSource);
  FGrid.DataSource := nil;
  ClickTitle(0);
  ClearSort(FGrid);
  ReleaseSort(nil);
end;

procedure TTestGridUnit.SortRestoresManager;
begin
  SortByTitle(FGrid);
  ClickTitle(0);
  AssertTrue('a comparação da aplicação volta', AnsiCompareStr('10', '9') < 0);
end;

procedure TTestGridUnit.SortArrowFollowsTheme;
var
  Theme: THyeTheme;
begin
  FForm.Show;
  SortByTitle(FGrid);
  ClickTitle(0);
  Pump(2);
  AssertFalse('antes', HasColor(clFuchsia));
  Theme := THyeTheme.Create(nil);
  try
    with THyeThemeItem(Theme.Themes.Add) do
    begin
      Name := 'Teste';
      Highlight := clFuchsia;
    end;
    Theme.ThemeName := 'Teste';
    Pump(2);
    AssertTrue('a seta na cor do tema', HasColor(clFuchsia));
  finally
    Theme.Free;
  end;
end;

procedure TTestGridUnit.SortGridFreed;
begin
  SortByTitle(FGrid);
  ClickTitle(0);
  FreeAndNil(FGrid);
  RestoreSort(FSource);
  AssertEquals('o dataset fica ordenado', '2 9 10 To', Order);
end;

procedure TTestGridUnit.FillDB;
var
  I, Total: Integer;
begin
  FForm.Show;
  FGrid.Options := FGrid.Options - [dgIndicator];
  for I := 0 to FGrid.Columns.Count - 1 do
    FGrid.Columns[I].Width := 50;
  FGrid.Columns[1].Width := 100;
  FGrid.OnResize := @Resized;
  FillGridWidth(FGrid);
  AssertEquals('ao dobro', 2 * FGrid.Columns[0].Width, FGrid.Columns[1].Width, 1);
  Total := 0;
  for I := 0 to FGrid.Columns.Count - 1 do
    Inc(Total, FGrid.Columns[I].Width);
  AssertTrue(Format('ocupa a largura (%d de %d)', [Total, FGrid.Width]), (Total <= FGrid.Width) and (Total > FGrid.Width - 30));
  AssertEquals(100, OriginalWidth(FGrid.Columns[1]));
  FForm.Width := FForm.Width + 100;
  Pump(3);
  AssertTrue('o OnResize continua', FResizes > 0);
  AssertTrue('refeita', FGrid.Columns[1].Width > 100);
  AssertEquals('a original não muda', 100, OriginalWidth(FGrid.Columns[1]));
end;

procedure TTestGridUnit.FillNarrow;
var
  I: Integer;
begin
  FForm.Show;
  for I := 0 to FGrid.Columns.Count - 1 do
    FGrid.Columns[I].Width := 90;
  FillGridWidth(FGrid);
  AssertTrue(FGrid.Columns[0].Width > 90);
  FForm.Width := 300;
  Pump(3);
  for I := 0 to FGrid.Columns.Count - 1 do
    AssertEquals('volta à original', 90, FGrid.Columns[I].Width);
end;

procedure TTestGridUnit.FillHiddenColumn;
var
  Before: Integer;
begin
  FForm.Show;
  FillGridWidth(FGrid);
  Before := OriginalWidth(FGrid.Columns[1]);
  FGrid.Columns[1].Visible := False;
  FillGridWidth(FGrid);
  FGrid.Columns[1].Visible := True;
  FillGridWidth(FGrid);
  AssertEquals(Before, OriginalWidth(FGrid.Columns[1]), 1);
end;

// A largura escolhida pelo usuário vale nas próximas.
procedure TTestGridUnit.FillAfterDrag;
var
  I, Wide: Integer;
begin
  FForm.Show;
  for I := 0 to FGrid.Columns.Count - 1 do
    FGrid.Columns[I].Width := 50;
  FillGridWidth(FGrid);
  Wide := FGrid.Columns[0].Width;
  FGrid.Columns[0].Width := Wide * 2;
  FForm.Width := FForm.Width + 10;
  Pump(3);
  AssertEquals(100, OriginalWidth(FGrid.Columns[0]), 2);
  AssertTrue(FGrid.Columns[0].Width > FGrid.Columns[1].Width);
end;

procedure TTestGridUnit.FillNewColumns;
begin
  FForm.Show;
  FillGridWidth(FGrid);
  FGrid.Columns.Clear;
  with FGrid.Columns.Add do
  begin
    FieldName := 'NOME';
    Width := 100;
  end;
  FillGridWidth(FGrid);
  AssertTrue('uma coluna só ocupa tudo', FGrid.Columns[0].Width > FGrid.Width - 60);
end;

procedure TTestGridUnit.FillText;
var
  Grid: TStringGrid;
  Wide: Integer;
begin
  FGrid.Visible := False;
  Grid := TStringGrid.Create(FForm);
  Grid.Parent := FForm;
  Grid.Align := alClient;
  Grid.ColCount := 3;
  Grid.ColWidths[0] := 60;
  Grid.ColWidths[1] := 150;
  Grid.ColWidths[2] := 60;
  FForm.Show;
  FillGridWidth(Grid);
  Wide := Grid.ColWidths[1];
  AssertTrue('a mais larga', Wide > 400);
  AssertEquals('as outras ficam', 60, Grid.ColWidths[2]);
  FForm.Width := 200;
  Pump(3);
  AssertEquals('nunca menor que a original', 150, Grid.ColWidths[1]);
  FForm.Width := 800;
  Pump(3);
  AssertEquals('de volta', Wide, Grid.ColWidths[1]);
end;

procedure TTestGridUnit.CellTotalAndNegative;
var
  Theme: THyeTheme;
begin
  FForm.Show;
  FGrid.OnDrawColumnCell := @DrawCell;
  FData.Last;   // a linha escolhida não é a do total nem a do negativo
  Pump(2);
  AssertEquals('negativo, sem tema', clRed, FNegative);
  Theme := THyeTheme.Create(nil);
  try
    FTotal := True;
    with THyeThemeItem(Theme.Themes.Add) do
    begin
      Name := 'Teste';
      Total := clFuchsia;
      Negative := clBlue;
    end;
    Theme.ThemeName := 'Teste';
    AssertTrue('fundo do total', HasColor(clFuchsia));
    AssertEquals('negativo', clBlue, FNegative);
    FTotal := False;
    AssertFalse('sem total', HasColor(clFuchsia));
  finally
    Theme.Free;
  end;
end;

procedure TTestGridUnit.CellText;
var
  Bmp: TBitmap;

  function InkAt(AFrom, ATo: Integer): Boolean;
  var
    X, Y: Integer;
  begin
    Result := False;
    for Y := 0 to Bmp.Height - 1 do
      for X := AFrom to ATo do
        if Bmp.Canvas.Pixels[X, Y] <> clWhite then
          Exit(True);
  end;

begin
  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(200, 24);
    Bmp.Canvas.Brush.Color := clWhite;
    Bmp.Canvas.FillRect(0, 0, 200, 24);
    DrawCellText(Bmp.Canvas, Rect(0, 0, 200, 24), 'abc');
    AssertTrue('à esquerda', InkAt(0, 40) and not InkAt(100, 199));
    Bmp.Canvas.FillRect(0, 0, 200, 24);
    DrawCellText(Bmp.Canvas, Rect(0, 0, 200, 24), 'abc', taRightJustify);
    AssertTrue('à direita', InkAt(160, 199) and not InkAt(0, 100));
    Bmp.Canvas.FillRect(0, 0, 200, 24);
    DrawCellText(Bmp.Canvas, Rect(0, 0, 100, 24), StringOfChar('m', 80));
    AssertFalse('não passa da célula', InkAt(100, 199));
    DrawCellText(Bmp.Canvas, Rect(0, 0, 5, 24), 'abc');   // sem lugar
    PrepareTitle(Bmp.Canvas);
    AssertTrue(fsBold in Bmp.Canvas.Font.Style);
  finally
    Bmp.Free;
  end;
end;

procedure TTestGridUnit.CardsByWeight;
var
  Row: TPanel;
  Cards: array[0..2] of TControl;
  I: Integer;
begin
  Row := TPanel.Create(FForm);
  Row.Parent := FForm;
  Row.BevelOuter := bvNone;
  Row.SetBounds(0, 0, 420, 50);
  for I := 0 to 2 do
  begin
    Cards[I] := TPanel.Create(FForm);
    Cards[I].Align := alLeft;
    Cards[I].Left := I * 500;
    Cards[I].Parent := Row;
  end;
  FForm.Show;
  DistributeWidths(Row, Cards, [2, 1, 1]);
  AssertEquals(200, Cards[0].Width);
  AssertEquals(100, Cards[1].Width);
  AssertEquals('até a borda', 420, Cards[2].Left + Cards[2].Width);
  AssertEquals('folga', 10, Cards[1].Left - Cards[0].Left - Cards[0].Width);
  Cards[2].Visible := False;
  DistributeWidths(Row, Cards, [2, 1, 1]);
  AssertEquals('sem o escondido', 420, Cards[1].Left + Cards[1].Width);
  Row.Width := 3;
  DistributeWidths(Row, Cards, [2, 1, 1]);
  DistributeWidths(Row, [], []);
end;

{ ---------------------------------------------------------------- Desenho }

function PointF(X, Y: Single): TPointF;
begin
  Result.X := X;
  Result.Y := Y;
end;

procedure TTestDrawUnit.SetUp;
begin
  inherited SetUp;
  FBmp := TBitmap.Create;
  FBmp.PixelFormat := pf32bit;
  FBmp.SetSize(100, 100);
  FBmp.Canvas.Brush.Color := clWhite;
  FBmp.Canvas.FillRect(0, 0, 100, 100);
end;

procedure TTestDrawUnit.TearDown;
begin
  FreeAndNil(FBmp);
  inherited TearDown;
end;

function TTestDrawUnit.Ink(X, Y: Integer): Boolean;
begin
  Result := FBmp.Canvas.Pixels[X, Y] <> clWhite;
end;

procedure TTestDrawUnit.Shapes;
var
  Draw: THyeDraw;
begin
  Draw := THyeDraw.Create(FBmp.Canvas);
  try
    Draw.Card(Rect(0, 0, 40, 40), 8, clRed, clNone);
    Draw.Bar(50, 0, 40, 10, clBlue);
    Draw.Line(0, 60, 40, 60, clBlack, 3);
    Draw.Polyline([PointF(50, 60), PointF(70, 40), PointF(90, 60)], clBlack, 3);
    Draw.Dot(20, 85, 6, clGreen, clYellow);
  finally
    Draw.Free;
  end;
  AssertEquals('cartão', clRed, FBmp.Canvas.Pixels[20, 20]);
  AssertFalse('canto', Ink(0, 0));
  AssertEquals('barra', clBlue, FBmp.Canvas.Pixels[70, 5]);
  AssertFalse('ponta da barra', Ink(50, 0));
  AssertTrue('linha', Ink(20, 60));
  AssertTrue('linha quebrada', Ink(70, 41));
  AssertEquals('ponto', clGreen, FBmp.Canvas.Pixels[20, 85]);
  AssertTrue('anel', Ink(13, 85));
end;

procedure TTestDrawUnit.ColumnBothWays;
var
  Draw: THyeDraw;
begin
  Draw := THyeDraw.Create(FBmp.Canvas);
  try
    Draw.Column(10, 50, 20, 20, clBlue);
    Draw.Column(60, 50, 80, 20, clRed);
  finally
    Draw.Free;
  end;
  AssertEquals('para cima', clBlue, FBmp.Canvas.Pixels[20, 35]);
  AssertTrue('base reta', Ink(11, 48));
  AssertTrue('ponta redonda', FBmp.Canvas.Pixels[10, 20] <> clBlue);
  AssertEquals('para baixo', clRed, FBmp.Canvas.Pixels[70, 65]);
  AssertTrue('ponta redonda embaixo', FBmp.Canvas.Pixels[60, 79] <> clRed);
end;

procedure TTestDrawUnit.AreaFades;
var
  Draw: THyeDraw;
begin
  Draw := THyeDraw.Create(FBmp.Canvas);
  try
    Draw.Area([PointF(10, 20), PointF(90, 20)], 90, clBlack);
  finally
    Draw.Free;
  end;
  AssertTrue('mais forte perto da linha', Red(FBmp.Canvas.Pixels[50, 25]) < Red(FBmp.Canvas.Pixels[50, 80]));
  AssertFalse('fora', Ink(50, 10));
end;

// Medidas sem sentido não desenham nem dão erro.
procedure TTestDrawUnit.Nothing;
var
  Draw: THyeDraw;
  I: Integer;
begin
  Draw := THyeDraw.Create(FBmp.Canvas);
  try
    Draw.Card(Rect(0, 0, 1, 1), 8, clRed, clBlack);
    Draw.Card(Rect(50, 50, 20, 20), 8, clRed, clBlack);
    Draw.Bar(0, 0, 0, 10, clBlue);
    Draw.Column(10, 50, 50, 20, clBlue);
    Draw.Polyline([], clBlack);
    Draw.Area([PointF(1, 1)], 5, clBlack);
    Draw.Area([PointF(1, 5), PointF(9, 5)], 5, clBlack);
    Draw.Dot(5, 5, 0, clBlack);
  finally
    Draw.Free;
  end;
  for I := 0 to 99 do
    AssertFalse(IntToStr(I), Ink(I, I));
end;

{ ---------------------------------------------------------------- Preferências }

procedure TTestSettingsUnit.SetUp;
begin
  inherited SetUp;
  HyeSettingsFile := AppendPathDelim(GetTempDir(False)) + 'hyetests-' + IntToStr(GetProcessID) + '.ini';
  DeleteFile(HyeSettingsFile);
end;

procedure TTestSettingsUnit.TearDown;
begin
  DeleteFile(HyeSettingsFile);
  HyeSettingsFile := '';
  inherited TearDown;
end;

procedure TTestSettingsUnit.Values;
begin
  AssertEquals('padrão', 7, ReadSetting('Tela', 'Tema', 7));
  WriteSetting('Tela', 'Tema', 2);
  AssertEquals(2, ReadSetting('Tela', 'Tema', 7));
  AssertEquals('fora do limite', 0, ReadSetting('Tela', 'Tema', 0, 0, 1));
  WriteSetting('Tela', 'Nome', 'Ação');
  AssertEquals('Ação', ReadSetting('Tela', 'Nome', ''));
  WriteSetting('Tela', 'Tema', 'abc');
  AssertEquals('não é número', 7, ReadSetting('Tela', 'Tema', 7));
end;

procedure TTestSettingsUnit.BadFile;
begin
  HyeSettingsFile := 'Z:\nao\existe\<x>.ini';
  AssertEquals(3, ReadSetting('A', 'B', 3));
  WriteSetting('A', 'B', 4);
  RestoreWindow(FForm);
  SaveWindow(FForm);
end;

procedure TTestSettingsUnit.WindowPlace;
var
  Other: TForm;
begin
  FForm.SetBounds(120, 90, 700, 420);
  FForm.Show;
  Pump;
  SaveWindow(FForm);
  Other := NewForm;
  try
    AssertFalse(RestoreWindow(Other, True));
    AssertEquals(120, Other.Left);
    AssertEquals(90, Other.Top);
    AssertEquals(700, Other.Width);
    AssertEquals(420, Other.Height);
  finally
    Other.Free;
  end;
end;

procedure TTestSettingsUnit.WindowMaximized;
var
  Other: TForm;
  Normal: TRect;
begin
  FForm.SetBounds(120, 90, 700, 420);
  FForm.Show;
  Pump;
  FForm.WindowState := wsMaximized;
  Pump;
  SaveWindow(FForm);
  Other := NewForm;
  try
    AssertTrue(RestoreWindow(Other, Normal));
    AssertEquals('o lugar normal', 700, Normal.Width);
    AssertEquals(120, Normal.Left);
    Other.Show;
    Pump;
    AssertTrue(Other.WindowState = wsMaximized);
  finally
    Other.Free;
  end;
end;

procedure TTestSettingsUnit.WindowBorderless;
var
  Other: TForm;
  Normal: TRect;
begin
  SaveWindow(Rect(100, 80, 900, 600), True);
  Other := NewForm(bsNone);
  try
    AssertTrue(RestoreWindow(Other, Normal));
    AssertEquals(800, Normal.Width);
    AssertTrue('na área de trabalho', Other.BoundsRect = Screen.MonitorFromRect(Normal).WorkareaRect);
  finally
    Other.Free;
  end;
end;

procedure TTestSettingsUnit.WindowOffScreen;
begin
  SaveWindow(Rect(30000, 80, 30800, 600), False);
  RestoreWindow(FForm);
  AssertTrue(FForm.Left < 20000);
  AssertEquals('com o tamanho do form', 600, FForm.Width);
  SaveWindow(Rect(200, -2000, 900, -1400), False);
  RestoreWindow(FForm);
  AssertTrue('título fora da tela', FForm.Top >= -100);
end;

procedure TTestSettingsUnit.WindowFirstTime;
begin
  AssertFalse(RestoreWindow(FForm));
  AssertEquals('no centro', (Screen.PrimaryMonitor.WorkareaRect.Left + Screen.PrimaryMonitor.WorkareaRect.Right) div 2,
    FForm.Left + FForm.Width div 2, 2);
  AssertTrue('a primeira vez', RestoreWindow(FForm, True));
end;

initialization
  RegisterTests([TTestGridUnit, TTestDrawUnit, TTestSettingsUnit]);

end.
