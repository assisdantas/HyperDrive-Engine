unit HyeDateRangeEdit;

{ THyeDateRangeEdit: intervalo de datas pronto, com dois TDateTimePicker e um THyePeriodButton.

    HyeDateRangeEdit1.ApplyPeriod(ptMesAtual);
    ...
    HyeDateRangeEdit1.CheckRange;   // erro se falta uma data ou se elas estão trocadas
    Query.ParamByName('INICIO').AsDateTime := HyeDateRangeEdit1.StartDate;

  Os períodos, os limites e a leitura das datas são os do THyePeriodButton. Aqui ficam a posição
  dos três, um só OnChange por mudança e a conferência do intervalo.

  O nome não é THyeDateRange porque esse já é o do registro de datas do THyePeriodButton.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, LCLType, Controls, Graphics, ExtCtrls, StdCtrls, DateTimePicker, HyePeriodButton;

type
  // Intervalo recusado por CheckRange. A mensagem pode ser mostrada ao usuário.
  EHyeDateRange = class(Exception);

  { THyeDateRangeEdit }

  THyeDateRangeEdit = class(TCustomPanel)
  private
    FStartField: TDateTimePicker;
    FEndField: TDateTimePicker;
    FButton: THyePeriodButton;
    FLabel: TLabel;
    FChanging: Integer;        // mudança em andamento: o OnChange espera o fim dela
    FShownStart: TDate;        // as datas do último OnChange
    FShownEnd: TDate;
    FOnChange: TNotifyEvent;
    procedure FieldChange(Sender: TObject);
    procedure FieldKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function GetStartDate: TDate;
    function GetEndDate: TDate;
    procedure SetStartDate(const AValue: TDate);
    procedure SetEndDate(const AValue: TDate);
    function GetMenuPeriods: TStrings;
    procedure SetMenuPeriods(const AValue: TStrings);
    function IsMenuPeriodsStored: Boolean;
    function GetShowFuturePeriods: Boolean;
    procedure SetShowFuturePeriods(const AValue: Boolean);
    function GetAllowClear: Boolean;
    procedure SetAllowClear(const AValue: Boolean);
    function GetIconColor: TColor;
    procedure SetIconColor(const AValue: TColor);
    function IsStartDateStored: Boolean;
    function IsEndDateStored: Boolean;
    function GetInverted: Boolean;
    procedure BeginChange;
    procedure EndChange;
  protected
    class function GetControlClassDefaultSize: TSize; override;
    procedure AlignControls(AControl: TControl; var ARemaining: TRect); override;
    procedure CalculatePreferredSize(var AWidth, AHeight: Integer; AThemeSpace: Boolean); override;
    procedure CreateWnd; override;
    procedure EnabledChanged; override;
    // Os controles internos não vão para o .lfm.
    procedure GetChildren(AProc: TGetChildProc; ARoot: TComponent); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    // Vai para a data inicial. Serve também ao FocusControl de um TLabel.
    procedure SetFocus; override;

    procedure ApplyPeriod(APeriod: TPeriodType);
    // As duas de uma vez, com um só OnChange. 0 esvazia.
    procedure SetRange(const AStart, AEnd: TDate);
    procedure Clear;
    { Gera EHyeDateRange, com o foco no campo a corrigir, se a data inicial é maior que a final ou
      se falta uma data. Com AllowClear, campo vazio é aceito. }
    procedure CheckRange;
    // A data inicial é maior que a final. Os campos ficam em vermelho.
    property Inverted: Boolean read GetInverted;

    // Os três controles, para o que não está aqui: limites, formato, cor.
    property StartField: TDateTimePicker read FStartField;
    property EndField: TDateTimePicker read FEndField;
    property Button: THyePeriodButton read FButton;
  published
    // Sem hora. Campo vazio vale 0. Para coluna com hora, filtre por "< EndDate + 1".
    property StartDate: TDate read GetStartDate write SetStartDate stored IsStartDateStored;
    property EndDate: TDate read GetEndDate write SetEndDate stored IsEndDateStored;
    // Como em THyePeriodButton.
    property MenuPeriods: TStrings read GetMenuPeriods write SetMenuPeriods stored IsMenuPeriodsStored;
    property ShowFuturePeriods: Boolean read GetShowFuturePeriods write SetShowFuturePeriods default False;
    property IconColor: TColor read GetIconColor write SetIconColor default clDefault;
    // Permite deixar as datas vazias, pelo menu e pela tecla Delete.
    property AllowClear: Boolean read GetAllowClear write SetAllowClear default False;
    // Uma vez por mudança: escolher um período, que muda as duas datas, dispara uma vez só.
    property OnChange: TNotifyEvent read FOnChange write FOnChange;

    property Align;
    property Anchors;
    // Com False, os campos dividem a largura que o componente tiver.
    property AutoSize default True;
    property BorderSpacing;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property Visible;
    property OnEnter;
    property OnExit;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyedaterangeedit_icons.res}

resourcestring
  rsAte = 'até';
  rsFaltaInicial = 'Informe a data inicial.';
  rsFaltaFinal = 'Informe a data final.';
  rsInvertido = 'A data inicial (%s) é maior que a final (%s).';

const
  // A 96 DPI.
  GAP = 6;
  BUTTON_GAP = 4;

type

  { TRangeButton }

  // Avisa o dono do começo e do fim de cada mudança.
  TRangeButton = class(THyePeriodButton)
  private
    function Range: THyeDateRangeEdit;
  protected
    procedure DoClear(AOption: TClearOption); override;
  public
    procedure ApplyPeriod(PeriodType: TPeriodType); override;
  end;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeDateRangeEdit]);
end;

function TRangeButton.Range: THyeDateRangeEdit;
begin
  Result := Owner as THyeDateRangeEdit;
end;

procedure TRangeButton.ApplyPeriod(PeriodType: TPeriodType);
begin
  Range.BeginChange;
  try
    inherited ApplyPeriod(PeriodType);
  finally
    Range.EndChange;
  end;
end;

procedure TRangeButton.DoClear(AOption: TClearOption);
begin
  Range.BeginChange;
  try
    inherited DoClear(AOption);
  finally
    Range.EndChange;
  end;
end;

{ ---------------------------------------------------------------- THyeDateRangeEdit }

constructor THyeDateRangeEdit.Create(AOwner: TComponent);

  function NewField: TDateTimePicker;
  begin
    Result := TDateTimePicker.Create(Self);
    Result.ControlStyle := Result.ControlStyle + [csNoDesignSelectable];
    Result.AutoSize := False;
    Result.Kind := dtkDate;
    Result.TextForNullDate := '';
    Result.NullInputAllowed := False;
    Result.Date := NullDate;
    Result.Parent := Self;
    // Sem esta opção, esvaziar pela tecla N do TDateTimePicker não avisa.
    Result.Options := [dtpoDoChangeOnSetDateTime];
    Result.OnChange := @FieldChange;
    Result.OnKeyDown := @FieldKeyDown;
  end;

begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption, csAcceptsControls];
  BevelOuter := bvNone;
  TabStop := False;   // quem recebe o foco são os campos

  FStartField := NewField;
  FLabel := TLabel.Create(Self);
  FLabel.ControlStyle := FLabel.ControlStyle + [csNoDesignSelectable];
  FLabel.AutoSize := False;
  FLabel.Alignment := taCenter;
  FLabel.Layout := tlCenter;
  FLabel.Caption := rsAte;
  FLabel.Parent := Self;
  FEndField := NewField;
  FButton := TRangeButton.Create(Self);
  FButton.ControlStyle := FButton.ControlStyle + [csNoDesignSelectable];
  FButton.Parent := Self;
  FButton.StartDatePicker := FStartField;
  FButton.EndDatePicker := FEndField;

  with GetControlClassDefaultSize do
    SetInitialBounds(0, 0, CX, CY);
  AutoSize := True;
end;

class function THyeDateRangeEdit.GetControlClassDefaultSize: TSize;
begin
  Result.CX := 260;
  Result.CY := 23;
end;

procedure THyeDateRangeEdit.Loaded;
begin
  inherited Loaded;
  FShownStart := StartDate;
  FShownEnd := EndDate;
  FieldChange(nil);
end;

procedure THyeDateRangeEdit.GetChildren(AProc: TGetChildProc; ARoot: TComponent);
begin
end;

{ ---------------------------------------------------------------- Posição }

procedure THyeDateRangeEdit.CalculatePreferredSize(var AWidth, AHeight: Integer; AThemeSpace: Boolean);
var
  LabelWidth, LabelHeight, FieldWidth: Integer;
begin
  FieldWidth := 0;
  LabelWidth := 0;
  LabelHeight := 0;
  FStartField.GetPreferredSize(FieldWidth, AHeight, True, AThemeSpace);
  FLabel.GetPreferredSize(LabelWidth, LabelHeight, True, AThemeSpace);
  AWidth := 2 * FieldWidth + LabelWidth + 2 * Scale96ToFont(GAP) + Scale96ToFont(BUTTON_GAP) + AHeight;
end;

procedure THyeDateRangeEdit.AlignControls(AControl: TControl; var ARemaining: TRect);
var
  LabelWidth, LabelHeight, FieldWidth, X, H: Integer;
begin
  if FButton = nil then   // ainda no construtor
    Exit;
  H := ClientHeight;
  LabelWidth := 0;
  LabelHeight := 0;
  FLabel.GetPreferredSize(LabelWidth, LabelHeight, True);
  Inc(LabelWidth, 2 * Scale96ToFont(GAP));
  FieldWidth := Max(0, (ClientWidth - LabelWidth - Scale96ToFont(BUTTON_GAP) - H) div 2);
  FStartField.SetBounds(0, 0, FieldWidth, H);
  X := FieldWidth;
  FLabel.SetBounds(X, 0, LabelWidth, H);
  Inc(X, LabelWidth);
  FEndField.SetBounds(X, 0, FieldWidth, H);
  Inc(X, FieldWidth + Scale96ToFont(BUTTON_GAP));
  FButton.SetBounds(X, 0, H, H);
end;

// As medidas do TDateTimePicker só são certas com a janela criada.
procedure THyeDateRangeEdit.CreateWnd;
begin
  inherited CreateWnd;
  InvalidatePreferredSize;
  AdjustSize;
end;

procedure THyeDateRangeEdit.EnabledChanged;
begin
  inherited EnabledChanged;
  if FButton = nil then
    Exit;
  FStartField.Enabled := Enabled;
  FEndField.Enabled := Enabled;
  FLabel.Enabled := Enabled;
  FButton.Enabled := Enabled;
end;

procedure THyeDateRangeEdit.SetFocus;
begin
  FStartField.SetFocus;
end;

{ ---------------------------------------------------------------- Datas }

procedure THyeDateRangeEdit.BeginChange;
begin
  Inc(FChanging);
end;

procedure THyeDateRangeEdit.EndChange;
begin
  Dec(FChanging);
  FieldChange(nil);
end;

procedure THyeDateRangeEdit.FieldChange(Sender: TObject);

  procedure Mark(AField: TDateTimePicker);
  begin
    if Inverted then
      AField.Font.Color := clRed
    else
      AField.ParentFont := True;
  end;

begin
  if (FChanging > 0) or (FButton = nil) or ([csLoading, csDestroying] * ComponentState <> []) then
    Exit;
  Mark(FStartField);
  Mark(FEndField);
  if (StartDate = FShownStart) and (EndDate = FShownEnd) then
    Exit;
  FShownStart := StartDate;
  FShownEnd := EndDate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure THyeDateRangeEdit.FieldKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key <> VK_DELETE) or (Shift <> []) or not AllowClear then
    Exit;
  Key := 0;
  if Sender = FStartField then
    StartDate := 0
  else
    EndDate := 0;
end;

procedure THyeDateRangeEdit.ApplyPeriod(APeriod: TPeriodType);
begin
  FButton.ApplyPeriod(APeriod);
end;

procedure THyeDateRangeEdit.SetRange(const AStart, AEnd: TDate);
begin
  BeginChange;
  try
    FButton.StartDate := AStart;
    FButton.EndDate := AEnd;
  finally
    EndChange;
  end;
end;

procedure THyeDateRangeEdit.Clear;
begin
  SetRange(0, 0);
end;

function THyeDateRangeEdit.GetInverted: Boolean;
begin
  Result := (StartDate <> 0) and (EndDate <> 0) and (StartDate > EndDate);
end;

procedure THyeDateRangeEdit.CheckRange;

  procedure Refuse(AField: TDateTimePicker; const AMessage: string);
  begin
    if AField.CanSetFocus then
      AField.SetFocus;
    raise EHyeDateRange.Create(AMessage);
  end;

begin
  if not AllowClear and (StartDate = 0) then
    Refuse(FStartField, rsFaltaInicial);
  if not AllowClear and (EndDate = 0) then
    Refuse(FEndField, rsFaltaFinal);
  if Inverted then
    Refuse(FStartField, Format(rsInvertido, [DateToStr(StartDate), DateToStr(EndDate)]));
end;

function THyeDateRangeEdit.GetStartDate: TDate;
begin
  Result := FButton.StartDate;
end;

function THyeDateRangeEdit.GetEndDate: TDate;
begin
  Result := FButton.EndDate;
end;

// Ao carregar o form, uma data de cada vez e sem aviso.
procedure THyeDateRangeEdit.SetStartDate(const AValue: TDate);
begin
  if csLoading in ComponentState then
    FStartField.Date := Trunc(AValue)
  else
    SetRange(AValue, EndDate);
end;

procedure THyeDateRangeEdit.SetEndDate(const AValue: TDate);
begin
  if csLoading in ComponentState then
    FEndField.Date := Trunc(AValue)
  else
    SetRange(StartDate, AValue);
end;

function THyeDateRangeEdit.IsStartDateStored: Boolean;
begin
  Result := StartDate <> 0;
end;

function THyeDateRangeEdit.IsEndDateStored: Boolean;
begin
  Result := EndDate <> 0;
end;

{ ---------------------------------------------------------------- Botão }

function THyeDateRangeEdit.GetMenuPeriods: TStrings;
begin
  Result := FButton.MenuPeriods;
end;

procedure THyeDateRangeEdit.SetMenuPeriods(const AValue: TStrings);
begin
  FButton.MenuPeriods := AValue;
end;

function THyeDateRangeEdit.IsMenuPeriodsStored: Boolean;
begin
  Result := TRangeButton(FButton).IsMenuPeriodsStored;
end;

function THyeDateRangeEdit.GetShowFuturePeriods: Boolean;
begin
  Result := FButton.ShowFuturePeriods;
end;

procedure THyeDateRangeEdit.SetShowFuturePeriods(const AValue: Boolean);
begin
  FButton.ShowFuturePeriods := AValue;
end;

function THyeDateRangeEdit.GetAllowClear: Boolean;
begin
  Result := FButton.AllowClear;
end;

procedure THyeDateRangeEdit.SetAllowClear(const AValue: Boolean);
begin
  FButton.AllowClear := AValue;
  FStartField.NullInputAllowed := AValue;
  FEndField.NullInputAllowed := AValue;
end;

function THyeDateRangeEdit.GetIconColor: TColor;
begin
  Result := FButton.IconColor;
end;

procedure THyeDateRangeEdit.SetIconColor(const AValue: TColor);
begin
  FButton.IconColor := AValue;
end;

end.
