unit HyeNumberEdit;

{ THyeCurrencyEdit e THyeNumberEdit: campos de valor em reais e de número.

  O valor está em Value, do tipo Currency: exato, com até 4 casas. O texto formatado é só
  apresentação, e nunca é lido de volta. Com o foco, o campo mostra o número sem símbolo nem
  separador de milhar, para editar.

  O que o usuário digita ou cola só entra se for um número sem ambiguidade. '1.234,56' entra;
  '1.5' não, porque não dá para saber se é um e meio ou erro de digitação.

  Os separadores são os da aplicação (DefaultFormatSettings), como nas grades.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math, Controls, StdCtrls;

type

  { THyeCustomNumberEdit }

  THyeCustomNumberEdit = class(TCustomEdit)
  private
    FValue: Currency;
    FEmpty: Boolean;
    FDecimals: Integer;
    FMinValue: Currency;
    FMaxValue: Currency;
    FThousands: Boolean;
    FEditing: Boolean;     // tem o foco: texto sem símbolo nem milhar
    FTyped: Boolean;       // o texto foi mudado pelo usuário e ainda não está em FValue
    FUpdating: Boolean;    // o próprio componente está mudando o texto
    FLastText: string;     // último texto aceito
    function GetValue: Currency;
    function GetValueEmpty: Boolean;
    procedure SetValue(const AValue: Currency);
    procedure SetValueEmpty(const AValue: Boolean);
    procedure SetDecimals(const AValue: Integer);
    procedure SetMinValue(const AValue: Currency);
    procedure SetThousands(const AValue: Boolean);
    function AllowNegative: Boolean;
    function IsTyping(const AText: string): Boolean;
    function TryParse(AText: string; ANegative: Boolean; out AValue: Currency; out AEmpty: Boolean): Boolean;
    function FormatValue(AForEdit: Boolean): string;
    procedure ReadTyped(out AValue: Currency; out AEmpty: Boolean);
    procedure PutValue(const AValue: Currency; AEmpty: Boolean);
    procedure Commit;
    procedure ShowText(const AText: string);
    procedure ShowValue;
  protected
    function Symbol: string; virtual;
    procedure TextChanged; override;
    procedure RealSetText(const AValue: TCaption); override;
    procedure KeyPress(var Key: char); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EditingDone; override;
    procedure SetReadOnly(Value: Boolean); override;
    procedure Loaded; override;
    // Vazio não é gravado como 0.
    function IsValueStored: Boolean;
    // Separador de milhar.
    property ShowThousands: Boolean read FThousands write SetThousands;
  public
    constructor Create(AOwner: TComponent); override;

    { O valor. Campo vazio vale 0. Atribuir por código arredonda para Decimals e não passa por
      MinValue e MaxValue: um registro fora dos limites aparece como está. }
    property Value: Currency read GetValue write SetValue;
    // Se o campo está vazio, o que é diferente de ter 0.
    property ValueEmpty: Boolean read GetValueEmpty write SetValueEmpty;
    // Casas decimais, de 0 a 4.
    property Decimals: Integer read FDecimals write SetDecimals;
    { Limites do que o usuário digita: o que passar deles vai para o limite. MinValue só abaixo de
      zero aceita número negativo. MaxValue = 0 é sem máximo. }
    property MinValue: Currency read FMinValue write SetMinValue;
    property MaxValue: Currency read FMaxValue write FMaxValue;
    property Alignment default taRightJustify;
  published
    property Align;
    property Anchors;
    property AutoSelect;
    property AutoSize;
    property BorderSpacing;
    property BorderStyle;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property HideSelection;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ReadOnly;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property TextHint;
    property Visible;
    property OnChange;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnEditingDone;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
  end;

  { THyeCurrencyEdit }

  // Valor em dinheiro: R$ 1.234,56. Começa em zero.
  THyeCurrencyEdit = class(THyeCustomNumberEdit)
  private
    FCurrencySymbol: string;
    function IsSymbolStored: Boolean;
    procedure SetCurrencySymbol(const AValue: string);
  protected
    function Symbol: string; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Alignment;
    { Vazio volta a R$, porque texto vazio não é gravado no .lfm. Para um valor sem símbolo, use
      THyeNumberEdit com ShowThousands. }
    property CurrencySymbol: string read FCurrencySymbol write SetCurrencySymbol stored IsSymbolStored;
    property Decimals default 2;
    property MinValue;
    property MaxValue;
    property Value stored IsValueStored;
    property ValueEmpty default False;
  end;

  { THyeNumberEdit }

  // Código, quantidade ou percentual. Começa vazio e sem casas decimais.
  THyeNumberEdit = class(THyeCustomNumberEdit)
  private
    function GetAsInteger: Int64;
  public
    constructor Create(AOwner: TComponent); override;
    // Value sem as casas decimais.
    property AsInteger: Int64 read GetAsInteger;
  published
    property Alignment;
    property Decimals default 0;
    property MinValue;
    property MaxValue;
    property ShowThousands default False;
    property Value stored IsValueStored;
    property ValueEmpty default True;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyenumberedit_icons.res}

resourcestring
  rsValorInvalido = '%s: "%s" não é um valor válido.';

const
  REAL_SYMBOL = 'R$';
  MAX_DECIMALS = 4;      // as do tipo Currency
  MAX_DIGITS = 14;       // da parte inteira: cabe um CNPJ, e com as 4 casas ainda cabe em Currency
  POWER: array[0..MAX_DECIMALS] of Int64 = (1, 10, 100, 1000, 10000);

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeCurrencyEdit, THyeNumberEdit]);
end;

{ Currency é um Int64 com o valor multiplicado por 10000. As contas são feitas nele, sem passar por
  ponto flutuante. }

function ToRaw(const AValue: Currency): Int64;
begin
  Result := PInt64(@AValue)^;
end;

function FromRaw(const AValue: Int64): Currency;
begin
  Result := 0;
  PInt64(@Result)^ := AValue;
end;

// Meio arredonda para longe do zero: 0,125 vira 0,13.
function RoundCurrency(const AValue: Currency; ADecimals: Integer): Currency;
var
  Step, Rest, Raw: Int64;
begin
  Step := POWER[MAX_DECIMALS - ADecimals];
  Raw := ToRaw(AValue);
  Rest := Raw mod Step;
  Raw := Raw - Rest;
  if Abs(Rest) * 2 >= Step then
    Raw := Raw + Sign(Rest) * Step;
  Result := FromRaw(Raw);
end;

function DecimalChar: Char;
begin
  Result := DefaultFormatSettings.DecimalSeparator;
end;

// #0 se a aplicação não tem um separador de milhar que sirva.
function ThousandChar: Char;
begin
  Result := DefaultFormatSettings.ThousandSeparator;
  if not (Result in ['.', ',', ' ', '''']) or (Result = DecimalChar) then
    Result := #0;
end;

function OnlyDigits(const AText: string): Boolean;
var
  C: Char;
begin
  for C in AText do
    if not (C in ['0'..'9']) then
      Exit(False);
  Result := True;
end;

{ ---------------------------------------------------------------- THyeCustomNumberEdit }

constructor THyeCustomNumberEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption];   // o nome do componente não é um valor
  Alignment := taRightJustify;
end;

procedure THyeCustomNumberEdit.Loaded;
begin
  inherited Loaded;
  // Value pode ter sido lido antes de Decimals.
  FValue := RoundCurrency(FValue, FDecimals);
  ShowValue;
end;

function THyeCustomNumberEdit.Symbol: string;
begin
  Result := '';
end;

{ ---------------------------------------------------------------- Texto e valor }

function THyeCustomNumberEdit.FormatValue(AForEdit: Boolean): string;
var
  Raw: Int64;
  I: Integer;
begin
  if FEmpty then
    Exit('');
  Raw := ToRaw(FValue);
  Result := IntToStr(Abs(Raw div POWER[MAX_DECIMALS]));
  if FThousands and not AForEdit and (ThousandChar <> #0) then
  begin
    I := Length(Result) - 2;
    while I > 1 do
    begin
      Insert(ThousandChar, Result, I);
      Dec(I, 3);
    end;
  end;
  if FDecimals > 0 then
    Result := Result + DecimalChar
      + Copy(Format('%.4d', [Abs(Raw mod POWER[MAX_DECIMALS])]), 1, FDecimals);
  if not AForEdit and (Symbol <> '') then
    Result := Symbol + ' ' + Result;
  if Raw < 0 then
    Result := '-' + Result;
end;

// Um valor negativo posto por código também pode ser corrigido sem apagar tudo.
function THyeCustomNumberEdit.AllowNegative: Boolean;
begin
  Result := (FMinValue < 0) or (Copy(FLastText, 1, 1) = '-');
end;

// Se o texto pode ser um número que ainda está sendo digitado.
function THyeCustomNumberEdit.IsTyping(const AText: string): Boolean;
var
  S: string;
  P: Integer;
begin
  S := AText;
  if (S <> '') and (S[1] = '-') and AllowNegative then
    Delete(S, 1, 1);
  P := Pos(DecimalChar, S);
  if P = 0 then
    P := Length(S) + 1
  else if FDecimals = 0 then
    Exit(False);
  Result := (P - 1 <= MAX_DIGITS) and (Length(S) - P <= FDecimals)
    and OnlyDigits(Copy(S, 1, P - 1)) and OnlyDigits(Copy(S, P + 1, MaxInt));
end;

{ Lê um texto completo, com ou sem símbolo e milhar. Recusa o que teria mais de uma leitura ou
  perderia casas. }
function THyeCustomNumberEdit.TryParse(AText: string; ANegative: Boolean; out AValue: Currency;
  out AEmpty: Boolean): Boolean;
var
  Whole, Decimal: string;
  Negative: Boolean;
  P: Integer;

  procedure TakeSign;
  begin
    AText := Trim(AText);
    if not Negative and (AText <> '') and (AText[1] = '-') then
    begin
      Negative := True;
      AText := Trim(Copy(AText, 2, MaxInt));
    end;
  end;

  procedure TakeSymbol(const ASymbol: string);
  begin
    if (ASymbol <> '') and SameText(Copy(AText, 1, Length(ASymbol)), ASymbol) then
      Delete(AText, 1, Length(ASymbol));
  end;

begin
  Result := False;
  AValue := 0;
  Negative := False;
  // Espaço que não quebra, comum em texto copiado da web.
  AText := StringReplace(AText, #$C2#$A0, ' ', [rfReplaceAll]);
  AEmpty := Trim(AText) = '';
  if AEmpty then
    Exit(True);

  TakeSign;
  TakeSymbol(Symbol);
  TakeSymbol(REAL_SYMBOL);
  TakeSign;
  if Negative and not ANegative then
    Exit;

  P := Pos(DecimalChar, AText);
  if P = 0 then
    P := Length(AText) + 1;
  Whole := Copy(AText, 1, P - 1);
  Decimal := Copy(AText, P + 1, MaxInt);
  if Whole + Decimal = '' then
    Exit;

  // Milhar só em grupos de três: '1.234' é 1234, e '1.5' não é nada.
  if (ThousandChar <> #0) and (Pos(ThousandChar, Whole) > 0) then
  begin
    P := Length(Whole) - 3;
    while (P > 0) and (Whole[P] = ThousandChar) do
    begin
      Delete(Whole, P, 1);
      Dec(P, 4);
    end;
    // O primeiro grupo tem de 1 a 3 algarismos: nem '.234' nem '1234.567'.
    if (P > 0) or (P <= -3) then
      Exit;
  end;
  if not OnlyDigits(Whole) or not OnlyDigits(Decimal) then
    Exit;

  while (Whole <> '') and (Whole[1] = '0') do
    Delete(Whole, 1, 1);
  while (Decimal <> '') and (Decimal[Length(Decimal)] = '0') do
    SetLength(Decimal, Length(Decimal) - 1);
  if (Length(Whole) > MAX_DIGITS) or (Length(Decimal) > FDecimals) then
    Exit;
  Decimal := Copy(Decimal + '0000', 1, MAX_DECIMALS);
  AValue := FromRaw(StrToInt64('0' + Whole + Decimal));
  if Negative then
    AValue := -AValue;
  Result := True;
end;

// O que o usuário digitou, já dentro dos limites. Só um '-' ou uma vírgula ainda é vazio.
procedure THyeCustomNumberEdit.ReadTyped(out AValue: Currency; out AEmpty: Boolean);
begin
  if not TryParse(Text, True, AValue, AEmpty) then
  begin
    AValue := 0;
    AEmpty := True;
  end;
  if AEmpty then
    Exit;
  if AValue < FMinValue then
    AValue := FMinValue
  else if (FMaxValue <> 0) and (AValue > FMaxValue) then
    AValue := FMaxValue;
  AValue := RoundCurrency(AValue, FDecimals);
end;

procedure THyeCustomNumberEdit.Commit;
begin
  if not FTyped then
    Exit;
  ReadTyped(FValue, FEmpty);
  FTyped := False;
end;

procedure THyeCustomNumberEdit.ShowText(const AText: string);
var
  WasModified: Boolean;
begin
  WasModified := Modified;
  FUpdating := True;
  try
    Text := AText;
  finally
    FUpdating := False;
  end;
  FLastText := AText;
  Modified := WasModified;
end;

procedure THyeCustomNumberEdit.ShowValue;
begin
  if not (csLoading in ComponentState) then
    ShowText(FormatValue(FEditing));
end;

procedure THyeCustomNumberEdit.PutValue(const AValue: Currency; AEmpty: Boolean);
var
  OldValue: Currency;
  OldEmpty: Boolean;
begin
  OldValue := GetValue;
  OldEmpty := GetValueEmpty;
  FTyped := False;
  FEmpty := AEmpty;
  FValue := AValue;
  if csLoading in ComponentState then
    Exit;
  FValue := RoundCurrency(FValue, FDecimals);
  ShowValue;
  Modified := False;
  if (FValue <> OldValue) or (FEmpty <> OldEmpty) then
    Change;
end;

{ ---------------------------------------------------------------- Digitação }

procedure THyeCustomNumberEdit.TextChanged;
var
  Number: Currency;
  Empty: Boolean;
begin
  if FUpdating or (wcfCreatingHandle in FWinControlFlags)
    or ([csLoading, csDestroying] * ComponentState <> []) then
    Exit;
  { Colado, arrastado ou desfeito não passa por KeyPress: é conferido aqui. Um número completo
    fica no formato de edição; o resto não entra. }
  if not IsTyping(Text) then
  begin
    if not TryParse(Text, AllowNegative, Number, Empty) then
    begin
      ShowText(FLastText);
      SelStart := Length(FLastText);
      Beep;
      Exit;
    end;
    FValue := Number;
    FEmpty := Empty;
    ShowText(FormatValue(True));
    SelStart := Length(FLastText);
  end;
  FLastText := Text;
  FTyped := True;
  inherited TextChanged;
end;

procedure THyeCustomNumberEdit.KeyPress(var Key: char);
var
  S: string;
  Start: Integer;
begin
  inherited KeyPress(Key);
  if (Key < #32) or ReadOnly then
    Exit;
  // O ponto do teclado numérico também é a vírgula.
  if Key in ['.', ','] then
    Key := DecimalChar;
  S := Text;
  Start := SelStart;
  if (Key = DecimalChar) and (SelLength = 0) and (Copy(S, Start + 1, 1) = DecimalChar) then
  begin
    SelStart := Start + 1;   // já está ali: passa por cima
    Key := #0;
    Exit;
  end;
  Delete(S, Start + 1, SelLength);
  Insert(Key, S, Start + 1);
  if not IsTyping(S) then
    Key := #0;
end;

procedure THyeCustomNumberEdit.DoEnter;
begin
  FEditing := not ReadOnly;
  if FEditing then
    ShowValue;
  inherited DoEnter;
end;

procedure THyeCustomNumberEdit.DoExit;
begin
  Commit;
  FEditing := False;
  ShowValue;
  inherited DoExit;
end;

procedure THyeCustomNumberEdit.EditingDone;
begin
  if FTyped then
  begin
    Commit;
    ShowValue;
  end;
  inherited EditingDone;
end;

procedure THyeCustomNumberEdit.SetReadOnly(Value: Boolean);
begin
  inherited SetReadOnly(Value);
  if FEditing and Value then
  begin
    Commit;
    FEditing := False;
    ShowValue;
  end;
end;

// Text posto por código: ClearAllEdits e parecidos.
procedure THyeCustomNumberEdit.RealSetText(const AValue: TCaption);
var
  Number: Currency;
  Empty: Boolean;
begin
  if FUpdating then
    inherited RealSetText(AValue)
  else if TryParse(AValue, True, Number, Empty) then
    PutValue(Number, Empty)
  else
    raise EConvertError.CreateFmt(rsValorInvalido, [Name, AValue]);
end;

{ ---------------------------------------------------------------- Propriedades }

function THyeCustomNumberEdit.GetValue: Currency;
var
  Empty: Boolean;
begin
  if FTyped then
    ReadTyped(Result, Empty)
  else
    Result := FValue;
end;

function THyeCustomNumberEdit.IsValueStored: Boolean;
begin
  Result := not ValueEmpty;
end;

function THyeCustomNumberEdit.GetValueEmpty: Boolean;
var
  Number: Currency;
begin
  if FTyped then
    ReadTyped(Number, Result)
  else
    Result := FEmpty;
end;

procedure THyeCustomNumberEdit.SetValue(const AValue: Currency);
begin
  PutValue(AValue, False);
end;

procedure THyeCustomNumberEdit.SetValueEmpty(const AValue: Boolean);
begin
  if AValue then
    PutValue(0, True)
  else if ValueEmpty then
    PutValue(0, False);
end;

procedure THyeCustomNumberEdit.SetDecimals(const AValue: Integer);
var
  Number: Integer;
begin
  Number := EnsureRange(AValue, 0, MAX_DECIMALS);
  if FDecimals = Number then
    Exit;
  Commit;
  FDecimals := Number;
  if csLoading in ComponentState then
    Exit;
  FValue := RoundCurrency(FValue, FDecimals);
  ShowValue;
end;

procedure THyeCustomNumberEdit.SetMinValue(const AValue: Currency);
begin
  Commit;   // o que foi digitado valia com o limite anterior
  FMinValue := AValue;
end;

procedure THyeCustomNumberEdit.SetThousands(const AValue: Boolean);
begin
  if FThousands = AValue then
    Exit;
  Commit;
  FThousands := AValue;
  ShowValue;
end;

{ ---------------------------------------------------------------- THyeCurrencyEdit }

constructor THyeCurrencyEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCurrencySymbol := REAL_SYMBOL;
  FDecimals := 2;
  FThousands := True;
  ShowText(FormatValue(False));
end;

function THyeCurrencyEdit.Symbol: string;
begin
  Result := FCurrencySymbol;
end;

function THyeCurrencyEdit.IsSymbolStored: Boolean;
begin
  Result := FCurrencySymbol <> REAL_SYMBOL;
end;

procedure THyeCurrencyEdit.SetCurrencySymbol(const AValue: string);
var
  NewSymbol: string;
begin
  NewSymbol := Trim(AValue);
  if NewSymbol = '' then
    NewSymbol := REAL_SYMBOL;
  if FCurrencySymbol = NewSymbol then
    Exit;
  Commit;
  FCurrencySymbol := NewSymbol;
  ShowValue;
end;

{ ---------------------------------------------------------------- THyeNumberEdit }

constructor THyeNumberEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEmpty := True;
end;

function THyeNumberEdit.GetAsInteger: Int64;
begin
  Result := ToRaw(Value) div POWER[MAX_DECIMALS];
end;

end.
