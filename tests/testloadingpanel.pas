unit TestLoadingPanel;

{ THyeLoadingPanel: mostrar e esconder, bloqueio do form, anel com a aplicação parada e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Graphics, StdCtrls, Windows, testregistry, HyeTestCase, HyeLoadingPanel;

type

  { TTestLoadingPanel }

  TTestLoadingPanel = class(THyeTestCase)
  private
    FPanel: THyeLoadingPanel;
    FButton: TButton;
    FEdit: TEdit;
    FClicks: Integer;
    procedure ButtonClick(Sender: TObject);
    procedure DialogShown(Sender: TObject);
    procedure PressX;
    function Blocked: Boolean;
    // Soma dos pixels da tela do painel, sem tratar mensagens.
    function Snapshot(ALeft, ATop, ARight, ABottom: Integer): QWord;
    function RingSnapshot: QWord;
    function PixelAt(X, Y: Integer): TColor;
    procedure CheckRingMoves(const AMessage: string; AMoves: Boolean);
  protected
    procedure SetUp; override;
  published
    procedure Defaults;
    procedure ShowsCenteredAndHides;
    procedure Nested;
    procedure EndWithoutBegin;
    procedure NeedsParent;
    procedure BlocksForm;
    procedure WithoutBlock;
    procedure KeepsFormDisabledByOther;
    procedure TwoPanels;
    procedure QueuedInputIsDiscarded;
    procedure KeyboardIsBlocked;
    procedure DialogWhileWaiting;
    procedure RingMovesWhileStopped;
    procedure RingSurvivesNewHandle;
    procedure WithoutRing;
    procedure TextPaintsAtOnce;
    procedure ProgressPaintsAtOnce;
    procedure ProgressOutOfRange;
    procedure FollowsFormResize;
    procedure FreedWhileWaiting;
    procedure FormFreedWhileWaiting;
    procedure Streaming;
    procedure DesignText;
  end;

implementation

type
  TFormAccess = class(TForm);

procedure TTestLoadingPanel.SetUp;
begin
  inherited SetUp;
  FClicks := 0;
  FButton := TButton.Create(FForm);
  FButton.Parent := FForm;
  FButton.OnClick := @ButtonClick;
  FEdit := TEdit.Create(FForm);
  FEdit.Parent := FForm;
  FEdit.Top := 40;
  FPanel := THyeLoadingPanel.Create(FForm);
  FPanel.Parent := FForm;
  FForm.Show;
  Pump;
end;

procedure TTestLoadingPanel.ButtonClick(Sender: TObject);
begin
  Inc(FClicks);
end;

function TTestLoadingPanel.Blocked: Boolean;
begin
  Result := not IsWindowEnabled(FForm.Handle);
end;

function TTestLoadingPanel.PixelAt(X, Y: Integer): TColor;
var
  DC: HDC;
begin
  DC := Windows.GetDC(FPanel.Handle);
  Result := TColor(Windows.GetPixel(DC, X, Y));
  Windows.ReleaseDC(FPanel.Handle, DC);
end;

function TTestLoadingPanel.Snapshot(ALeft, ATop, ARight, ABottom: Integer): QWord;
var
  X, Y: Integer;
begin
  Result := 0;
  X := ALeft;
  while X < ARight do
  begin
    Y := ATop;
    while Y < ABottom do
    begin
      Result := (Result * 31 + QWord(PixelAt(X, Y))) and $FFFFFFFFFF;
      Inc(Y, 3);
    end;
    Inc(X, 3);
  end;
end;

function TTestLoadingPanel.RingSnapshot: QWord;
begin
  Result := Snapshot(FPanel.Scale96ToFont(16), 4, FPanel.Scale96ToFont(44), FPanel.ClientHeight - 4);
end;

procedure TTestLoadingPanel.CheckRingMoves(const AMessage: string; AMoves: Boolean);
var
  First: QWord;
  I, Changes: Integer;
begin
  Changes := 0;
  First := RingSnapshot;
  for I := 1 to 5 do
  begin
    Sleep(130);   // a thread principal parada, como numa consulta
    if RingSnapshot <> First then
      Inc(Changes);
    First := RingSnapshot;
  end;
  AssertEquals(AMessage, AMoves, Changes >= 3);
end;

procedure TTestLoadingPanel.Defaults;
begin
  AssertFalse('escondido', FPanel.Visible);
  AssertFalse('sem espera', FPanel.Waiting);
  AssertTrue('BlockForm', FPanel.BlockForm);
  AssertTrue('ShowRing', FPanel.ShowRing);
  AssertEquals('Max', 0, FPanel.Max);
  AssertEquals('Caption', '', FPanel.Caption);
end;

procedure TTestLoadingPanel.ShowsCenteredAndHides;
begin
  FPanel.BeginWait('Consultando...');
  AssertTrue('aparece', FPanel.Visible and IsWindowVisible(FPanel.Handle));
  AssertTrue('Waiting', FPanel.Waiting);
  AssertEquals('texto', 'Consultando...', FPanel.Caption);
  AssertTrue('centro horizontal', Abs(FPanel.Left * 2 + FPanel.Width - FForm.ClientWidth) <= 1);
  AssertTrue('centro vertical', Abs(FPanel.Top * 2 + FPanel.Height - FForm.ClientHeight) <= 1);
  AssertEquals('por cima dos outros', FPanel.Handle, GetWindow(FButton.Handle, GW_HWNDFIRST));
  FPanel.EndWait;
  AssertFalse('some', IsWindowVisible(FPanel.Handle));
  FPanel.BeginWait;
  AssertEquals('mantém o texto', 'Consultando...', FPanel.Caption);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.Nested;
begin
  FPanel.BeginWait('Um');
  FPanel.BeginWait('Dois');
  AssertEquals('Dois', FPanel.Caption);
  FPanel.EndWait;
  AssertTrue('continua', FPanel.Visible and Blocked);
  FPanel.EndWait;
  AssertFalse('some no último', FPanel.Visible or Blocked);
end;

procedure TTestLoadingPanel.EndWithoutBegin;
begin
  FPanel.EndWait;
  FPanel.BeginWait;
  AssertTrue(FPanel.Waiting);
  FPanel.EndWait;
  AssertFalse(FPanel.Waiting);
end;

procedure TTestLoadingPanel.NeedsParent;
var
  Loose: THyeLoadingPanel;
begin
  Loose := THyeLoadingPanel.Create(nil);
  try
    try
      Loose.BeginWait;
      Fail('devia recusar');
    except
      on EComponentError do;
    end;
    AssertFalse(Loose.Waiting);
  finally
    Loose.Free;
  end;
end;

procedure TTestLoadingPanel.BlocksForm;
begin
  FPanel.BeginWait;
  AssertTrue('durante', Blocked);
  FPanel.EndWait;
  AssertFalse('depois', Blocked);
end;

procedure TTestLoadingPanel.WithoutBlock;
begin
  FPanel.BlockForm := False;
  FPanel.BeginWait;
  AssertFalse('durante', Blocked);
  PostMessage(FButton.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MAKELPARAM(5, 5));
  PostMessage(FButton.Handle, WM_LBUTTONUP, 0, MAKELPARAM(5, 5));
  FPanel.EndWait;
  Pump;
  AssertEquals('o clique vale', 1, FClicks);
end;

procedure TTestLoadingPanel.KeepsFormDisabledByOther;
begin
  EnableWindow(FForm.Handle, False);
  FPanel.BeginWait;
  FPanel.EndWait;
  AssertTrue('quem desabilitou é que habilita', Blocked);
  EnableWindow(FForm.Handle, True);
end;

procedure TTestLoadingPanel.TwoPanels;
var
  Other: THyeLoadingPanel;
begin
  Other := THyeLoadingPanel.Create(FForm);
  Other.Parent := FForm;
  FPanel.BeginWait;
  Other.BeginWait;
  Other.EndWait;
  AssertTrue('o primeiro ainda espera', Blocked);
  FPanel.EndWait;
  AssertFalse(Blocked);
end;

procedure TTestLoadingPanel.QueuedInputIsDiscarded;
begin
  FPanel.BeginWait;
  PostMessage(FButton.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MAKELPARAM(5, 5));
  PostMessage(FButton.Handle, WM_LBUTTONUP, 0, MAKELPARAM(5, 5));
  PostMessage(FEdit.Handle, WM_CHAR, Ord('x'), 1);
  FPanel.EndWait;
  Pump;
  AssertEquals('clique', 0, FClicks);
  AssertEquals('tecla', '', FEdit.Text);
  PostMessage(FEdit.Handle, WM_CHAR, Ord('y'), 1);
  Pump;
  AssertEquals('depois volta ao normal', 'y', FEdit.Text);
end;

procedure TTestLoadingPanel.PressX;
begin
  keybd_event(Ord('X'), 0, 0, 0);
  keybd_event(Ord('X'), 0, KEYEVENTF_KEYUP, 0);
  Pump;
end;

// Teclas de verdade: só com a janela do teste na frente, para não digitar em outro programa.
procedure TTestLoadingPanel.KeyboardIsBlocked;
begin
  SetForegroundWindow(FForm.Handle);
  FEdit.SetFocus;
  Pump;
  if GetForegroundWindow <> FForm.Handle then
    Ignore('A janela do teste não ficou na frente.');
  FPanel.BeginWait;
  if GetForegroundWindow = FForm.Handle then
    PressX;
  AssertEquals('durante', '', FEdit.Text);
  FPanel.EndWait;
  AssertEquals('o foco fica no campo', FEdit.Handle, Windows.GetFocus);
  if GetForegroundWindow = FForm.Handle then
    PressX;
  AssertEquals('depois', 'x', LowerCase(FEdit.Text));
end;

procedure TTestLoadingPanel.DialogShown(Sender: TObject);
begin
  AssertTrue('o diálogo aceita uso', IsWindowEnabled(TForm(Sender).Handle));
  TForm(Sender).ModalResult := mrOk;
end;

procedure TTestLoadingPanel.DialogWhileWaiting;
var
  Dialog: TForm;
begin
  FPanel.BeginWait;
  Dialog := NewForm(bsDialog);
  try
    Dialog.OnShow := @DialogShown;
    AssertEquals(mrOk, Dialog.ShowModal);
  finally
    Dialog.Free;
  end;
  AssertTrue('a espera continua', Blocked and FPanel.Visible);
  FPanel.EndWait;
  AssertFalse(Blocked);
end;

procedure TTestLoadingPanel.RingMovesWhileStopped;
begin
  FPanel.BeginWait('Consultando...');
  CheckRingMoves('gira', True);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.RingSurvivesNewHandle;
begin
  FPanel.BeginWait;
  Controls.RecreateWnd(FPanel);
  FPanel.HandleNeeded;
  Pump;
  CheckRingMoves('gira na janela nova', True);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.WithoutRing;
begin
  FPanel.ShowRing := False;
  FPanel.BeginWait;
  CheckRingMoves('parado', False);
  FPanel.ShowRing := True;
  CheckRingMoves('ligado durante a espera', True);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.TextPaintsAtOnce;
var
  Before: QWord;

  function Text: QWord;
  begin
    Result := Snapshot(FPanel.Scale96ToFont(56), 4, FPanel.ClientWidth - 4, FPanel.ClientHeight - 4);
  end;

begin
  FPanel.BeginWait('Um');
  Before := Text;
  FPanel.Caption := 'Fornecedor 10 de 200' + LineEnding + 'Inserindo...';
  AssertTrue('sem tratar mensagens', Text <> Before);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.ProgressPaintsAtOnce;
var
  Y: Integer;
  Ink: TColor;
begin
  FPanel.RingColor := clRed;
  FPanel.Max := 100;
  FPanel.BeginWait;
  Y := FPanel.ClientHeight - 3;
  Ink := ColorToRGB(clRed);
  AssertTrue('zero', PixelAt(10, Y) <> Ink);
  FPanel.Position := 50;
  AssertEquals('metade cheia', Ink, PixelAt(FPanel.ClientWidth div 2 - 5, Y));
  AssertTrue('metade vazia', PixelAt(FPanel.ClientWidth div 2 + 5, Y) <> Ink);
  FPanel.Position := 100;
  AssertEquals('cheia', Ink, PixelAt(FPanel.ClientWidth - 3, Y));
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.ProgressOutOfRange;
begin
  FPanel.Max := -5;
  AssertEquals('Max negativo', 0, FPanel.Max);
  FPanel.Max := MaxInt;
  FPanel.BeginWait;
  FPanel.Position := MaxInt;
  FPanel.Position := -1;
  FPanel.Max := 10;
  FPanel.Position := 50;
  Pump;
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.FollowsFormResize;
begin
  FPanel.BlockForm := False;
  FPanel.BeginWait;
  FForm.SetBounds(150, 150, 800, 500);
  Pump;
  AssertTrue(Abs(FPanel.Left * 2 + FPanel.Width - FForm.ClientWidth) <= 1);
  FPanel.EndWait;
end;

procedure TTestLoadingPanel.FreedWhileWaiting;
begin
  FPanel.BeginWait;
  FreeAndNil(FPanel);
  AssertFalse('o form volta', Blocked);
end;

procedure TTestLoadingPanel.FormFreedWhileWaiting;
begin
  FPanel.BeginWait;
  FreeAndNil(FForm);
  Pump;
end;

procedure TTestLoadingPanel.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeLoadingPanel;
begin
  FPanel.Caption := 'Um' + LineEnding + 'Dois';
  FPanel.Max := 7;
  FPanel.BlockForm := False;
  FPanel.RingColor := clGreen;
  Stream := TMemoryStream.Create;
  Copy := THyeLoadingPanel.Create(nil);
  try
    Stream.WriteComponent(FPanel);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertEquals(FPanel.Caption, Copy.Caption);
    AssertEquals(7, Copy.Max);
    AssertFalse(Copy.BlockForm);
    AssertEquals(clGreen, Copy.RingColor);
    AssertFalse('continua escondido', Copy.Visible);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestLoadingPanel.DesignText;
var
  Form: TForm;
  Panel: THyeLoadingPanel;
begin
  Form := TForm.CreateNew(nil);
  try
    TFormAccess(Form).SetDesigning(True);
    Panel := THyeLoadingPanel.Create(Form);
    Panel.Name := 'HyeLoadingPanel1';
    AssertEquals('Aguarde...', Panel.Caption);
    AssertTrue('aparece no designer', Panel.Visible);
    Panel.Caption := '';
    Panel.Name := 'Outro';
    AssertEquals('apagado, não volta', '', Panel.Caption);
  finally
    Form.Free;
  end;
end;

initialization
  RegisterTest(TTestLoadingPanel);
end.
