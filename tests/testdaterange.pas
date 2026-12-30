unit TestDateRange;

{ THyeDateRangeEdit: datas, um aviso por mudança, conferência do intervalo, posição e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, Controls, Forms, Graphics, StdCtrls, Menus, Windows, testregistry,
  DateTimePicker, HyeTestCase, HyePeriodButton, HyeDateRangeEdit;

type

  { TTestDateRange }

  TTestDateRange = class(THyeTestCase)
  private
    FRange: THyeDateRangeEdit;
    FOther: TEdit;
    FChanges: Integer;
    FSeen: string;
    procedure Changed(Sender: TObject);
    function Menu: TPopupMenu;
    procedure Key(AField: TWinControl; ACode: Word);
    procedure CheckRefused(const APart: string);
    procedure CheckLayout(const AMessage: string);
  protected
    procedure SetUp; override;
  published
    procedure Defaults;
    procedure PeriodChangesOnce;
    procedure MenuChangesOnce;
    procedure SamePeriodDoesNotChange;
    procedure SetRangeChangesOnce;
    procedure DatesByCode;
    procedure CalendarChange;
    procedure ClearFromMenu;
    procedure ClearByCode;
    procedure KeyboardClearOnlyIfAllowed;
    procedure KeyboardChangesDate;
    procedure RefusesMissing;
    procedure RefusesInverted;
    procedure AllowClearAcceptsEmpty;
    procedure InvertedIsRed;
    procedure RedReturnsToFormFont;
    procedure Limits;
    procedure Layout;
    procedure LayoutBigFont;
    procedure Stretched;
    procedure FocusGoesToStart;
    procedure DisabledFields;
    procedure Streaming;
    procedure StreamingEmpty;
    procedure StreamingOnlyOwnProperties;
    procedure StreamingUnknownPeriod;
    procedure FreedWithForm;
  end;

implementation

procedure TTestDateRange.SetUp;
begin
  inherited SetUp;
  FChanges := 0;
  FSeen := '';
  FOther := TEdit.Create(FForm);
  FOther.Parent := FForm;
  FOther.Top := 100;
  FRange := THyeDateRangeEdit.Create(FForm);
  FRange.Parent := FForm;
  FRange.Left := 20;
  FRange.Top := 20;
  FRange.OnChange := @Changed;
  FForm.Show;
  FOther.SetFocus;
  Pump(2);
end;

procedure TTestDateRange.Changed(Sender: TObject);
begin
  Inc(FChanges);
  FSeen := FormatDateTime('ddmmyyyy', FRange.StartDate) + '-' + FormatDateTime('ddmmyyyy', FRange.EndDate);
end;

function TTestDateRange.Menu: TPopupMenu;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FRange.Button.ComponentCount - 1 do
    if FRange.Button.Components[I] is TPopupMenu then
      Result := TPopupMenu(FRange.Button.Components[I]);
  Result.OnPopup(Result);
end;

procedure TTestDateRange.Key(AField: TWinControl; ACode: Word);
begin
  SendMessage(AField.Handle, WM_KEYDOWN, ACode, 1);
  if ACode in [Ord('0')..Ord('9')] then
    SendMessage(AField.Handle, WM_CHAR, ACode, 1);
  SendMessage(AField.Handle, WM_KEYUP, ACode, 1);
end;

procedure TTestDateRange.Defaults;
begin
  AssertTrue('vazio', (FRange.StartDate = 0) and (FRange.EndDate = 0));
  AssertEquals('Caption', '', FRange.Caption);
  AssertFalse('AllowClear', FRange.AllowClear);
  AssertEquals('nada mudou', 0, FChanges);
end;

procedure TTestDateRange.PeriodChangesOnce;
begin
  FRange.ApplyPeriod(ptMesAtual);
  AssertEquals('um aviso', 1, FChanges);
  AssertTrue('início', FRange.StartDate = StartOfTheMonth(Date));
  AssertTrue('fim', FRange.EndDate = DateOf(EndOfTheMonth(Date)));
  AssertEquals('o aviso já vê as duas', FormatDateTime('ddmmyyyy', FRange.StartDate) + '-'
    + FormatDateTime('ddmmyyyy', FRange.EndDate), FSeen);
end;

procedure TTestDateRange.MenuChangesOnce;
begin
  Menu.Items[0].Click;   // Hoje
  AssertEquals(1, FChanges);
  AssertTrue((FRange.StartDate = Date) and (FRange.EndDate = Date));
end;

procedure TTestDateRange.SamePeriodDoesNotChange;
begin
  FRange.ApplyPeriod(ptAnoAtual);
  FRange.ApplyPeriod(ptAnoAtual);
  AssertEquals(1, FChanges);
end;

procedure TTestDateRange.SetRangeChangesOnce;
begin
  FRange.SetRange(EncodeDate(2026, 3, 10), EncodeDate(2026, 4, 5));
  AssertEquals(1, FChanges);
  AssertEquals('10032026-05042026', FSeen);
end;

procedure TTestDateRange.DatesByCode;
begin
  FRange.StartDate := EncodeDate(2026, 3, 10) + 0.75;
  FRange.EndDate := EncodeDate(2026, 4, 5);
  AssertEquals('um por atribuição', 2, FChanges);
  AssertTrue('sem hora', FRange.StartDate = EncodeDate(2026, 3, 10));
  FRange.StartDate := 0;
  AssertTrue('0 esvazia', FRange.StartField.DateIsNull);
  AssertTrue('a outra fica', FRange.EndDate = EncodeDate(2026, 4, 5));
end;

// O calendário muda a data do campo com o aviso dele.
procedure TTestDateRange.CalendarChange;
begin
  FRange.SetRange(EncodeDate(2026, 3, 10), EncodeDate(2026, 4, 5));
  FChanges := 0;
  FRange.StartField.Date := EncodeDate(2026, 3, 11);
  AssertEquals(1, FChanges);
  AssertTrue(FRange.StartDate = EncodeDate(2026, 3, 11));
end;

procedure TTestDateRange.ClearFromMenu;
var
  M: TPopupMenu;
begin
  FRange.ApplyPeriod(ptHoje);
  FChanges := 0;
  FRange.AllowClear := True;
  M := Menu;
  M.Items[M.Items.Count - 1].Click;   // as duas
  AssertEquals(1, FChanges);
  AssertTrue((FRange.StartDate = 0) and (FRange.EndDate = 0));
end;

procedure TTestDateRange.ClearByCode;
begin
  FRange.ApplyPeriod(ptHoje);
  FRange.Clear;
  AssertEquals(2, FChanges);
  AssertTrue((FRange.StartDate = 0) and (FRange.EndDate = 0));
end;

procedure TTestDateRange.KeyboardClearOnlyIfAllowed;
begin
  FRange.ApplyPeriod(ptHoje);
  FRange.StartField.SetFocus;
  Key(FRange.StartField, VK_DELETE);
  AssertTrue('obrigatório', FRange.StartDate = Date);
  FRange.AllowClear := True;
  Key(FRange.StartField, VK_DELETE);
  AssertTrue('permitido', FRange.StartDate = 0);
  AssertEquals('avisa', 2, FChanges);
  FRange.EndField.SetFocus;
  Key(FRange.EndField, VK_N);
  AssertTrue('a tecla N do TDateTimePicker', FRange.EndDate = 0);
  AssertEquals('também avisa', 3, FChanges);
end;

procedure TTestDateRange.KeyboardChangesDate;
begin
  FRange.SetRange(EncodeDate(2026, 3, 10), EncodeDate(2026, 4, 5));
  FChanges := 0;
  FRange.EndField.SetFocus;
  Key(FRange.EndField, VK_UP);
  FOther.SetFocus;
  Pump(2);
  AssertTrue('mudou', FRange.EndDate > EncodeDate(2026, 4, 5));
  AssertEquals(1, FChanges);
end;

procedure TTestDateRange.CheckRefused(const APart: string);
var
  Text: string;
begin
  Text := '';
  try
    FRange.CheckRange;
  except
    on E: EHyeDateRange do
      Text := E.Message;
  end;
  AssertTrue('"' + Text + '" devia citar ' + APart, Pos(APart, Text) > 0);
end;

procedure TTestDateRange.RefusesMissing;
begin
  CheckRefused('inicial');
  FRange.StartDate := Date;
  CheckRefused('data final');
  AssertTrue('foco no que falta', FRange.EndField.Focused);
  FRange.EndDate := Date;
  FRange.CheckRange;
end;

procedure TTestDateRange.RefusesInverted;
begin
  FRange.SetRange(EncodeDate(2026, 5, 10), EncodeDate(2026, 4, 30));
  AssertTrue(FRange.Inverted);
  CheckRefused(DateToStr(EncodeDate(2026, 5, 10)));
  AssertTrue('as datas ficam como o usuário deixou', FRange.StartDate = EncodeDate(2026, 5, 10));
end;

procedure TTestDateRange.AllowClearAcceptsEmpty;
begin
  FRange.AllowClear := True;
  FRange.CheckRange;
  FRange.StartDate := Date;
  FRange.CheckRange;
  FRange.EndDate := Date - 1;
  CheckRefused('maior');
end;

procedure TTestDateRange.InvertedIsRed;
begin
  FRange.SetRange(Date, Date - 1);
  AssertEquals(clRed, FRange.StartField.Font.Color);
  AssertEquals(clRed, FRange.EndField.Font.Color);
  FRange.EndDate := Date;
  AssertTrue(FRange.StartField.Font.Color <> clRed);
end;

procedure TTestDateRange.RedReturnsToFormFont;
begin
  FRange.SetRange(Date, Date - 1);
  FForm.Font.Size := 14;
  FForm.Font.Color := clNavy;
  FRange.EndDate := Date;
  AssertEquals('tamanho', 14, FRange.StartField.Font.Size);
  AssertEquals('cor', clNavy, FRange.StartField.Font.Color);
end;

procedure TTestDateRange.Limits;
begin
  FRange.EndField.MaxDate := Date;
  FRange.ApplyPeriod(ptAnoAtual);
  AssertTrue('como no THyePeriodButton', FRange.EndDate = Date);
end;

procedure TTestDateRange.CheckLayout(const AMessage: string);
begin
  with FRange do
  begin
    AssertTrue(AMessage + ': campos iguais', Abs(StartField.Width - EndField.Width) <= 1);
    AssertTrue(AMessage + ': campo visível', StartField.Width > 60);
    AssertTrue(AMessage + ': ordem', StartField.BoundsRect.Right < EndField.Left);
    AssertTrue(AMessage + ': botão depois', EndField.BoundsRect.Right < Button.Left);
    AssertEquals(AMessage + ': botão quadrado', Button.Height, Button.Width);
    AssertEquals(AMessage + ': mesma altura', StartField.Height, Button.Height);
    AssertTrue(AMessage + ': cabe', Button.BoundsRect.Right <= ClientWidth);
    AssertTrue(AMessage + ': sem sobra', Button.BoundsRect.Right >= ClientWidth - 2);
  end;
end;

procedure TTestDateRange.Layout;
var
  W, H: Integer;
begin
  CheckLayout('padrão');
  W := 0;
  H := 0;
  FRange.StartField.GetPreferredSize(W, H, True);
  AssertTrue('a data cabe', FRange.StartField.Width >= W);
end;

procedure TTestDateRange.LayoutBigFont;
var
  Before: Integer;
begin
  Before := FRange.Width;
  FForm.Font.Size := 18;
  Pump;
  AssertTrue('cresce com a fonte', FRange.Width > Before);
  CheckLayout('fonte grande');
end;

procedure TTestDateRange.Stretched;
begin
  FRange.AutoSize := False;
  FRange.SetBounds(20, 20, 500, 30);
  Pump;
  AssertEquals(500, FRange.Width);
  CheckLayout('largo');
  AssertTrue(FRange.StartField.Width > 180);
end;

procedure TTestDateRange.FocusGoesToStart;
begin
  FRange.SetFocus;
  AssertTrue(FRange.StartField.Focused);
end;

procedure TTestDateRange.DisabledFields;
begin
  FRange.Enabled := False;
  AssertFalse(FRange.StartField.Enabled or FRange.EndField.Enabled or FRange.Button.Enabled);
  FRange.Enabled := True;
  AssertTrue(FRange.StartField.Enabled and FRange.EndField.Enabled and FRange.Button.Enabled);
end;

procedure TTestDateRange.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeDateRangeEdit;
begin
  FRange.SetRange(EncodeDate(2026, 3, 10), EncodeDate(2026, 4, 5));
  FRange.AllowClear := True;
  FRange.ShowFuturePeriods := True;
  FRange.MenuPeriods.CommaText := 'ptMesAtual,-,ptHoje';
  Stream := TMemoryStream.Create;
  Copy := THyeDateRangeEdit.Create(nil);
  try
    Stream.WriteComponent(FRange);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertTrue('início', Copy.StartDate = EncodeDate(2026, 3, 10));
    AssertTrue('fim', Copy.EndDate = EncodeDate(2026, 4, 5));
    AssertTrue(Copy.AllowClear and Copy.ShowFuturePeriods);
    AssertEquals('ptMesAtual,-,ptHoje', Copy.MenuPeriods.CommaText);
    AssertEquals('três controles e o rótulo, sem repetir', 4, Copy.ControlCount);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestDateRange.StreamingEmpty;
var
  Stream: TMemoryStream;
  Copy: THyeDateRangeEdit;
begin
  Stream := TMemoryStream.Create;
  Copy := THyeDateRangeEdit.Create(nil);
  try
    Stream.WriteComponent(FRange);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertTrue((Copy.StartDate = 0) and (Copy.EndDate = 0));
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestDateRange.StreamingOnlyOwnProperties;
var
  Binary, Text: TStringStream;
begin
  FRange.Name := 'Periodo';
  Binary := TStringStream.Create('');
  Text := TStringStream.Create('');
  try
    Binary.WriteComponent(FRange);
    Binary.Position := 0;
    ObjectBinaryToText(Binary, Text);
    AssertEquals('sem os controles internos', 0, Pos('TDateTimePicker', Text.DataString));
    AssertEquals('sem o menu padrão', 0, Pos('MenuPeriods', Text.DataString));
    AssertEquals('sem data vazia', 0, Pos('StartDate', Text.DataString));
  finally
    Text.Free;
    Binary.Free;
  end;
end;

// De uma versão mais nova da biblioteca: não pode impedir a abertura do form.
procedure TTestDateRange.StreamingUnknownPeriod;
const
  LFM = 'object Tela: TForm'#10'  object Periodo: THyeDateRangeEdit'#10'    StartDate = 46091'#10
    + '    MenuPeriods.Strings = ('#10'      ''ptHoje'''#10'      ''ptDaquiAMilAnos'''#10'    )'#10
    + '  end'#10'end'#10;
var
  Text: TStringStream;
  Binary: TMemoryStream;
  Form: TForm;
  Copy: THyeDateRangeEdit;
begin
  Classes.RegisterClass(THyeDateRangeEdit);
  Text := TStringStream.Create(LFM);
  Binary := TMemoryStream.Create;
  Form := TForm.CreateNew(nil);
  try
    ObjectTextToBinary(Text, Binary);
    Binary.Position := 0;
    Binary.ReadComponent(Form);
    Copy := Form.FindComponent('Periodo') as THyeDateRangeEdit;
    AssertEquals(2, Copy.MenuPeriods.Count);
    AssertTrue('a data chega ao campo', Copy.StartField.Date = 46091);
    AssertTrue('e ao botão', Copy.StartDate = 46091);
  finally
    Form.Free;
    Binary.Free;
    Text.Free;
  end;
end;

procedure TTestDateRange.FreedWithForm;
begin
  FRange.ApplyPeriod(ptHoje);
  FRange.StartField.SetFocus;
  FreeAndNil(FForm);
  AssertEquals(1, FChanges);
end;

initialization
  RegisterTest(TTestDateRange);
end.
