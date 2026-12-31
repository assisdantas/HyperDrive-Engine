unit HyeGrid;

{ Grades: ordenar pelo título, colunas na largura da grade, linha de total e valor negativo.

  A ordenação reorganiza o que já está na memória (TBufDataset, TSQLQuery), sem consultar o banco. Por isso
  o que percorre o dataset, como exportar e imprimir, sai na ordem da tela.

  Com um THyeTheme na aplicação, as cores são as dele. A unit não depende do pacote do tema.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Forms, Controls, Graphics, Grids, DBGrids, DB, BufDataset, LCLIntf, LCLType;

type
  { O tema da aplicação, do pacote hyeapptheme, sem depender dele. A mesma declaração está na unit
    HyeTheme: mudar um campo exige mudar lá. Colors: TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;
    Count: Integer;
    Colors, OldColors: PColor;
  end;

const
  // Se o dataset tem o campo <coluna>_ORD, a coluna é ordenada por ele, e não pelo texto que aparece.
  SORT_FIELD_SUFFIX = '_ORD';

{ Liga o clique no título: crescente, decrescente e, no terceiro, a ordem original. O OnTitleClick que a
  grade já tinha continua valendo e roda depois.

  AFixedFields: campos que vêm antes na ordem, sempre crescentes, para as linhas de total ficarem no
  lugar. Vale o primeiro da lista que existir no dataset ('ORDEM;TIPO_LINHA'). }
procedure SortByTitle(AGrid: TDBGrid; const AFixedFields: string = '');
// Volta à ordem original e apaga a seta.
procedure ClearSort(AGrid: TDBGrid);
// Antes de recarregar: o dataset volta à ordem original, e a grade lembra a escolha.
procedure ReleaseSort(ADataSet: TDataSet);
// Depois de recarregar, ou de refazer as colunas: ordena de novo as grades ligadas a ASource.
procedure RestoreSort(ASource: TDataSource);
// O mouse está no título? Para o duplo clique ali não valer como duplo clique na linha.
function MouseOnTitle(AGrid: TDBGrid): Boolean;

{ As colunas passam a ocupar a largura da grade, e de novo a cada mudança de tamanho. Só alarga: sem
  espaço, valem as larguras originais, com a barra de rolagem.

  TDBGrid: a sobra é repartida na proporção das larguras originais. TStringGrid: vai toda para AColumn, ou
  para a mais larga, se AColumn = -1. }
procedure FillGridWidth(AGrid: TCustomGrid; AColumn: Integer = -1);
// A largura da coluna antes de FillGridWidth, para exportar e imprimir.
function OriginalWidth(AColumn: TColumn): Integer;

{ Para o OnDrawColumnCell: negativo em vermelho e, com ATotal, a linha em negrito com o fundo de total. }
procedure DrawGridCell(AGrid: TDBGrid; const ARect: TRect; ADataCol: Integer; AColumn: TColumn;
  AState: TGridDrawState; ATotal: Boolean);
// Para o OnDrawCell: texto numa linha, no meio da altura, com reticências se não couber.
procedure DrawCellText(ACanvas: TCanvas; const ARect: TRect; const AText: string;
  AAlignment: TAlignment = taLeftJustify);
// Para o OnDrawCell: deixa o Canvas com as cores do título.
procedure PrepareTitle(ACanvas: TCanvas);

{ A comparação de texto da ordenação: '2 · ANA' antes de '10 · BIA' e '987,10' antes de '1.234,56'. O ponto
  é sempre separador de milhar, e a vírgula, decimal. Número vem antes de texto. }
function CompareNatural(const A, B: string): Integer;

implementation

const
  CUSTOM_INDEX = 'CUSTOM_ORDER';   // o índice que IndexFieldNames cria (bufdataset.pas)
  // Posições em THyeThemeColor.
  THEME_TEXT = 4;
  THEME_SOFT_TEXT = 5;
  THEME_HEADER = 6;
  THEME_SELECTION = 7;
  THEME_TOTAL = 8;
  THEME_NEGATIVE = 12;
  THEME_HIGHLIGHT = 13;
  // Medidas a 96 DPI.
  ARROW_SIZE = 10;
  CELL_MARGIN = 6;

type

  { TGridSort: a escolha feita numa grade. É dela e some com ela. }

  TGridSort = class(TComponent)
  private
    FField: string;             // vazio: ordem original
    FDescending: Boolean;
    FFixedFields: string;
    FArrows: TImageList;
    FOnTitleClick: TDBGridClickEvent;
    function Grid: TDBGrid;
    procedure Apply;
    procedure DrawArrows;
    procedure MarkTitle;
    procedure TitleClick(AColumn: TColumn);
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

  { TGridFill: as larguras originais das colunas de uma grade. }

  TGridFill = class(TComponent)
  private
    FColumns: array of record
      Column: TColumn;
      Original: Integer;
      Given: Integer;          // a que FillGridWidth deu
    end;
    FElastic: Integer;         // a coluna do TStringGrid que recebe a sobra
    FElasticWidth: Integer;    // a largura original dela
    FOnResize: TNotifyEvent;
    procedure GridResize(Sender: TObject);
    procedure FillDB(AGrid: TDBGrid; ARoom: Integer);
    procedure FillText(AGrid: TStringGrid; ARoom: Integer);
    procedure ReadOriginals(AGrid: TDBGrid);
  end;

  // Só para alcançar o que é protegido.
  TOpenGrid = class(TCustomGrid);

var
  Sorts: TFPList = nil;

// A cor do tema em uso; sem tema, ADefault.
function ThemeColor(AIndex: Integer; ADefault: TColor): TColor;
var
  Msg: THyeThemeMessage;
  Hub: TComponent;
begin
  Result := ADefault;
  Hub := Application.FindComponent('HyeThemeHub');
  if Hub = nil then
    Exit;
  Msg := Default(THyeThemeMessage);
  Msg.Name := 'HyeThemeColors';
  Hub.DispatchStr(Msg);
  if Assigned(Msg.Colors) then
    Result := Msg.Colors[AIndex];
end;

function FindChild(AGrid: TComponent; AClass: TComponentClass): TComponent;
var
  I: Integer;
begin
  for I := 0 to AGrid.ComponentCount - 1 do
    if AGrid.Components[I] is AClass then
      Exit(AGrid.Components[I]);
  Result := nil;
end;

{ ---------------------------------------------------------------- Comparação }

function TryNumber(const AText: string; out AValue: Double): Boolean;
var
  Plain: string;
  I, Error: Integer;
begin
  Plain := '';
  AValue := 0;
  for I := 1 to Length(AText) do
    case AText[I] of
      '0'..'9', '-':
        Plain := Plain + AText[I];
      ',':
        Plain := Plain + '.';
      '.', ' ':
        ;
    else
      Exit(False);
    end;
  if Plain = '' then
    Exit(False);
  Val(Plain, AValue, Error);
  Result := Error = 0;
end;

{ Letras pela regra do idioma, e cada sequência de algarismos pelo valor. }
function CompareMixed(const A, B: string): Integer;

  // O trecho a partir de AFrom: só algarismos, ou só o resto.
  function Slice(const AText: string; var AFrom: Integer; out ADigits: Boolean): string;
  var
    First: Integer;
  begin
    First := AFrom;
    ADigits := AText[First] in ['0'..'9'];
    while (AFrom <= Length(AText)) and ((AText[AFrom] in ['0'..'9']) = ADigits) do
      Inc(AFrom);
    Result := Copy(AText, First, AFrom - First);
  end;

var
  I, J: Integer;
  PartA, PartB: string;
  DigitsA, DigitsB: Boolean;
begin
  I := 1;
  J := 1;
  while (I <= Length(A)) and (J <= Length(B)) do
  begin
    PartA := Slice(A, I, DigitsA);
    PartB := Slice(B, J, DigitsB);
    if DigitsA and DigitsB then
    begin
      PartA := PartA.TrimLeft(['0']);
      PartB := PartB.TrimLeft(['0']);
      Result := Length(PartA) - Length(PartB);   // sem os zeros, o mais comprido é o maior
      if Result = 0 then
        Result := CompareStr(PartA, PartB);
    end
    else
      Result := UnicodeCompareText(UTF8Decode(PartA), UTF8Decode(PartB));
    if Result <> 0 then
      Exit;
  end;
  Result := (Length(A) - I) - (Length(B) - J);
end;

function CompareNatural(const A, B: string): Integer;
var
  ValueA, ValueB: Double;
  NumberA, NumberB: Boolean;
begin
  NumberA := TryNumber(A, ValueA);
  NumberB := TryNumber(B, ValueB);
  if NumberA and NumberB then
    Result := CompareValue(ValueA, ValueB)
  else if NumberA <> NumberB then
    Result := IfThen(NumberA, -1, 1)
  else
    Result := CompareMixed(A, B);
end;

function CompareAnsi(const A, B: AnsiString): PtrInt;
begin
  Result := CompareNatural(A, B);
end;

function CompareWide(const A, B: WideString; Options: TCompareOptions): PtrInt;
begin
  Result := CompareNatural(UTF8Encode(A), UTF8Encode(B));
end;

{ ---------------------------------------------------------------- Ordenação }

{ O índice do TCustomBufDataset compara com AnsiCompareStr e WideCompareStr e não aceita outra função:
  enquanto ele ordena, as duas são trocadas. }
procedure BuildIndex(AData: TCustomBufDataset; const AFixed, AField: string; ADescending: Boolean);
var
  Original, Natural: TUnicodeStringManager;
  Fields: string;
  Index: Integer;
begin
  Fields := AField;
  if (AFixed <> '') and not SameText(AFixed, AField) then
    Fields := AFixed + ';' + AField;
  GetWideStringManager(Original);
  Natural := Original;
  Natural.CompareStrAnsiStringProc := @CompareAnsi;
  Natural.CompareWideStringProc := @CompareWide;
  SetWideStringManager(Natural);
  try
    if ADescending then
    begin
      { Mudar DescFields liga ixDescending, que inverteria também o campo fixo. Já com o valor certo, o
        dataset não o muda. O índice só existe depois do primeiro uso. }
      if AData.IndexDefs.IndexOf(CUSTOM_INDEX) < 0 then
        AData.IndexFieldNames := Fields;
      Index := AData.IndexDefs.IndexOf(CUSTOM_INDEX);
      if Index >= 0 then
        AData.IndexDefs[Index].DescFields := AField;
      Fields := Fields + ' DESC';
    end;
    AData.IndexFieldNames := Fields;
  finally
    SetWideStringManager(Original);
  end;
end;

function DataOf(AGrid: TDBGrid): TCustomBufDataset;
begin
  Result := nil;
  if Assigned(AGrid.DataSource) and (AGrid.DataSource.DataSet is TCustomBufDataset)
    and AGrid.DataSource.DataSet.Active then
    Result := TCustomBufDataset(AGrid.DataSource.DataSet);
end;

constructor TGridSort.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  if Sorts = nil then
    Sorts := TFPList.Create;
  Sorts.Add(Self);
  FArrows := TImageList.Create(Self);
  DrawArrows;
  Grid.TitleImageList := FArrows;
  FOnTitleClick := Grid.OnTitleClick;
  Grid.OnTitleClick := @TitleClick;
end;

destructor TGridSort.Destroy;
begin
  if Assigned(Sorts) then
    Sorts.Remove(Self);
  inherited Destroy;
end;

function TGridSort.Grid: TDBGrid;
begin
  Result := TDBGrid(Owner);
end;

{ As setas saem com as bordas suaves: a opacidade de cada ponto é a parte dele que fica dentro do
  triângulo, em 4 x 4 amostras. As cores vão multiplicadas por ela, como o Windows espera. }
procedure TGridSort.DrawArrows;
var
  Bmp: TBitmap;
  Target: PByte;
  Size, Which, X, Y, I, J, Hits: Integer;
  PX, PY: Double;
  Ink: TColor;
begin
  Ink := ColorToRGB(ThemeColor(THEME_HIGHLIGHT, clHighlight));
  Size := Grid.Scale96ToFont(ARROW_SIZE);
  FArrows.BeginUpdate;
  try
    FArrows.Clear;
    FArrows.Width := Size;
    FArrows.Height := Size;
    for Which := 0 to 1 do   // 0: crescente, para cima; 1: decrescente
    begin
      Bmp := TBitmap.Create;
      try
        Bmp.PixelFormat := pf32bit;
        Bmp.SetSize(Size, Size);
        Bmp.BeginUpdate;
        for Y := 0 to Size - 1 do
        begin
          Target := Bmp.ScanLine[Y];
          for X := 0 to Size - 1 do
          begin
            Hits := 0;
            for I := 0 to 3 do
              for J := 0 to 3 do
              begin
                // De 0 a 1, com a ponta em cima.
                PX := (X + (I + 0.5) / 4) / Size;
                PY := (Y + (J + 0.5) / 4) / Size;
                if Which = 1 then
                  PY := 1 - PY;
                if (PY >= 0.25) and (PY <= 0.75) and (Abs(PX - 0.5) <= (PY - 0.25) * 0.9) then
                  Inc(Hits);
              end;
            Hits := Hits * 255 div 16;
            Target[X * 4] := Blue(Ink) * Hits div 255;
            Target[X * 4 + 1] := Green(Ink) * Hits div 255;
            Target[X * 4 + 2] := Red(Ink) * Hits div 255;
            Target[X * 4 + 3] := Hits;
          end;
        end;
        Bmp.EndUpdate;
        FArrows.Add(Bmp, nil);
      finally
        Bmp.Free;
      end;
    end;
  finally
    FArrows.EndUpdate;
  end;
end;

procedure TGridSort.ThemeChanged(var Message: THyeThemeMessage);
begin
  Message.Handled := True;
  DrawArrows;
  Grid.Invalidate;
end;

procedure TGridSort.MarkTitle;
var
  I, Image: Integer;
begin
  for I := 0 to Grid.Columns.Count - 1 do
  begin
    Image := -1;
    if (FField <> '') and SameText(Grid.Columns[I].FieldName, FField) then
      Image := Ord(FDescending);
    if Grid.Columns[I].Title.ImageIndex <> Image then
      Grid.Columns[I].Title.ImageIndex := Image;
  end;
end;

procedure TGridSort.Apply;
var
  Data: TCustomBufDataset;
  Field: TField;
  Candidate, Fixed: string;
begin
  Data := DataOf(Grid);
  if Data = nil then
    Exit;
  Field := nil;
  if FField <> '' then
  begin
    Field := Data.FindField(FField + SORT_FIELD_SUFFIX);
    if Field = nil then
      Field := Data.FindField(FField);
  end;
  // Só os campos que vieram dos dados estão no índice.
  if (Field = nil) or Field.IsBlob or not (Field.FieldKind in [fkData, fkInternalCalc]) then
    FField := '';

  Data.DisableControls;
  try
    if FField = '' then
      ReleaseSort(Data)
    else if not Data.IsEmpty then
    begin
      Fixed := '';
      for Candidate in FFixedFields.Split([';'], TStringSplitOptions.ExcludeEmpty) do
        if Assigned(Data.FindField(Trim(Candidate))) then
        begin
          Fixed := Trim(Candidate);
          Break;
        end;
      BuildIndex(Data, Fixed, Field.FieldName, FDescending);
      Data.First;
    end;
  finally
    Data.EnableControls;
  end;
  MarkTitle;
end;

procedure TGridSort.TitleClick(AColumn: TColumn);
begin
  if (AColumn.FieldName <> '') and Assigned(DataOf(Grid)) then
  begin
    if not SameText(AColumn.FieldName, FField) then
    begin
      FField := AColumn.FieldName;
      FDescending := False;
    end
    else if not FDescending then
      FDescending := True
    else
      FField := '';
    Screen.BeginWaitCursor;
    try
      Apply;
    finally
      Screen.EndWaitCursor;
    end;
  end;
  if Assigned(FOnTitleClick) then
    FOnTitleClick(AColumn);
end;

procedure SortByTitle(AGrid: TDBGrid; const AFixedFields: string);
var
  Sort: TGridSort;
begin
  Sort := TGridSort(FindChild(AGrid, TGridSort));
  if Sort = nil then
    Sort := TGridSort.Create(AGrid);
  Sort.FFixedFields := AFixedFields;
end;

procedure ClearSort(AGrid: TDBGrid);
var
  Sort: TGridSort;
begin
  Sort := TGridSort(FindChild(AGrid, TGridSort));
  if (Sort = nil) or (Sort.FField = '') then
    Exit;
  Sort.FField := '';
  Sort.Apply;
  Sort.MarkTitle;
end;

procedure ReleaseSort(ADataSet: TDataSet);
begin
  if not (ADataSet is TCustomBufDataset) or not ADataSet.Active
    or (TCustomBufDataset(ADataSet).IndexFieldNames = '') then
    Exit;
  TCustomBufDataset(ADataSet).IndexFieldNames := '';
  ADataSet.First;
end;

procedure RestoreSort(ASource: TDataSource);
var
  I: Integer;
  Sort: TGridSort;
begin
  if Sorts = nil then
    Exit;
  for I := 0 to Sorts.Count - 1 do
  begin
    Sort := TGridSort(Sorts[I]);
    if (Sort.Grid.DataSource = ASource) and (Sort.FField <> '') then
      Sort.Apply;
  end;
end;

function MouseOnTitle(AGrid: TDBGrid): Boolean;
begin
  Result := (dgTitles in AGrid.Options)
    and (AGrid.MouseToCell(AGrid.ScreenToClient(Mouse.CursorPos)).Y = 0);
end;

{ ---------------------------------------------------------------- Largura }

{ Quem muda uma largura arrastando, ou por código, muda a original na mesma proporção. Coluna nova começa
  com a largura que tem. }
procedure TGridFill.ReadOriginals(AGrid: TDBGrid);
var
  Before: TGridFill;
  I, J, Width: Integer;
begin
  Before := TGridFill.Create(nil);
  try
    Before.FColumns := FColumns;
    FColumns := nil;
    SetLength(FColumns, AGrid.Columns.Count);
    for I := 0 to High(FColumns) do
    begin
      Width := AGrid.Columns[I].Width;
      FColumns[I].Column := AGrid.Columns[I];
      FColumns[I].Original := Width;
      for J := 0 to High(Before.FColumns) do
        if Before.FColumns[J].Column = AGrid.Columns[I] then
          if Before.FColumns[J].Given = Width then
            FColumns[I].Original := Before.FColumns[J].Original
          else if Before.FColumns[J].Given > 0 then
            FColumns[I].Original := Max(1, Round(Width * Before.FColumns[J].Original / Before.FColumns[J].Given));
      FColumns[I].Given := Width;
    end;
  finally
    Before.Free;
  end;
end;

procedure TGridFill.FillDB(AGrid: TDBGrid; ARoom: Integer);
var
  I, Total, Left, Last: Integer;
begin
  ReadOriginals(AGrid);
  if dgIndicator in AGrid.Options then
    Dec(ARoom, TOpenGrid(TCustomGrid(AGrid)).ColWidths[0]);
  Total := 0;
  Last := -1;
  for I := 0 to High(FColumns) do
    if AGrid.Columns[I].Visible then
    begin
      Inc(Total, FColumns[I].Original);
      Last := I;
    end;
  if Total = 0 then
    Exit;
  ARoom := Max(ARoom, Total);
  Left := ARoom;
  AGrid.BeginUpdate;
  try
    for I := 0 to Last do
      if AGrid.Columns[I].Visible then
      begin
        FColumns[I].Given := Int64(FColumns[I].Original) * ARoom div Total;
        if I = Last then
          FColumns[I].Given := Left;   // com os pixels que sobraram do arredondamento
        Dec(Left, FColumns[I].Given);
        AGrid.Columns[I].Width := FColumns[I].Given;
      end;
  finally
    AGrid.EndUpdate;
  end;
end;

procedure TGridFill.FillText(AGrid: TStringGrid; ARoom: Integer);
var
  I: Integer;
begin
  if AGrid.ColCount = 0 then
    Exit;
  if (FElastic < 0) or (FElastic >= AGrid.ColCount) then
  begin
    FElastic := 0;
    for I := 1 to AGrid.ColCount - 1 do
      if AGrid.ColWidths[I] > AGrid.ColWidths[FElastic] then
        FElastic := I;
  end;
  if FElasticWidth = 0 then
    FElasticWidth := AGrid.ColWidths[FElastic];
  for I := 0 to AGrid.ColCount - 1 do
    if I <> FElastic then
      Dec(ARoom, AGrid.ColWidths[I]);
  AGrid.ColWidths[FElastic] := Max(FElasticWidth, ARoom);
end;

procedure TGridFill.GridResize(Sender: TObject);
var
  Room: Integer;
begin
  { Sempre com o lugar da barra de rolagem: contar só quando ela aparece faria a largura mudar a cada
    carga de dados. }
  Room := TCustomGrid(Owner).Width - GetSystemMetrics(SM_CXVSCROLL) - 2;
  if Owner is TDBGrid then
    FillDB(TDBGrid(Owner), Room)
  else
    FillText(TStringGrid(Owner), Room);
  if Assigned(FOnResize) and Assigned(Sender) then
    FOnResize(Sender);
end;

procedure FillGridWidth(AGrid: TCustomGrid; AColumn: Integer);
var
  Fill: TGridFill;
begin
  if not (AGrid is TDBGrid) and not (AGrid is TStringGrid) then
    raise EInvalidOperation.CreateFmt('FillGridWidth: %s', [AGrid.ClassName]);
  Fill := TGridFill(FindChild(AGrid, TGridFill));
  if Fill = nil then
  begin
    Fill := TGridFill.Create(AGrid);
    Fill.FElastic := AColumn;
    Fill.FOnResize := TOpenGrid(AGrid).OnResize;
    TOpenGrid(AGrid).OnResize := @Fill.GridResize;
  end;
  Fill.GridResize(nil);
end;

function OriginalWidth(AColumn: TColumn): Integer;
var
  Fill: TGridFill;
  I: Integer;
begin
  Result := AColumn.Width;
  if AColumn.Grid = nil then
    Exit;
  Fill := TGridFill(FindChild(AColumn.Grid, TGridFill));
  if Fill = nil then
    Exit;
  for I := 0 to High(Fill.FColumns) do
    if (Fill.FColumns[I].Column = AColumn) and (Fill.FColumns[I].Given = Result) then
      Exit(Fill.FColumns[I].Original);
end;

{ ---------------------------------------------------------------- Desenho }

procedure DrawGridCell(AGrid: TDBGrid; const ARect: TRect; ADataCol: Integer; AColumn: TColumn;
  AState: TGridDrawState; ATotal: Boolean);
var
  Field: TField;
begin
  if ATotal then
  begin
    AGrid.Canvas.Font.Style := AGrid.Canvas.Font.Style + [fsBold];
    if not (gdSelected in AState) then
      AGrid.Canvas.Brush.Color := ThemeColor(THEME_TOTAL, clBtnFace);
  end;
  Field := AColumn.Field;
  // Sem tema, a linha escolhida é escura, e o vermelho sumiria nela.
  if (Field is TNumericField) and not Field.IsNull and (Field.AsFloat < 0)
    and (not (gdSelected in AState) or (AGrid.Canvas.Brush.Color = ThemeColor(THEME_SELECTION, clNone))) then
    AGrid.Canvas.Font.Color := ThemeColor(THEME_NEGATIVE, clRed);
  // A grade já escreveu o texto normal: sem apagar, o negrito sairia por cima.
  AGrid.Canvas.FillRect(ARect);
  AGrid.DefaultDrawColumnCell(ARect, ADataCol, AColumn, AState);
end;

procedure DrawCellText(ACanvas: TCanvas; const ARect: TRect; const AText: string; AAlignment: TAlignment);
var
  Style: TTextStyle;
  R: TRect;
begin
  Style := ACanvas.TextStyle;
  Style.Alignment := AAlignment;
  Style.Layout := tlCenter;
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  Style.Opaque := False;
  R := ARect;
  InflateRect(R, -MulDiv(CELL_MARGIN, ACanvas.Font.PixelsPerInch, 96), 0);
  if R.Right > R.Left then
    ACanvas.TextRect(R, R.Left, R.Top, AText, Style);
end;

procedure PrepareTitle(ACanvas: TCanvas);
begin
  ACanvas.Brush.Color := ThemeColor(THEME_HEADER, clBtnFace);
  ACanvas.Font.Color := ThemeColor(THEME_SOFT_TEXT, clWindowText);
  ACanvas.Font.Style := [fsBold];
end;

finalization
  FreeAndNil(Sorts);

end.
