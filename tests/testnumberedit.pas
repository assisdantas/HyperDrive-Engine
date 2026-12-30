unit TestNumberEdit;

{ THyeCurrencyEdit e THyeNumberEdit: formatação, digitação, colagem, limites e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, Windows, testregistry, HyeTestCase, HyeNumberEdit, HyeUtils;

type

  { TTestNumberEdit }

  TTestNumberEdit = class(THyeTestCase)
  private
    FMoney: THyeCurrencyEdit;
    FNumber: THyeNumberEdit;
    FOther: TEdit;
    FChanges: Integer;
    FSettings: TFormatSettings;
    FKeyDefault: Currency;
    procedure Changed(Sender: TObject);
    procedure ReadOnEditingDone(Sender: TObject);
    // Pelas mensagens do Windows, como o teclado faz.
    procedure TypeText(AEdit: TWinControl; const AText: string);
    // Troca a seleção pelo texto, como o colar faz, sem usar a área de transferência.
    procedure Paste(AEdit: TCustomEdit; const AText: string);
    procedure CheckPaste(const AText, AExpected: string);
    procedure CheckValue(const AMessage: string; AExpected, AValue: Currency);
    procedure AssignText;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure Defaults;
    procedure Formats;
    procedure RoundsHalfUp;
    procedure ExactValue;
    procedure FocusShowsPlainNumber;
    procedure Typing;
    procedure TypingRefusesLetters;
    procedure TypingDotIsComma;
    procedure TypingLimitsDecimals;
    procedure TypingNegative;
    procedure ValueWhileTyping;
    procedure EmptyIsNotZero;
    procedure OnlySignIsEmpty;
    procedure PasteAccepted;
    procedure PasteRefused;
    procedure PasteOtherSeparators;
    procedure LimitsOnTyping;
    procedure LimitsKeepAssigned;
    procedure LeavingKeepsValue;
    procedure NegativeAssignedCanBeEdited;
    procedure ChangesOnce;
    procedure EditingDoneHasValue;
    procedure TextByCode;
    procedure InvalidTextRaises;
    procedure WorksWithHyeUtils;
    procedure ReadOnlyKeepsFormat;
    procedure DecimalsChange;
    procedure Codes;
    procedure NameIsNotText;
    procedure NewHandle;
    procedure Streaming;
    procedure StreamingDefaults;
  end;

implementation

procedure TTestNumberEdit.SetUp;
begin
  FSettings := DefaultFormatSettings;
  DefaultFormatSettings.DecimalSeparator := ',';
  DefaultFormatSettings.ThousandSeparator := '.';
  inherited SetUp;
  FChanges := 0;
  FMoney := THyeCurrencyEdit.Create(FForm);
  FMoney.Parent := FForm;
  FNumber := THyeNumberEdit.Create(FForm);
  FNumber.Parent := FForm;
  FNumber.Top := 40;
  FOther := TEdit.Create(FForm);
  FOther.Parent := FForm;
  FOther.Top := 80;
  FForm.Show;
  FOther.SetFocus;
  Pump(2);
end;

procedure TTestNumberEdit.TearDown;
begin
  inherited TearDown;
  DefaultFormatSettings := FSettings;
end;

procedure TTestNumberEdit.Changed(Sender: TObject);
begin
  Inc(FChanges);
end;

procedure TTestNumberEdit.ReadOnEditingDone(Sender: TObject);
begin
  FKeyDefault := (Sender as THyeCustomNumberEdit).Value;
end;

procedure TTestNumberEdit.TypeText(AEdit: TWinControl; const AText: string);
var
  C: Char;
begin
  for C in AText do
    SendMessage(AEdit.Handle, WM_CHAR, Ord(C), 1);
end;

procedure TTestNumberEdit.Paste(AEdit: TCustomEdit; const AText: string);
var
  W: UnicodeString;
begin
  AEdit.SelectAll;
  W := UTF8Decode(AText);
  SendMessageW(AEdit.Handle, EM_REPLACESEL, 1, LPARAM(PWideChar(W)));
end;

procedure TTestNumberEdit.CheckValue(const AMessage: string; AExpected, AValue: Currency);
begin
  AssertEquals(AMessage, CurrToStr(AExpected), CurrToStr(AValue));
end;

procedure TTestNumberEdit.Defaults;
begin
  AssertEquals('R$ 0,00', FMoney.Text);
  AssertFalse(FMoney.ValueEmpty);
  AssertEquals('', FNumber.Text);
  AssertTrue(FNumber.ValueEmpty);
  AssertTrue('à direita', (FMoney.Alignment = taRightJustify) and (FNumber.Alignment = taRightJustify));
end;

procedure TTestNumberEdit.Formats;

  procedure Check(const AText: string; AValue: Currency);
  begin
    FMoney.Value := AValue;
    AssertEquals(AText, FMoney.Text);
  end;

begin
  Check('R$ 1,00', 1);
  Check('R$ 0,05', 0.05);
  Check('R$ 999,99', 999.99);
  Check('R$ 1.000,00', 1000);
  Check('R$ 123.456,78', 123456.78);
  Check('R$ 1.234.567,89', 1234567.89);
  Check('-R$ 0,50', -0.5);
  Check('-R$ 1.234,56', -1234.56);
  FMoney.CurrencySymbol := 'US$';
  AssertEquals('-US$ 1.234,56', FMoney.Text);
  FMoney.CurrencySymbol := '';
  AssertEquals('-R$ 1.234,56', FMoney.Text);
  FNumber.Value := 1234567;
  AssertEquals('1234567', FNumber.Text);
  FNumber.ShowThousands := True;
  AssertEquals('1.234.567', FNumber.Text);
  FNumber.Decimals := 4;
  AssertEquals('1.234.567,0000', FNumber.Text);
end;

procedure TTestNumberEdit.RoundsHalfUp;
begin
  FMoney.Value := 0.125;
  CheckValue('0,125', 0.13, FMoney.Value);
  FMoney.Value := 2.345;
  CheckValue('2,345', 2.35, FMoney.Value);
  FMoney.Value := -0.125;
  CheckValue('negativo', -0.13, FMoney.Value);
  FMoney.Value := 0.1249;
  CheckValue('para baixo', 0.12, FMoney.Value);
end;

procedure TTestNumberEdit.ExactValue;
var
  I: Integer;
  Total: Currency;
begin
  Total := 0;
  for I := 1 to 1000 do
  begin
    FMoney.Text := 'R$ 0,10';
    Total := Total + FMoney.Value;
  end;
  CheckValue('mil vezes dez centavos', 100, Total);
  FMoney.Text := '99999999999999,99';
  AssertEquals('R$ 99.999.999.999.999,99', FMoney.Text);
end;

procedure TTestNumberEdit.FocusShowsPlainNumber;
begin
  FMoney.Value := 1234.5;
  FMoney.SetFocus;
  AssertEquals('1234,50', FMoney.Text);
  AssertEquals('tudo selecionado', '1234,50', FMoney.SelText);
  FOther.SetFocus;
  AssertEquals('R$ 1.234,50', FMoney.Text);
end;

procedure TTestNumberEdit.Typing;
begin
  FMoney.SetFocus;
  TypeText(FMoney, '1500,5');
  AssertEquals('1500,5', FMoney.Text);
  FOther.SetFocus;
  AssertEquals('R$ 1.500,50', FMoney.Text);
  CheckValue('valor', 1500.5, FMoney.Value);
end;

procedure TTestNumberEdit.TypingRefusesLetters;
begin
  FNumber.SetFocus;
  TypeText(FNumber, '1a2-3,4 e');
  AssertEquals('1234', FNumber.Text);
end;

procedure TTestNumberEdit.TypingDotIsComma;
begin
  FMoney.SetFocus;
  TypeText(FMoney, '10.50');
  AssertEquals('10,50', FMoney.Text);
  FMoney.SelStart := 2;
  TypeText(FMoney, ',7');
  AssertEquals('passa por cima da vírgula que já existe', 3, FMoney.SelStart);
  AssertEquals('10,50', FMoney.Text);
end;

procedure TTestNumberEdit.TypingLimitsDecimals;
begin
  FMoney.SetFocus;
  TypeText(FMoney, '1,239');
  AssertEquals('1,23', FMoney.Text);
  FMoney.SelStart := 0;
  TypeText(FMoney, '9');
  AssertEquals('antes da vírgula ainda cabe', '91,23', FMoney.Text);
  FNumber.SetFocus;
  TypeText(FNumber, '12345678901234567890');
  AssertEquals('12345678901234', FNumber.Text);
end;

procedure TTestNumberEdit.TypingNegative;
begin
  FMoney.SetFocus;
  TypeText(FMoney, '-5');
  AssertEquals('sem mínimo negativo', '5', FMoney.Text);
  FMoney.MinValue := -100;
  FMoney.SelectAll;
  TypeText(FMoney, '-5');
  FOther.SetFocus;
  CheckValue('negativo', -5, FMoney.Value);
  AssertEquals('-R$ 5,00', FMoney.Text);
end;

// Botão Default e OnChange leem o valor com o foco ainda no campo.
procedure TTestNumberEdit.ValueWhileTyping;
begin
  FMoney.SetFocus;
  TypeText(FMoney, '12,3');
  CheckValue('durante', 12.3, FMoney.Value);
  AssertEquals('ler não mexe no texto', '12,3', FMoney.Text);
end;

procedure TTestNumberEdit.EmptyIsNotZero;
begin
  FMoney.Value := 10;
  FMoney.SetFocus;
  TypeText(FMoney, #8);
  AssertEquals('', FMoney.Text);
  AssertTrue('durante', FMoney.ValueEmpty);
  FOther.SetFocus;
  AssertTrue('depois', FMoney.ValueEmpty);
  AssertEquals('', FMoney.Text);
  CheckValue('vale 0', 0, FMoney.Value);
  FMoney.Value := 0;
  AssertFalse('zero não é vazio', FMoney.ValueEmpty);
  AssertEquals('R$ 0,00', FMoney.Text);
end;

procedure TTestNumberEdit.OnlySignIsEmpty;
begin
  FMoney.MinValue := -10;
  FMoney.SetFocus;
  TypeText(FMoney, '-');
  FOther.SetFocus;
  AssertTrue(FMoney.ValueEmpty);
  FMoney.SetFocus;
  TypeText(FMoney, ',');
  FOther.SetFocus;
  AssertTrue(FMoney.ValueEmpty);
  AssertEquals('', FMoney.Text);
end;

procedure TTestNumberEdit.CheckPaste(const AText, AExpected: string);
begin
  FMoney.Value := 77;
  FMoney.SetFocus;
  Paste(FMoney, AText);
  FOther.SetFocus;
  AssertEquals('"' + AText + '"', AExpected, FMoney.Text);
end;

procedure TTestNumberEdit.PasteAccepted;
begin
  CheckPaste('R$ 1.234,56', 'R$ 1.234,56');
  CheckPaste('R$'#$C2#$A0'1.234,56', 'R$ 1.234,56');
  CheckPaste('  1234,5 ', 'R$ 1.234,50');
  CheckPaste('1.234', 'R$ 1.234,00');
  CheckPaste('12.345.678,9', 'R$ 12.345.678,90');
  CheckPaste('1,2300', 'R$ 1,23');
  CheckPaste('007', 'R$ 7,00');
  CheckPaste('', '');
  FMoney.MinValue := -10000;
  CheckPaste('-R$ 1.234,56', '-R$ 1.234,56');
  CheckPaste('R$ -1.234,56', '-R$ 1.234,56');
end;

// Nenhum destes pode virar outro número: o campo fica com o que tinha.
procedure TTestNumberEdit.PasteRefused;
const
  TEXTS: array[0..13] of string = ('abc', '1.5', '1234.56', '1,234.56', '1234.567', '.234', '1..234', '1.23.456',
    '1,239', '10 20', '-5', '1e5', '12,3,4', '123456789012345');
var
  S: string;
begin
  for S in TEXTS do
    CheckPaste(S, 'R$ 77,00');
end;

procedure TTestNumberEdit.PasteOtherSeparators;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  DefaultFormatSettings.ThousandSeparator := ',';
  CheckPaste('1,234.56', 'R$ 1,234.56');
  CheckPaste('1.234,56', 'R$ 77.00');
  FMoney.SetFocus;
  TypeText(FMoney, '3,5');
  FOther.SetFocus;
  CheckValue('vírgula digitada', 3.5, FMoney.Value);
end;

procedure TTestNumberEdit.LimitsOnTyping;
begin
  FMoney.MinValue := 10;
  FMoney.MaxValue := 100;
  FMoney.SetFocus;
  TypeText(FMoney, '500');
  AssertEquals('digitar é livre', '500', FMoney.Text);
  CheckValue('mas o valor lido já respeita', 100, FMoney.Value);
  FOther.SetFocus;
  AssertEquals('R$ 100,00', FMoney.Text);
  FMoney.SetFocus;
  TypeText(FMoney, '3');
  FOther.SetFocus;
  AssertEquals('R$ 10,00', FMoney.Text);
  FMoney.SetFocus;
  TypeText(FMoney, #8);
  FOther.SetFocus;
  AssertTrue('vazio continua vazio', FMoney.ValueEmpty);
end;

procedure TTestNumberEdit.LimitsKeepAssigned;
begin
  FMoney.MaxValue := 100;
  FMoney.Value := 500;
  FMoney.SetFocus;
  FOther.SetFocus;
  CheckValue('passar pelo campo não muda', 500, FMoney.Value);
end;

procedure TTestNumberEdit.LeavingKeepsValue;
begin
  FNumber.Value := 5;
  FMoney.OnChange := @Changed;
  FMoney.Value := 1234.56;
  FChanges := 0;
  FMoney.SetFocus;
  FNumber.SetFocus;
  FMoney.SetFocus;
  FOther.SetFocus;
  AssertEquals('mudar só a apresentação não avisa', 0, FChanges);
  CheckValue('valor', 1234.56, FMoney.Value);
  AssertFalse('Modified', FMoney.Modified);
end;

procedure TTestNumberEdit.NegativeAssignedCanBeEdited;
begin
  FMoney.Value := -12.34;
  FMoney.SetFocus;
  FMoney.SelStart := 6;
  TypeText(FMoney, #8);
  AssertEquals('-12,3', FMoney.Text);
end;

procedure TTestNumberEdit.ChangesOnce;
begin
  FMoney.OnChange := @Changed;
  FMoney.Value := 10;
  AssertEquals('por código', 1, FChanges);
  FMoney.Value := 10;
  AssertEquals('mesmo valor', 1, FChanges);
  FMoney.SetFocus;
  TypeText(FMoney, '25');
  AssertEquals('um por tecla', 3, FChanges);
  AssertTrue('Modified', FMoney.Modified);
  FOther.SetFocus;
  AssertEquals('sair não repete', 3, FChanges);
  AssertTrue('continua Modified', FMoney.Modified);
  Paste(FMoney, 'abc');
  AssertEquals('recusado não avisa', 3, FChanges);
end;

procedure TTestNumberEdit.EditingDoneHasValue;
begin
  FMoney.OnEditingDone := @ReadOnEditingDone;
  FMoney.SetFocus;
  TypeText(FMoney, '42');
  SendMessage(FMoney.Handle, WM_KEYDOWN, VK_RETURN, 1);
  SendMessage(FMoney.Handle, WM_KEYUP, VK_RETURN, 1);
  Pump(2);
  CheckValue('no Enter', 42, FKeyDefault);
  AssertEquals('ainda com o foco', '42,00', FMoney.Text);
end;

procedure TTestNumberEdit.TextByCode;
begin
  FMoney.Text := '1.234,5';
  CheckValue('valor', 1234.5, FMoney.Value);
  AssertEquals('R$ 1.234,50', FMoney.Text);
  FMoney.Text := '-3';
  CheckValue('negativo por código', -3, FMoney.Value);
  FMoney.Clear;
  AssertTrue(FMoney.ValueEmpty);
end;

procedure TTestNumberEdit.AssignText;
begin
  FMoney.Text := '1.5';
end;

procedure TTestNumberEdit.InvalidTextRaises;
begin
  FMoney.Value := 8;
  AssertException(EConvertError, @AssignText);
  CheckValue('mantém', 8, FMoney.Value);
end;

procedure TTestNumberEdit.WorksWithHyeUtils;
begin
  FMoney.Name := 'edtValor';
  FNumber.Name := 'edtCodigo';
  FOther.Text := 'x';
  FMoney.Value := 5;
  FNumber.Value := 7;
  ClearAllEdits(FForm, ['edtCodigo']);
  AssertTrue('limpo', FMoney.ValueEmpty);
  AssertEquals('protegido', 7, FNumber.AsInteger);
end;

procedure TTestNumberEdit.ReadOnlyKeepsFormat;
begin
  FMoney.Value := 1234;
  FMoney.ReadOnly := True;
  FMoney.SetFocus;
  AssertEquals('R$ 1.234,00', FMoney.Text);
  TypeText(FMoney, '5');
  AssertEquals('R$ 1.234,00', FMoney.Text);
  FMoney.Value := 9;
  AssertEquals('R$ 9,00', FMoney.Text);
end;

procedure TTestNumberEdit.DecimalsChange;
begin
  FMoney.Decimals := 4;
  FMoney.Value := 1.2345;
  AssertEquals('R$ 1,2345', FMoney.Text);
  FMoney.Decimals := 2;
  AssertEquals('R$ 1,23', FMoney.Text);
  CheckValue('o valor é o que aparece', 1.23, FMoney.Value);
  FMoney.Decimals := 9;
  AssertEquals(4, FMoney.Decimals);
  FMoney.Decimals := -1;
  AssertEquals(0, FMoney.Decimals);
  AssertEquals('R$ 1', FMoney.Text);
end;

procedure TTestNumberEdit.Codes;
begin
  FNumber.SetFocus;
  TypeText(FNumber, '12345678000199');
  AssertTrue(FNumber.AsInteger = 12345678000199);
  FOther.SetFocus;
  AssertEquals('12345678000199', FNumber.Text);
end;

procedure TTestNumberEdit.NameIsNotText;
begin
  FNumber.Name := 'HyeNumberEdit1';
  AssertEquals('', FNumber.Text);
end;

procedure TTestNumberEdit.NewHandle;
begin
  FMoney.Value := 1234.56;
  FMoney.OnChange := @Changed;
  RecreateWnd(FMoney);
  FMoney.HandleNeeded;
  Pump(2);
  AssertEquals('R$ 1.234,56', FMoney.Text);
  AssertEquals(0, FChanges);
end;

procedure TTestNumberEdit.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeCurrencyEdit;
begin
  FMoney.Decimals := 4;
  FMoney.Value := -1234.5678;
  FMoney.MinValue := -5000;
  FMoney.MaxValue := 0.1;
  FMoney.CurrencySymbol := 'US$';
  Stream := TMemoryStream.Create;
  Copy := THyeCurrencyEdit.Create(nil);
  try
    Stream.WriteComponent(FMoney);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    CheckValue('Value', -1234.5678, Copy.Value);
    CheckValue('MinValue', -5000, Copy.MinValue);
    CheckValue('MaxValue', 0.1, Copy.MaxValue);
    AssertEquals('-US$ 1.234,5678', Copy.Text);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestNumberEdit.StreamingDefaults;

  procedure Check(AEdit: THyeCustomNumberEdit; AEmpty: Boolean; const AText: string);
  var
    Stream: TMemoryStream;
    Copy: THyeCustomNumberEdit;
  begin
    if AEmpty then
      AEdit.ValueEmpty := True
    else
      AEdit.Value := 0;
    Stream := TMemoryStream.Create;
    if AEdit is THyeCurrencyEdit then
      Copy := THyeCurrencyEdit.Create(nil)
    else
      Copy := THyeNumberEdit.Create(nil);
    try
      Stream.WriteComponent(AEdit);
      Stream.Position := 0;
      Stream.ReadComponent(Copy);
      AssertEquals(AEdit.ClassName + ' vazio', AEmpty, Copy.ValueEmpty);
      AssertEquals(AEdit.ClassName + ' texto', AText, Copy.Text);
    finally
      Copy.Free;
      Stream.Free;
    end;
  end;

begin
  Check(FMoney, True, '');
  Check(FMoney, False, 'R$ 0,00');
  Check(FNumber, True, '');
  Check(FNumber, False, '0');
end;

initialization
  RegisterTest(TTestNumberEdit);
end.
