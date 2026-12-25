unit HyePeriodButton;

{ THyePeriodButton: botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que
  preenche um par de campos de data, TDateTimePicker ou TDateEdit.

  Sem Images nem Glyph, o botão desenha um calendário. IconColor escolhe a cor dele e, com a
  rotina rodando, põe o calendário no lugar da imagem configurada, para acompanhar o tema.

  ShowFuturePeriods acrescenta ao menu os períodos que vão além de hoje.
  AllowClear acrescenta ao menu as opções de limpar a data inicial, a final ou as duas. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, DateUtils, Controls, Graphics, Buttons, Menus, EditBtn, DateTimePicker;

type
  // Período novo entra no fim, para não mudar o ordinal dos outros. A ordem na tela é MENU_ORDER.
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
    ptAnoAnterior,
    ptUltimos7Dias,
    ptUltimos30Dias,
    ptUltimos90Dias,
    ptUltimos12Meses,
    ptMesAteHoje,
    ptAnoAteHoje,
    ptPrimeiraQuinzena,
    ptSegundaQuinzena,
    ptBimestreAtual,
    ptBimestreAnterior,
    ptMesmoMesAnoAnterior,
    ptAmanha,
    ptProximaSemana,
    ptProximos7Dias,
    ptProximos15Dias,
    ptProximos30Dias,
    ptProximoMes
  );

  TFuturePeriod = ptAmanha..ptProximoMes;

  // As datas vêm sem hora: para filtrar coluna com hora, use "< EndDate + 1".
  TPeriodSelectedEvent = procedure(Sender: TObject; PeriodType: TPeriodType;
    StartDate, EndDate: TDate) of object;

  TDateRange = record
    DataInicio: TDate;
    DataFim: TDate;
  end;

  TClearOption = (coStartDate, coEndDate, coBothDates);

  { THyePeriodButton }

  THyePeriodButton = class(TBitBtn)
  private
    FPopupMenu: TPopupMenu;
    FStartDatePicker: TCustomControl;   // TDateTimePicker ou TDateEdit
    FEndDatePicker: TCustomControl;
    FStartDate: TDate;
    FEndDate: TDate;
    FIconColor: TColor;
    FOwnGlyph: Boolean;      // o Glyph atual é o calendário desenhado aqui
    FPeriodItems: array[TPeriodType] of TMenuItem;   // nil nos separadores
    FShowFuturePeriods: Boolean;
    FFutureLine: TMenuItem;
    FAllowClear: Boolean;
    FClearLine: TMenuItem;
    FClearItems: array[TClearOption] of TMenuItem;
    FOnPeriodSelected: TPeriodSelectedEvent;
    FOnDatesCleared: TNotifyEvent;
    procedure CreateMenuItems;
    function AddMenuItem(const ACaption: string; ATag: Integer; AOnClick: TNotifyEvent): TMenuItem;
    procedure SetShowFuturePeriods(const Value: Boolean);
    procedure MenuItemClick(Sender: TObject);
    procedure ClearItemClick(Sender: TObject);
    procedure SetAllowClear(const Value: Boolean);
    procedure DoClear(AOption: TClearOption);
    procedure MenuPopup(Sender: TObject);
    function GetStartDate: TDate;
    function GetEndDate: TDate;
    procedure SetStartDate(const Value: TDate);
    procedure SetEndDate(const Value: TDate);
    procedure SetStartDatePicker(const Value: TCustomControl);
    procedure SetEndDatePicker(const Value: TCustomControl);
    procedure SetPicker(var AField: TCustomControl; AValue: TCustomControl);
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
    // Esvaziam os campos. Funcionam mesmo com AllowClear = False.
    procedure ClearStartDate;
    procedure ClearEndDate;
    procedure ClearDates;
    // O período visto do dia AToday. Separador: só o próprio dia.
    class function PeriodRange(PeriodType: TPeriodType; AToday: TDate): TDateRange;
  published
    // Aceitam TDateTimePicker e TDateEdit. Outro tipo de controle dá erro.
    property StartDatePicker: TCustomControl read FStartDatePicker write SetStartDatePicker;
    property EndDatePicker: TCustomControl read FEndDatePicker write SetEndDatePicker;
    // Com os campos ligados, são as datas deles. Data limpa vale 0.
    property StartDate: TDate read GetStartDate write SetStartDate stored IsStartDateStored;
    property EndDate: TDate read GetEndDate write SetEndDate stored IsEndDateStored;
    // clDefault: usa Images/Glyph; sem eles, calendário na cor do texto.
    property IconColor: TColor read FIconColor write SetIconColor default clDefault;
    property Glyph stored IsGlyphStored;
    // Mostra no menu os períodos futuros. ApplyPeriod os aceita de qualquer jeito.
    property ShowFuturePeriods: Boolean read FShowFuturePeriods write SetShowFuturePeriods default False;
    // Permite limpar os campos pelo menu.
    property AllowClear: Boolean read FAllowClear write SetAllowClear default False;
    property OnPeriodSelected: TPeriodSelectedEvent read FOnPeriodSelected write FOnPeriodSelected;
    // Depois de limpar uma das datas ou as duas.
    property OnDatesCleared: TNotifyEvent read FOnDatesCleared write FOnDatesCleared;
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
    'Ano atual', 'Ano anterior',
    'Últimos 7 dias', 'Últimos 30 dias', 'Últimos 90 dias', 'Últimos 12 meses',
    'Mês atual até hoje', 'Ano atual até hoje',
    '1ª quinzena do mês', '2ª quinzena do mês',
    'Bimestre atual', 'Bimestre anterior',
    'Mesmo mês do ano anterior',
    'Amanhã', 'Próxima semana',
    'Próximos 7 dias', 'Próximos 15 dias', 'Próximos 30 dias', 'Próximo mês');

  // Os futuros vêm depois destes, na ordem do tipo. Qualquer ptSeparator serve de linha.
  MENU_ORDER: array[0..31] of TPeriodType = (
    ptHoje, ptOntem, ptSeparator1,
    ptSemanaAtual, ptSemanaAnterior, ptSeparator1,
    ptUltimos7Dias, ptUltimos15Dias, ptUltimos30Dias, ptUltimos90Dias, ptUltimos12Meses, ptSeparator1,
    ptMesAtual, ptMesAteHoje, ptMesAnterior, ptMesmoMesAnoAnterior, ptSeparator1,
    ptPrimeiraQuinzena, ptSegundaQuinzena, ptSeparator1,
    ptBimestreAtual, ptBimestreAnterior, ptSeparator1,
    ptTrimestreAtual, ptTrimestreAnterior, ptSeparator1,
    ptSemestreAtual, ptSemestreAnterior, ptSeparator1,
    ptAnoAtual, ptAnoAteHoje, ptAnoAnterior);

  CLEAR_CAPTIONS: array[TClearOption] of string = (
    'Limpar data inicial', 'Limpar data final', 'Limpar as duas datas');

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

function THyePeriodButton.AddMenuItem(const ACaption: string; ATag: Integer;
  AOnClick: TNotifyEvent): TMenuItem;
begin
  Result := TMenuItem.Create(FPopupMenu);
  Result.Caption := ACaption;
  Result.Tag := ATag;
  Result.OnClick := AOnClick;
  FPopupMenu.Items.Add(Result);
end;

procedure THyePeriodButton.CreateMenuItems;
var
  Period: TPeriodType;
  Option: TClearOption;
begin
  for Period in MENU_ORDER do
    if MENU_CAPTIONS[Period] = '-' then
      AddMenuItem('-', 0, nil)
    else
      FPeriodItems[Period] := AddMenuItem(MENU_CAPTIONS[Period], Ord(Period), @MenuItemClick);

  FFutureLine := AddMenuItem('-', 0, nil);
  FFutureLine.Visible := False;
  for Period := Low(TFuturePeriod) to High(TFuturePeriod) do
  begin
    FPeriodItems[Period] := AddMenuItem(MENU_CAPTIONS[Period], Ord(Period), @MenuItemClick);
    FPeriodItems[Period].Visible := False;
  end;

  FClearLine := AddMenuItem('-', 0, nil);
  FClearLine.Visible := False;
  for Option := Low(TClearOption) to High(TClearOption) do
  begin
    FClearItems[Option] := AddMenuItem(CLEAR_CAPTIONS[Option], Ord(Option), @ClearItemClick);
    FClearItems[Option].Visible := False;
  end;
end;

procedure THyePeriodButton.SetShowFuturePeriods(const Value: Boolean);
var
  Period: TPeriodType;
begin
  if FShowFuturePeriods = Value then
    Exit;
  FShowFuturePeriods := Value;
  FFutureLine.Visible := Value;
  for Period := Low(TFuturePeriod) to High(TFuturePeriod) do
    FPeriodItems[Period].Visible := Value;
end;

procedure THyePeriodButton.SetAllowClear(const Value: Boolean);
var
  Option: TClearOption;
begin
  if FAllowClear = Value then
    Exit;
  FAllowClear := Value;
  FClearLine.Visible := Value;
  for Option := Low(TClearOption) to High(TClearOption) do
    FClearItems[Option].Visible := Value;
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

// Marca o período que está nos campos e só deixa limpar o que está preenchido.
procedure THyePeriodButton.MenuPopup(Sender: TObject);
var
  Period: TPeriodType;
  Item: TMenuItem;
  R: TDateRange;
  Found: Boolean;
begin
  // Dois períodos podem dar as mesmas datas: fica marcado só o primeiro.
  Found := False;
  for Period := Low(TPeriodType) to High(TPeriodType) do
  begin
    Item := FPeriodItems[Period];
    if Item = nil then
      Continue;
    R := PeriodRange(Period, Date);
    Item.Checked := not Found and Item.Visible and (R.DataInicio = StartDate) and (R.DataFim = EndDate);
    Found := Found or Item.Checked;
  end;

  FClearItems[coStartDate].Enabled := StartDate <> 0;
  FClearItems[coEndDate].Enabled := EndDate <> 0;
  FClearItems[coBothDates].Enabled := (StartDate <> 0) or (EndDate <> 0);
end;

procedure THyePeriodButton.MenuItemClick(Sender: TObject);
begin
  ApplyPeriod(TPeriodType(TMenuItem(Sender).Tag));
end;

procedure THyePeriodButton.ClearItemClick(Sender: TObject);
begin
  DoClear(TClearOption(TMenuItem(Sender).Tag));
end;

procedure THyePeriodButton.ClearStartDate;
begin
  DoClear(coStartDate);
end;

procedure THyePeriodButton.ClearEndDate;
begin
  DoClear(coEndDate);
end;

procedure THyePeriodButton.ClearDates;
begin
  DoClear(coBothDates);
end;

procedure ClearField(AField: TCustomControl);
begin
  if AField is TDateEdit then
    TDateEdit(AField).Date := EditBtn.NullDate
  else if AField is TDateTimePicker then
    TDateTimePicker(AField).DateTime := DateTimePicker.NullDate;
end;

procedure THyePeriodButton.DoClear(AOption: TClearOption);
begin
  if AOption <> coEndDate then
  begin
    FStartDate := 0;
    ClearField(FStartDatePicker);
  end;
  if AOption <> coStartDate then
  begin
    FEndDate := 0;
    ClearField(FEndDatePicker);
  end;
  if Assigned(FOnDatesCleared) then
    FOnDatesCleared(Self);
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
    // "Últimos" e "Próximos" contam o dia de hoje.
    ptUltimos7Dias: Result.DataInicio := IncDay(AToday, -6);
    ptUltimos30Dias: Result.DataInicio := IncDay(AToday, -29);
    ptUltimos90Dias: Result.DataInicio := IncDay(AToday, -89);
    ptUltimos12Meses: Result.DataInicio := IncDay(IncMonth(AToday, -12), 1);
    ptMesAteHoje:
      begin
        Block(1, 0);
        Result.DataFim := AToday;
      end;
    ptAnoAteHoje:
      begin
        Block(12, 0);
        Result.DataFim := AToday;
      end;
    ptPrimeiraQuinzena:
      begin
        Block(1, 0);
        Result.DataFim := IncDay(Result.DataInicio, 14);
      end;
    ptSegundaQuinzena:
      begin
        Block(1, 0);
        Result.DataInicio := IncDay(Result.DataInicio, 15);
      end;
    ptBimestreAtual: Block(2, 0);
    ptBimestreAnterior: Block(2, -1);
    ptMesmoMesAnoAnterior: Block(1, -12);
    ptAmanha:
      begin
        Result.DataInicio := IncDay(AToday, 1);
        Result.DataFim := Result.DataInicio;
      end;
    ptProximaSemana: Week(1);
    ptProximos7Dias: Result.DataFim := IncDay(AToday, 6);
    ptProximos15Dias: Result.DataFim := IncDay(AToday, 14);
    ptProximos30Dias: Result.DataFim := IncDay(AToday, 29);
    ptProximoMes: Block(1, 1);
  end;
end;

{ ---------------------------------------------------------------- Datas }

// Campo que mostra hora recebe ATime; nos demais, só a data muda.
procedure SetFieldDate(AField: TCustomControl; ADate: TDate; ATime: TTime);
var
  Picker: TDateTimePicker;
begin
  if AField is TDateEdit then
    TDateEdit(AField).Date := ADate
  else if AField is TDateTimePicker then
  begin
    Picker := TDateTimePicker(AField);
    if Picker.Kind in [dtkTime, dtkDateTime] then
      Picker.DateTime := ComposeDateTime(ADate, ATime)
    else
      Picker.Date := ADate;
  end;
end;

// Data vazia volta como 0.
function EditDate(AEdit: TDateEdit): TDate;
var
  C: Char;
begin
  // Com máscara, o campo apagado à mão fica "  /  /    " e Date ainda devolve a data anterior.
  for C in AEdit.Text do
    if C in ['0'..'9', 'A'..'Z', 'a'..'z'] then
    begin
      Result := DateOf(AEdit.Date);
      if Result = DateOf(EditBtn.NullDate) then
        Result := 0;
      Exit;
    end;
  if AEdit.DefaultToday then
    Result := Date
  else
    Result := 0;
end;

// A data do campo ligado. Sem campo, ou com ele vazio e AEmpty = False, é ADefault.
function FieldDate(AField: TCustomControl; ADefault: TDate; AEmpty: Boolean): TDate;
begin
  if AField = nil then
    Exit(ADefault);
  Result := 0;
  if AField is TDateEdit then
    Result := EditDate(TDateEdit(AField))
  else if not TDateTimePicker(AField).DateIsNull then
    Exit(DateOf(TDateTimePicker(AField).Date));
  if (Result = 0) and not AEmpty then
    Result := ADefault;
end;

function THyePeriodButton.GetStartDate: TDate;
begin
  // Podendo limpar, campo esvaziado à mão também é data vazia.
  Result := FieldDate(FStartDatePicker, FStartDate, FAllowClear);
end;

function THyePeriodButton.GetEndDate: TDate;
begin
  Result := FieldDate(FEndDatePicker, FEndDate, FAllowClear);
end;

procedure THyePeriodButton.SetStartDate(const Value: TDate);
begin
  FStartDate := DateOf(Value);
  // Ao carregar o form, vale a data do campo, não a que ficou gravada no botão.
  if not (csLoading in ComponentState) then
    SetFieldDate(FStartDatePicker, FStartDate, 0);
end;

procedure THyePeriodButton.SetEndDate(const Value: TDate);
begin
  FEndDate := DateOf(Value);
  if not (csLoading in ComponentState) then
    SetFieldDate(FEndDatePicker, FEndDate, EncodeTime(23, 59, 59, 0));
end;

procedure THyePeriodButton.SetPicker(var AField: TCustomControl; AValue: TCustomControl);
var
  Old: TCustomControl;
begin
  if AField = AValue then
    Exit;
  if Assigned(AValue) and not (AValue is TDateTimePicker) and not (AValue is TDateEdit) then
    raise EComponentError.CreateFmt('%s: ligue um TDateTimePicker ou um TDateEdit. %s é %s.',
      [Name, AValue.Name, AValue.ClassName]);
  Old := AField;
  AField := AValue;
  if Assigned(Old) and (Old <> FStartDatePicker) and (Old <> FEndDatePicker) then
    Old.RemoveFreeNotification(Self);
  if Assigned(AValue) then
    AValue.FreeNotification(Self);
end;

procedure THyePeriodButton.SetStartDatePicker(const Value: TCustomControl);
begin
  FStartDate := GetStartDate;
  SetPicker(FStartDatePicker, Value);
end;

procedure THyePeriodButton.SetEndDatePicker(const Value: TCustomControl);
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
