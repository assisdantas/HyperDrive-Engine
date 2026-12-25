unit HyePeriodButton;

{ THyePeriodButton: botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que
  preenche um par de TDateTimePicker.

  Sem Images nem Glyph, o botão desenha um calendário. IconColor escolhe a cor dele e, com a
  rotina rodando, põe o calendário no lugar da imagem configurada, para acompanhar o tema. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, DateUtils, Controls, Graphics, Buttons, Menus, DateTimePicker;

type
  TPeriodType = (
    ptHoje,
    ptOntem,
    ptSeparator1,
    ptSemanaAtual,
    ptSemanaAnterior,
    ptSeparator2,
    ptUltimos15Dias,
    ptMesAtual,
    ptMesAnterior,
    ptSeparator4,
    ptTrimestreAtual,
    ptTrimestreAnterior,
    ptSeparator5,
    ptSemestreAtual,
    ptSemestreAnterior,
    ptSeparator6,
    ptAnoAtual,
    ptAnoAnterior
  );

  // As datas vêm sem hora: para filtrar coluna com hora, use "< EndDate + 1".
  TPeriodSelectedEvent = procedure(Sender: TObject; PeriodType: TPeriodType;
    StartDate, EndDate: TDate) of object;

  TDateRange = record
    DataInicio: TDate;
    DataFim: TDate;
  end;

  { THyePeriodButton }

  THyePeriodButton = class(TBitBtn)
  private
    FPopupMenu: TPopupMenu;
    FStartDatePicker: TDateTimePicker;
    FEndDatePicker: TDateTimePicker;
    FStartDate: TDate;
    FEndDate: TDate;
    FIconColor: TColor;
    FOwnGlyph: Boolean;      // o Glyph atual é o calendário desenhado aqui
    FOnPeriodSelected: TPeriodSelectedEvent;
    procedure CreateMenuItems;
    procedure MenuItemClick(Sender: TObject);
    procedure MenuPopup(Sender: TObject);
    function GetStartDate: TDate;
    function GetEndDate: TDate;
    procedure SetStartDate(const Value: TDate);
    procedure SetEndDate(const Value: TDate);
    procedure SetStartDatePicker(const Value: TDateTimePicker);
    procedure SetEndDatePicker(const Value: TDateTimePicker);
    procedure SetPicker(var AField: TDateTimePicker; AValue: TDateTimePicker);
    procedure SetIconColor(const Value: TColor);
    function IsStartDateStored: Boolean;
    function IsEndDateStored: Boolean;
    function IsGlyphStored: Boolean;
    procedure UpdateIcon;
    procedure DrawCalendar(AColor: TColor);
  protected
    procedure CreateWnd; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    procedure ApplyPeriod(PeriodType: TPeriodType);
    // O período visto do dia AToday. Separador: só o próprio dia.
    class function PeriodRange(PeriodType: TPeriodType; AToday: TDate): TDateRange;
  published
    property StartDatePicker: TDateTimePicker read FStartDatePicker write SetStartDatePicker;
    property EndDatePicker: TDateTimePicker read FEndDatePicker write SetEndDatePicker;
    // Com os campos ligados, são as datas deles.
    property StartDate: TDate read GetStartDate write SetStartDate stored IsStartDateStored;
    property EndDate: TDate read GetEndDate write SetEndDate stored IsEndDateStored;
    // clDefault: usa Images/Glyph; sem eles, calendário na cor do texto.
    property IconColor: TColor read FIconColor write SetIconColor default clDefault;
    property Glyph stored IsGlyphStored;
    property OnPeriodSelected: TPeriodSelectedEvent read FOnPeriodSelected write FOnPeriodSelected;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyeperiodbutton_icons.res}

const
  MENU_CAPTIONS: array[TPeriodType] of string = (
    'Hoje', 'Ontem', '-',
    'Semana atual', 'Semana anterior', '-',
    'Últimos 15 dias', 'Mês atual', 'Mês anterior', '-',
    'Trimestre atual', 'Trimestre anterior', '-',
    'Semestre atual', 'Semestre anterior', '-',
    'Ano atual', 'Ano anterior');

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyePeriodButton]);
end;

{ THyePeriodButton }

constructor THyePeriodButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  // Sem isto o designer escrevia o nome do componente no botão.
  ControlStyle := ControlStyle - [csSetCaption];
  Caption := '';
  Width := 25;
  Height := 25;
  FIconColor := clDefault;

  FPopupMenu := TPopupMenu.Create(Self);
  FPopupMenu.OnPopup := @MenuPopup;
  CreateMenuItems;
end;

procedure THyePeriodButton.CreateMenuItems;
var
  Period: TPeriodType;
  Item: TMenuItem;
begin
  for Period := Low(TPeriodType) to High(TPeriodType) do
  begin
    Item := TMenuItem.Create(FPopupMenu);
    Item.Caption := MENU_CAPTIONS[Period];
    Item.Tag := Ord(Period);
    if not Item.IsLine then
      Item.OnClick := @MenuItemClick;
    FPopupMenu.Items.Add(Item);
  end;
end;

procedure THyePeriodButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then
    Exit;
  if AComponent = FStartDatePicker then
    FStartDatePicker := nil;
  if AComponent = FEndDatePicker then
    FEndDatePicker := nil;
end;

procedure THyePeriodButton.Click;
var
  P: TPoint;
begin
  inherited Click;
  P := ClientToScreen(Types.Point(0, Height));
  FPopupMenu.Popup(P.X, P.Y);
end;

// Marca o período que está nos campos.
procedure THyePeriodButton.MenuPopup(Sender: TObject);
var
  I: Integer;
  Item: TMenuItem;
  R: TDateRange;
  Found: Boolean;
begin
  Found := False;
  for I := 0 to FPopupMenu.Items.Count - 1 do
  begin
    Item := FPopupMenu.Items[I];
    if Item.IsLine then
      Continue;
    R := PeriodRange(TPeriodType(Item.Tag), Date);
    Item.Checked := not Found and (R.DataInicio = StartDate) and (R.DataFim = EndDate);
    Found := Found or Item.Checked;
  end;
end;

procedure THyePeriodButton.MenuItemClick(Sender: TObject);
begin
  ApplyPeriod(TPeriodType(TMenuItem(Sender).Tag));
end;

procedure THyePeriodButton.ApplyPeriod(PeriodType: TPeriodType);
var
  R: TDateRange;
begin
  if MENU_CAPTIONS[PeriodType] = '-' then
    Exit;
  R := PeriodRange(PeriodType, Date);
  StartDate := R.DataInicio;
  EndDate := R.DataFim;
  if Assigned(FOnPeriodSelected) then
    FOnPeriodSelected(Self, PeriodType, R.DataInicio, R.DataFim);
end;

class function THyePeriodButton.PeriodRange(PeriodType: TPeriodType; AToday: TDate): TDateRange;

  // Bloco de AMonths meses que contém o dia, deslocado de AShift blocos.
  procedure Block(AMonths, AShift: Integer);
  var
    First: TDateTime;
  begin
    First := EncodeDate(YearOf(AToday), (MonthOf(AToday) - 1) div AMonths * AMonths + 1, 1);
    Result.DataInicio := IncMonth(First, AShift * AMonths);
    Result.DataFim := IncDay(IncMonth(Result.DataInicio, AMonths), -1);
  end;

  procedure Week(AShift: Integer);
  begin
    Result.DataInicio := IncDay(AToday, 1 - DayOfTheWeek(AToday) + 7 * AShift);
    Result.DataFim := IncDay(Result.DataInicio, 6);
  end;

begin
  AToday := DateOf(AToday);
  Result.DataInicio := AToday;
  Result.DataFim := AToday;
  case PeriodType of
    ptOntem:
      begin
        Result.DataInicio := IncDay(AToday, -1);
        Result.DataFim := Result.DataInicio;
      end;
    ptSemanaAtual: Week(0);
    ptSemanaAnterior: Week(-1);
    ptUltimos15Dias: Result.DataInicio := IncDay(AToday, -14);
    ptMesAtual: Block(1, 0);
    ptMesAnterior: Block(1, -1);
    ptTrimestreAtual: Block(3, 0);
    ptTrimestreAnterior: Block(3, -1);
    ptSemestreAtual: Block(6, 0);
    ptSemestreAnterior: Block(6, -1);
    ptAnoAtual: Block(12, 0);
    ptAnoAnterior: Block(12, -1);
  end;
end;

{ ---------------------------------------------------------------- Datas }

// Campo que mostra hora recebe ATime; nos demais, só a data muda.
procedure SetPickerDate(APicker: TDateTimePicker; ADate: TDate; ATime: TTime);
begin
  if APicker.Kind in [dtkTime, dtkDateTime] then
    APicker.DateTime := ComposeDateTime(ADate, ATime)
  else
    APicker.Date := ADate;
end;

function PickerDate(APicker: TDateTimePicker; ADefault: TDate): TDate;
begin
  Result := ADefault;
  if Assigned(APicker) and not APicker.DateIsNull then
    Result := DateOf(APicker.Date);
end;

function THyePeriodButton.GetStartDate: TDate;
begin
  Result := PickerDate(FStartDatePicker, FStartDate);
end;

function THyePeriodButton.GetEndDate: TDate;
begin
  Result := PickerDate(FEndDatePicker, FEndDate);
end;

procedure THyePeriodButton.SetStartDate(const Value: TDate);
begin
  FStartDate := DateOf(Value);
  // Ao carregar o form, vale a data do campo, não a que ficou gravada no botão.
  if Assigned(FStartDatePicker) and not (csLoading in ComponentState) then
    SetPickerDate(FStartDatePicker, FStartDate, 0);
end;

procedure THyePeriodButton.SetEndDate(const Value: TDate);
begin
  FEndDate := DateOf(Value);
  if Assigned(FEndDatePicker) and not (csLoading in ComponentState) then
    SetPickerDate(FEndDatePicker, FEndDate, EncodeTime(23, 59, 59, 0));
end;

procedure THyePeriodButton.SetPicker(var AField: TDateTimePicker; AValue: TDateTimePicker);
var
  Old: TDateTimePicker;
begin
  if AField = AValue then
    Exit;
  Old := AField;
  AField := AValue;
  if Assigned(Old) and (Old <> FStartDatePicker) and (Old <> FEndDatePicker) then
    Old.RemoveFreeNotification(Self);
  if Assigned(AValue) then
    AValue.FreeNotification(Self);
end;

procedure THyePeriodButton.SetStartDatePicker(const Value: TDateTimePicker);
begin
  FStartDate := GetStartDate;
  SetPicker(FStartDatePicker, Value);
end;

procedure THyePeriodButton.SetEndDatePicker(const Value: TDateTimePicker);
begin
  FEndDate := GetEndDate;
  SetPicker(FEndDatePicker, Value);
end;

function THyePeriodButton.IsStartDateStored: Boolean;
begin
  Result := FStartDatePicker = nil;
end;

function THyePeriodButton.IsEndDateStored: Boolean;
begin
  Result := FEndDatePicker = nil;
end;

{ ---------------------------------------------------------------- Ícone }

function THyePeriodButton.IsGlyphStored: Boolean;
begin
  Result := not FOwnGlyph and Assigned(Glyph) and not Glyph.Empty;
end;

procedure THyePeriodButton.CreateWnd;
begin
  UpdateIcon;
  inherited CreateWnd;
end;

procedure THyePeriodButton.SetIconColor(const Value: TColor);
begin
  if FIconColor = Value then
    Exit;
  FIconColor := Value;
  if HandleAllocated then
    UpdateIcon;
end;

procedure THyePeriodButton.UpdateIcon;
var
  HasImage: Boolean;
begin
  HasImage := Assigned(Images) or (not FOwnGlyph and not Glyph.Empty);
  if HasImage and ((FIconColor = clDefault) or (csDesigning in ComponentState)) then
    Exit;
  Images := nil;
  if FIconColor = clDefault then
    DrawCalendar(clBtnText)
  else
    DrawCalendar(FIconColor);
  FOwnGlyph := True;
end;

procedure THyePeriodButton.DrawCalendar(AColor: TColor);
var
  Bmp: TBitmap;
  U, X, Y: Integer;

  procedure Fill(L, T, R, B: Integer; ACor: TColor);
  begin
    Bmp.Canvas.Brush.Color := ACor;
    Bmp.Canvas.FillRect(L * U, T * U, R * U, B * U);
  end;

begin
  U := Scale96ToFont(16) div 16;   // desenho em grade de 16 x 16, ampliada só por inteiros
  if U < 1 then
    U := 1;
  AColor := ColorToRGB(AColor);
  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(16 * U, 16 * U);
    Fill(0, 0, 16, 16, clFuchsia);
    Fill(1, 3, 15, 15, AColor);
    Fill(2, 7, 14, 14, clWhite);
    Fill(4, 1, 5, 4, AColor);
    Fill(11, 1, 12, 4, AColor);
    for Y := 0 to 1 do
      for X := 0 to 2 do
        Fill(4 + X * 3, 8 + Y * 3, 6 + X * 3, 10 + Y * 3, AColor);
    Bmp.TransparentColor := clFuchsia;
    Bmp.Transparent := True;
    Glyph := Bmp;
  finally
    Bmp.Free;
  end;
end;

end.
