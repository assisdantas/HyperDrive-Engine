unit HyePeriodButton;

{ THyePeriodButton: botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que
  preenche um par de campos de data, TDateTimePicker ou TDateEdit.

  Sem Images nem Glyph, o botão desenha um calendário. IconColor escolhe a cor dele e, com a
  aplicação rodando, põe o calendário no lugar da imagem configurada, para acompanhar o tema.

  MenuPeriods escolhe os períodos do menu e a ordem deles.
  ShowFuturePeriods acrescenta ao menu os períodos que vão além de hoje.
  AllowClear acrescenta ao menu as opções de limpar a data inicial, a final ou as duas.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, DateUtils, Controls, Forms, Graphics, Buttons, Menus, ImgList, TypInfo,
  EditBtn, DateTimePicker;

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

  // Os mesmos tipos, para quando outra unit da aplicação tiver um com o nome curto.
  THyePeriodType = TPeriodType;
  THyeFuturePeriod = TFuturePeriod;
  THyePeriodSelectedEvent = TPeriodSelectedEvent;
  THyeDateRange = TDateRange;
  THyeClearOption = TClearOption;

  { O tema da aplicação, do pacote hyeapptheme, sem depender dele. A mesma declaração está na unit
    HyeTheme: mudar um campo exige mudar lá. Colors: TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;
    Count: Integer;
    Colors, OldColors: PColor;
  end;

  { THyePeriodButton }

  THyePeriodButton = class(TBitBtn)
  private
    FThemeIcon: TColor;     // o que o tema pôs em IconColor; clNone: nada
    FPopupMenu: TPopupMenu;
    FStartDatePicker: TCustomControl;   // TDateTimePicker ou TDateEdit
    FEndDatePicker: TCustomControl;
    FStartDate: TDate;
    FEndDate: TDate;
    FIconColor: TColor;
    FGlyphChange: TNotifyEvent;   // o OnChange do Glyph, trocado enquanto ele é o calendário
    FUserImages: TCustomImageList;   // Images e Glyph trocados pelo calendário de IconColor
    FUserIndexes: array[0..3] of Integer;
    FUserGlyph: TBitmap;
    FMenuPeriods: TStringList;
    FShowFuturePeriods: Boolean;
    FAllowClear: Boolean;
    FOnPeriodSelected: TPeriodSelectedEvent;
    FOnDatesCleared: TNotifyEvent;
    function GetMenuPeriods: TStrings;
    procedure SetMenuPeriods(const Value: TStrings);
    procedure MenuPeriodsChange(Sender: TObject);
    procedure MenuItemClick(Sender: TObject);
    procedure ClearItemClick(Sender: TObject);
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
    function OwnsGlyph: Boolean;
    procedure GlyphModified(Sender: TObject);
    function IsGlyphStored: Boolean;
    procedure KeepUserImage;
    procedure RestoreUserImage;
    procedure UpdateIcon;
    procedure DrawCalendar(AColor: TColor);
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  protected
    // Usados pelo THyeDateRangeEdit.
    function IsMenuPeriodsStored: Boolean;
    procedure DoClear(AOption: TClearOption); virtual;
    procedure CreateWnd; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure ScaleFontsPPI(const AToPPI: Integer; const AProportion: Double); override;
    procedure ApplyPeriod(PeriodType: TPeriodType); virtual;
    // Esvaziam os campos. Funcionam mesmo com AllowClear = False.
    procedure ClearStartDate;
    procedure ClearEndDate;
    procedure ClearDates;
    // O período visto do dia AToday. Separador: só o próprio dia.
    class function PeriodRange(PeriodType: TPeriodType; AToday: TDate): TDateRange;
  published
    { Aceitam TDateTimePicker e TDateEdit. Outro tipo de controle dá erro. TDateTimePicker com a
      caixa desmarcada (ShowCheckBox) é campo vazio; aplicar um período marca a caixa. }
    property StartDatePicker: TCustomControl read FStartDatePicker write SetStartDatePicker;
    property EndDatePicker: TCustomControl read FEndDatePicker write SetEndDatePicker;
    { Com os campos ligados, são as datas deles, e campo vazio vale 0. Atribuir 0 esvazia o campo;
      data fora de MinDate e MaxDate do campo vai para o limite. }
    property StartDate: TDate read GetStartDate write SetStartDate stored IsStartDateStored;
    property EndDate: TDate read GetEndDate write SetEndDate stored IsEndDateStored;
    // clDefault: usa Images/Glyph; sem eles, calendário na cor do texto.
    property IconColor: TColor read FIconColor write SetIconColor default clDefault;
    property Glyph stored IsGlyphStored;
    { Os períodos do menu, um por linha e na ordem em que aparecem, pelo nome em TPeriodType
      (ptMesAtual). Um traço é uma linha separadora. Vazia: o menu padrão. }
    property MenuPeriods: TStrings read GetMenuPeriods write SetMenuPeriods stored IsMenuPeriodsStored;
    // Acrescenta ao menu os períodos futuros. ApplyPeriod os aceita de qualquer jeito.
    property ShowFuturePeriods: Boolean read FShowFuturePeriods write FShowFuturePeriods default False;
    // Permite limpar os campos pelo menu.
    property AllowClear: Boolean read FAllowClear write FAllowClear default False;
    property OnPeriodSelected: TPeriodSelectedEvent read FOnPeriodSelected write FOnPeriodSelected;
    // Depois de limpar uma das datas ou as duas.
    property OnDatesCleared: TNotifyEvent read FOnDatesCleared write FOnDatesCleared;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyeperiodbutton_icons.res}

resourcestring
  rsHoje = 'Hoje';
  rsOntem = 'Ontem';
  rsSemanaAtual = 'Semana atual';
  rsSemanaAnterior = 'Semana anterior';
  rsUltimos15Dias = 'Últimos 15 dias';
  rsMesAtual = 'Mês atual';
  rsMesAnterior = 'Mês anterior';
  rsTrimestreAtual = 'Trimestre atual';
  rsTrimestreAnterior = 'Trimestre anterior';
  rsSemestreAtual = 'Semestre atual';
  rsSemestreAnterior = 'Semestre anterior';
  rsAnoAtual = 'Ano atual';
  rsAnoAnterior = 'Ano anterior';
  rsUltimos7Dias = 'Últimos 7 dias';
  rsUltimos30Dias = 'Últimos 30 dias';
  rsUltimos90Dias = 'Últimos 90 dias';
  rsUltimos12Meses = 'Últimos 12 meses';
  rsMesAteHoje = 'Mês atual até hoje';
  rsAnoAteHoje = 'Ano atual até hoje';
  rsPrimeiraQuinzena = '1ª quinzena do mês';
  rsSegundaQuinzena = '2ª quinzena do mês';
  rsBimestreAtual = 'Bimestre atual';
  rsBimestreAnterior = 'Bimestre anterior';
  rsMesmoMesAnoAnterior = 'Mesmo mês do ano anterior';
  rsAmanha = 'Amanhã';
  rsProximaSemana = 'Próxima semana';
  rsProximos7Dias = 'Próximos 7 dias';
  rsProximos15Dias = 'Próximos 15 dias';
  rsProximos30Dias = 'Próximos 30 dias';
  rsProximoMes = 'Próximo mês';
  rsLimparInicial = 'Limpar data inicial';
  rsLimparFinal = 'Limpar data final';
  rsLimparAsDuas = 'Limpar as duas datas';
  rsCampoInvalido = '%s: ligue um TDateTimePicker ou um TDateEdit. %s é %s.';
  rsPeriodoInvalido = '%s: não existe o período "%s". Use os nomes de TPeriodType, como ptMesAtual, ou um traço.';

const
  // nil: linha separadora.
  PERIOD_CAPTIONS: array[TPeriodType] of PResStringRec = (
    @rsHoje, @rsOntem, nil, @rsSemanaAtual, @rsSemanaAnterior, nil, @rsUltimos15Dias, @rsMesAtual,
    @rsMesAnterior, nil, @rsTrimestreAtual, @rsTrimestreAnterior, nil, @rsSemestreAtual,
    @rsSemestreAnterior, nil, @rsAnoAtual, @rsAnoAnterior, @rsUltimos7Dias, @rsUltimos30Dias,
    @rsUltimos90Dias, @rsUltimos12Meses, @rsMesAteHoje, @rsAnoAteHoje, @rsPrimeiraQuinzena,
    @rsSegundaQuinzena, @rsBimestreAtual, @rsBimestreAnterior, @rsMesmoMesAnoAnterior, @rsAmanha,
    @rsProximaSemana, @rsProximos7Dias, @rsProximos15Dias, @rsProximos30Dias, @rsProximoMes);

  // O menu padrão. Os futuros vêm depois destes, na ordem do tipo. Qualquer ptSeparator serve de linha.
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

  CLEAR_CAPTIONS: array[TClearOption] of PResStringRec = (
    @rsLimparInicial, @rsLimparFinal, @rsLimparAsDuas);

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyePeriodButton]);
end;

function PeriodName(APeriod: TPeriodType): string;
begin
  if PERIOD_CAPTIONS[APeriod] = nil then
    Result := '-'
  else
    Result := GetEnumName(TypeInfo(TPeriodType), Ord(APeriod));
end;

function FindPeriod(const AName: string; out APeriod: TPeriodType): Boolean;
var
  Value: Integer;
begin
  if Trim(AName) = '-' then
    Value := Ord(ptSeparator1)
  else
    Value := GetEnumValue(TypeInfo(TPeriodType), Trim(AName));
  Result := Value >= 0;
  if Result then
    APeriod := TPeriodType(Value);
end;

function DefaultMenu: string;
var
  Period: TPeriodType;
begin
  Result := '';
  for Period in MENU_ORDER do
    Result := Result + PeriodName(Period) + LineEnding;
end;

{ THyePeriodButton }

// O tema em uso; Colors = nil se não há.
procedure QueryTheme(out AMessage: THyeThemeMessage);
var
  Hub: TComponent;
begin
  AMessage := Default(THyeThemeMessage);
  AMessage.Name := 'HyeThemeColors';
  Hub := Application.FindComponent('HyeThemeHub');
  if Assigned(Hub) then
    Hub.DispatchStr(AMessage);
end;

{ A cor para uma propriedade que segue o tema. A que não está no padrão, nem foi posta pelo tema
  (ALast), é do programador e fica. }
function FollowTheme(const AMessage: THyeThemeMessage; ACurrent, ADefault: TColor; AIndex: Integer; var ALast: TColor): TColor;
begin
  Result := ACurrent;
  if (ACurrent <> ADefault) and ((ALast = clNone) or (ACurrent <> ALast)) then
    ALast := clNone
  else if Assigned(AMessage.Colors) and (AIndex < AMessage.Count) then
  begin
    ALast := AMessage.Colors[AIndex];
    Result := ALast;
  end
  else
  begin
    ALast := clNone;
    Result := ADefault;
  end;
end;

constructor THyePeriodButton.Create(AOwner: TComponent);
var
  Theme: THyeThemeMessage;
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

  FMenuPeriods := TStringList.Create;
  FMenuPeriods.Text := DefaultMenu;
  FMenuPeriods.OnChange := @MenuPeriodsChange;
  FThemeIcon := clNone;
  QueryTheme(Theme);
  if Assigned(Theme.Colors) then
    ThemeChanged(Theme);
end;

// Com tema, o calendário na cor da marca fica no lugar da imagem do botão, que volta sem ele.
procedure THyePeriodButton.ThemeChanged(var Message: THyeThemeMessage);
begin
  Message.Handled := True;
  IconColor := FollowTheme(Message, IconColor, clDefault, 0, FThemeIcon);
end;

destructor THyePeriodButton.Destroy;
begin
  FreeAndNil(FMenuPeriods);
  FreeAndNil(FUserGlyph);
  inherited Destroy;
end;

{ ---------------------------------------------------------------- Menu }

function THyePeriodButton.GetMenuPeriods: TStrings;
begin
  Result := FMenuPeriods;
end;

// Confere antes de copiar: com um nome errado, fica a lista anterior.
procedure THyePeriodButton.SetMenuPeriods(const Value: TStrings);
begin
  MenuPeriodsChange(Value);
  if Trim(Value.Text) = '' then
    FMenuPeriods.Text := DefaultMenu
  else
    FMenuPeriods.Assign(Value);
end;

// Ao carregar o form, nome desconhecido é ignorado: pode ser de uma versão mais nova.
procedure THyePeriodButton.MenuPeriodsChange(Sender: TObject);
var
  Line: string;
  Period: TPeriodType;
begin
  // Dentro do THyeDateRangeEdit, quem carrega é o dono.
  if (csLoading in ComponentState) or (Assigned(Owner) and (csLoading in Owner.ComponentState)) then
    Exit;
  for Line in TStrings(Sender) do
    if (Trim(Line) <> '') and not FindPeriod(Line, Period) then
      raise EComponentError.CreateFmt(rsPeriodoInvalido, [Name, Trim(Line)]);
end;

function THyePeriodButton.IsMenuPeriodsStored: Boolean;
begin
  Result := (Trim(FMenuPeriods.Text) <> '') and (FMenuPeriods.Text <> DefaultMenu);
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
  if AComponent = FUserImages then
    FUserImages := nil;
end;

procedure THyePeriodButton.Click;
var
  P: TPoint;
begin
  inherited Click;
  P := ClientToScreen(Types.Point(0, Height));
  FPopupMenu.Popup(P.X, P.Y);
end;

{ Monta o menu a cada abertura, com os textos no idioma atual. Marca o período que está nos
  campos e só deixa limpar o que está preenchido. }
procedure THyePeriodButton.MenuPopup(Sender: TObject);
var
  Shown: set of TPeriodType;
  LinePending, Found: Boolean;
  Period: TPeriodType;
  Line: string;
  Clear: TClearOption;

  // Linha separadora só entre dois itens: no começo, no fim ou repetida, ela não aparece.
  function AddItem(ACaption: PResStringRec; ATag: Integer; AOnClick: TNotifyEvent): TMenuItem;
  begin
    if LinePending and (FPopupMenu.Items.Count > 0) then
      FPopupMenu.Items.AddSeparator;
    LinePending := False;
    Result := TMenuItem.Create(FPopupMenu);
    Result.Caption := LoadResString(ACaption);
    Result.Tag := ATag;
    Result.OnClick := AOnClick;
    FPopupMenu.Items.Add(Result);
  end;

  procedure AddPeriod(APeriod: TPeriodType);
  var
    Item: TMenuItem;
    R: TDateRange;
  begin
    if PERIOD_CAPTIONS[APeriod] = nil then
      LinePending := True
    else if not (APeriod in Shown) then
    begin
      Include(Shown, APeriod);
      Item := AddItem(PERIOD_CAPTIONS[APeriod], Ord(APeriod), @MenuItemClick);
      // Dois períodos podem dar as mesmas datas: fica marcado só o primeiro.
      R := PeriodRange(APeriod, Date);
      Item.Checked := not Found and (R.DataInicio = StartDate) and (R.DataFim = EndDate);
      Found := Found or Item.Checked;
    end;
  end;

begin
  FPopupMenu.Items.Clear;
  Shown := [];
  LinePending := False;
  Found := False;

  if Trim(FMenuPeriods.Text) = '' then
    for Period in MENU_ORDER do
      AddPeriod(Period)
  else
    for Line in FMenuPeriods do
      if FindPeriod(Line, Period) then
        AddPeriod(Period);

  if FShowFuturePeriods then
  begin
    LinePending := True;
    for Period := Low(TFuturePeriod) to High(TFuturePeriod) do
      AddPeriod(Period);
  end;

  if FAllowClear then
  begin
    LinePending := True;
    for Clear := Low(TClearOption) to High(TClearOption) do
      AddItem(CLEAR_CAPTIONS[Clear], Ord(Clear), @ClearItemClick).Enabled :=
        ((Clear <> coEndDate) and (StartDate <> 0)) or ((Clear <> coStartDate) and (EndDate <> 0));
  end;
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

procedure THyePeriodButton.DoClear(AOption: TClearOption);
begin
  if AOption <> coEndDate then
    StartDate := 0;
  if AOption <> coStartDate then
    EndDate := 0;
  if Assigned(FOnDatesCleared) then
    FOnDatesCleared(Self);
end;

procedure THyePeriodButton.ApplyPeriod(PeriodType: TPeriodType);
var
  R: TDateRange;
begin
  if PERIOD_CAPTIONS[PeriodType] = nil then
    Exit;
  R := PeriodRange(PeriodType, Date);
  StartDate := R.DataInicio;
  EndDate := R.DataFim;
  // As datas que ficaram nos campos: MinDate e MaxDate podem ter encurtado o período.
  if Assigned(FOnPeriodSelected) then
    FOnPeriodSelected(Self, PeriodType, StartDate, EndDate);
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

// Dispara o OnChange do campo, como o TDateEdit faz sozinho.
procedure SetPickerValue(APicker: TDateTimePicker; AValue: TDateTime);
var
  Options: TDateTimePickerOptions;
begin
  Options := APicker.Options;
  APicker.Options := Options + [dtpoDoChangeOnSetDateTime];
  try
    APicker.DateTime := AValue;
  finally
    APicker.Options := Options;
  end;
end;

procedure ClearField(AField: TCustomControl);
begin
  if AField is TDateEdit then
    TDateEdit(AField).Date := EditBtn.NullDate
  else if AField is TDateTimePicker then
  begin
    SetPickerValue(TDateTimePicker(AField), DateTimePicker.NullDate);
    TDateTimePicker(AField).Checked := False;   // só vale com ShowCheckBox
  end;
end;

{ ADate dentro de MinDate e MaxDate do campo. O TDateTimePicker já faz isso sozinho; o TDateEdit
  gera exceção. }
function LimitDate(AField: TCustomControl; ADate: TDate): TDate;
var
  First, Last: TDate;
begin
  Result := ADate;
  if AField is TDateEdit then
  begin
    First := DateOf(TDateEdit(AField).MinDate);
    Last := DateOf(TDateEdit(AField).MaxDate);
    if Last <= First then   // sem limites
      Exit;
  end
  else if AField is TDateTimePicker then
  begin
    First := DateOf(TDateTimePicker(AField).MinDate);
    Last := DateOf(TDateTimePicker(AField).MaxDate);
  end
  else
    Exit;
  if Result > Last then
    Result := Last;
  if Result < First then
    Result := First;
end;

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
    Picker.Checked := True;
    if Picker.Kind in [dtkTime, dtkDateTime] then
      SetPickerValue(Picker, ComposeDateTime(ADate, ATime))
    else if Picker.DateIsNull then
      SetPickerValue(Picker, ADate)
    else
      SetPickerValue(Picker, ComposeDateTime(ADate, Picker.DateTime));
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

// A data do campo ligado, ou 0 se ele está vazio. Sem campo, é ADefault.
function FieldDate(AField: TCustomControl; ADefault: TDate): TDate;
begin
  if AField = nil then
    Result := ADefault
  else if AField is TDateEdit then
    Result := EditDate(TDateEdit(AField))
  else if TDateTimePicker(AField).DateIsNull or not TDateTimePicker(AField).Checked then
    Result := 0
  else
    Result := DateOf(TDateTimePicker(AField).Date);
end;

function THyePeriodButton.GetStartDate: TDate;
begin
  Result := FieldDate(FStartDatePicker, FStartDate);
end;

function THyePeriodButton.GetEndDate: TDate;
begin
  Result := FieldDate(FEndDatePicker, FEndDate);
end;

procedure THyePeriodButton.SetStartDate(const Value: TDate);
begin
  FStartDate := DateOf(Value);
  // Ao carregar o form, vale a data do campo, não a que ficou gravada no botão.
  if csLoading in ComponentState then
    Exit;
  if FStartDate = 0 then
    ClearField(FStartDatePicker)
  else
  begin
    FStartDate := LimitDate(FStartDatePicker, FStartDate);
    SetFieldDate(FStartDatePicker, FStartDate, 0);
  end;
end;

procedure THyePeriodButton.SetEndDate(const Value: TDate);
begin
  FEndDate := DateOf(Value);
  if csLoading in ComponentState then
    Exit;
  if FEndDate = 0 then
    ClearField(FEndDatePicker)
  else
  begin
    FEndDate := LimitDate(FEndDatePicker, FEndDate);
    SetFieldDate(FEndDatePicker, FEndDate, EncodeTime(23, 59, 59, 0));
  end;
end;

procedure THyePeriodButton.SetPicker(var AField: TCustomControl; AValue: TCustomControl);
var
  Old: TCustomControl;
begin
  if AField = AValue then
    Exit;
  if Assigned(AValue) and not (AValue is TDateTimePicker) and not (AValue is TDateEdit) then
    raise EComponentError.CreateFmt(rsCampoInvalido,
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

{ O Glyph atual é o calendário desenhado aqui. Vale enquanto o aviso de mudança dele for
  GlyphModified: atribuir outra imagem desfaz isso, e mexer no próprio bitmap, como faz o
  Object Inspector, passa por GlyphModified. }
function THyePeriodButton.OwnsGlyph: Boolean;
var
  Current, Own: TNotifyEvent;
begin
  Current := Glyph.OnChange;
  Own := @GlyphModified;
  Result := (TMethod(Current).Code = TMethod(Own).Code) and (TMethod(Current).Data = TMethod(Own).Data);
end;

procedure THyePeriodButton.GlyphModified(Sender: TObject);
begin
  TBitmap(Sender).OnChange := FGlyphChange;
  if Assigned(FGlyphChange) then
    FGlyphChange(Sender);
end;

function THyePeriodButton.IsGlyphStored: Boolean;
begin
  Result := not OwnsGlyph and Assigned(Glyph) and not Glyph.Empty;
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

// Com outro PPI, o calendário tem outro tamanho.
procedure THyePeriodButton.ScaleFontsPPI(const AToPPI: Integer; const AProportion: Double);
begin
  inherited ScaleFontsPPI(AToPPI, AProportion);
  if HandleAllocated and OwnsGlyph then
    UpdateIcon;
end;

// Na LCL, Images e Glyph se excluem, e trocar o Glyph também apaga os índices.
procedure THyePeriodButton.KeepUserImage;
begin
  FUserImages := Images;
  FreeAndNil(FUserGlyph);
  if FUserImages = nil then
  begin
    FUserGlyph := TBitmap.Create;
    FUserGlyph.Assign(Glyph);
    Exit;
  end;
  FUserIndexes[0] := ImageIndex;
  FUserIndexes[1] := DisabledImageIndex;
  FUserIndexes[2] := HotImageIndex;
  FUserIndexes[3] := PressedImageIndex;
  Images := nil;
  FUserImages.FreeNotification(Self);   // Images := nil desfez a dele
end;

procedure THyePeriodButton.RestoreUserImage;
begin
  if Assigned(FUserGlyph) then
    Glyph := FUserGlyph;
  if Assigned(FUserImages) then
  begin
    Images := FUserImages;
    ImageIndex := FUserIndexes[0];
    DisabledImageIndex := FUserIndexes[1];
    HotImageIndex := FUserIndexes[2];
    PressedImageIndex := FUserIndexes[3];
  end;
  FUserImages := nil;
  FreeAndNil(FUserGlyph);
end;

procedure THyePeriodButton.UpdateIcon;

  function HasImage: Boolean;
  begin
    Result := Assigned(Images) or (not OwnsGlyph and not Glyph.Empty);
  end;

begin
  if (FIconColor = clDefault) and OwnsGlyph and not Assigned(Images) then
    RestoreUserImage;
  if HasImage then
  begin
    if (FIconColor = clDefault) or (csDesigning in ComponentState) then
      Exit;
    KeepUserImage;
  end;
  if FIconColor = clDefault then
    DrawCalendar(clBtnText)
  else
    DrawCalendar(FIconColor);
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
    FGlyphChange := Glyph.OnChange;
    Glyph.OnChange := @GlyphModified;
  finally
    Bmp.Free;
  end;
end;

end.
