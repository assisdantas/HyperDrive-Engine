unit TestNotification;

{ THyeNotification: tempo, pilha, foco, form embutido e destruição. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, ExtCtrls, Windows, testregistry, HyeTestCase, HyeNotification;

type

  { TTestNotification }

  TTestNotification = class(THyeTestCase)
  private
    FNotifier: THyeNotification;
    FEdit: TEdit;
    procedure Wait(AMilliseconds: Integer);
    // Os avisos visíveis em AForm, na ordem em que entraram.
    function Notice(AIndex: Integer; AForm: TWinControl = nil): TControl;
    function VisibleCount(AForm: TWinControl = nil): Integer;
  protected
    procedure SetUp; override;
  published
    procedure ShowsInCorner;
    procedure DisappearsAlone;
    procedure ErrorStays;
    procedure DurationZeroStays;
    procedure LongTextStaysLonger;
    procedure MouseOverHolds;
    procedure ClickCloses;
    procedure KeepsFocus;
    procedure Stacks;
    procedure StackClosesGap;
    procedure RepeatedTextRestarts;
    procedure SameTextOtherKind;
    procedure TooManyDropsOldest;
    procedure FollowsResize;
    procedure LongTextGrows;
    procedure NarrowForm;
    procedure EmptyTextIgnored;
    procedure ClearClosesAll;
    procedure EmbeddedFormUsesOuter;
    procedure FormWithAutoSize;
    procedure TwoForms;
    procedure FormFreedWhileShowing;
    procedure NotifierFreedWhileShowing;
    procedure FreedRightAfterClick;
    procedure Streaming;
  end;

implementation

procedure TTestNotification.SetUp;
begin
  inherited SetUp;
  FForm.SetBounds(100, 100, 600, 400);
  FEdit := TEdit.Create(FForm);
  FEdit.Parent := FForm;
  FNotifier := THyeNotification.Create(FForm);
  FNotifier.Duration := 150;
  FForm.Show;
  Pump(2);
end;

procedure TTestNotification.Wait(AMilliseconds: Integer);
var
  Limit: QWord;
begin
  Limit := GetTickCount64 + QWord(AMilliseconds);
  while GetTickCount64 < Limit do
  begin
    Application.ProcessMessages;
    Sleep(5);
  end;
end;

function TTestNotification.Notice(AIndex: Integer; AForm: TWinControl): TControl;
var
  I: Integer;
begin
  Result := nil;
  if AForm = nil then
    AForm := FForm;
  for I := 0 to AForm.ControlCount - 1 do
    if (AForm.Controls[I].Owner is THyeNotification) and AForm.Controls[I].Visible then
    begin
      if AIndex = 0 then
        Exit(AForm.Controls[I]);
      Dec(AIndex);
    end;
end;

function TTestNotification.VisibleCount(AForm: TWinControl): Integer;
begin
  Result := 0;
  while Notice(Result, AForm) <> nil do
    Inc(Result);
end;

procedure TTestNotification.ShowsInCorner;
var
  Box: TControl;
begin
  FNotifier.Show('Pedido gravado.', nkSuccess);
  AssertEquals(1, FNotifier.Count);
  Box := Notice(0);
  AssertNotNull(Box);
  AssertEquals(FForm.ClientWidth - FForm.Scale96ToFont(12), Box.BoundsRect.Right);
  AssertEquals(FForm.ClientHeight - FForm.Scale96ToFont(12), Box.BoundsRect.Bottom);
end;

procedure TTestNotification.DisappearsAlone;
begin
  FNotifier.Show('a');
  Wait(60);
  AssertEquals('ainda não', 1, VisibleCount);
  Wait(250);
  AssertEquals(0, VisibleCount);
  AssertEquals(0, FNotifier.Count);
  AssertEquals('destruído', 0, FNotifier.ComponentCount);
end;

procedure TTestNotification.ErrorStays;
begin
  FNotifier.Show('a', nkError);
  Wait(400);
  AssertEquals(1, VisibleCount);
end;

procedure TTestNotification.DurationZeroStays;
begin
  FNotifier.Duration := 0;
  FNotifier.Show('a');
  Wait(400);
  AssertEquals(1, VisibleCount);
  FNotifier.Duration := -5;
  AssertEquals(0, FNotifier.Duration);
end;

procedure TTestNotification.LongTextStaysLonger;
begin
  FNotifier.Show('dez letras');   // 600 ms
  Wait(350);
  AssertEquals(1, VisibleCount);
  Wait(500);
  AssertEquals(0, VisibleCount);
end;

procedure TTestNotification.MouseOverHolds;
begin
  FNotifier.Show('a');
  Notice(0).Perform(CM_MOUSEENTER, 0, 0);
  Wait(400);
  AssertEquals('com o mouse em cima', 1, VisibleCount);
  Notice(0).Perform(CM_MOUSELEAVE, 0, 0);
  Wait(1200);
  AssertEquals(0, VisibleCount);
end;

procedure TTestNotification.ClickCloses;
var
  Box: TWinControl;
begin
  FNotifier.Show('a', nkError);
  Box := Notice(0) as TWinControl;
  SendMessage(Box.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(20, 10));
  SendMessage(Box.Handle, WM_LBUTTONUP, 0, MakeLParam(20, 10));
  AssertEquals(0, VisibleCount);
  Pump;
  AssertEquals('destruído', 0, FNotifier.ComponentCount);
end;

procedure TTestNotification.KeepsFocus;
var
  Box: TWinControl;
begin
  FEdit.SetFocus;
  FNotifier.Show('a', nkError);
  Pump;
  AssertTrue('ao mostrar', FEdit.Focused);
  Box := Notice(0) as TWinControl;
  AssertFalse('fora do Tab', Box.TabStop);
  SendMessage(Box.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(20, 10));
  SendMessage(Box.Handle, WM_LBUTTONUP, 0, MakeLParam(20, 10));
  Pump;
  AssertTrue('ao fechar', FEdit.Focused);
end;

procedure TTestNotification.Stacks;
begin
  FNotifier.Show('um', nkError);
  FNotifier.Show('dois', nkError);
  AssertEquals(2, VisibleCount);
  AssertTrue('o novo embaixo', Notice(1).Top > Notice(0).Top);
  AssertTrue('sem cobrir', Notice(0).BoundsRect.Bottom < Notice(1).Top);
end;

procedure TTestNotification.StackClosesGap;
var
  Bottom: Integer;
begin
  FNotifier.Show('erro', nkError);
  Bottom := Notice(0).BoundsRect.Bottom;
  FNotifier.Show('b');
  AssertTrue('subiu', Notice(0).BoundsRect.Bottom < Bottom);
  Wait(400);
  AssertEquals('desceu de volta', Bottom, Notice(0).BoundsRect.Bottom);
end;

procedure TTestNotification.RepeatedTextRestarts;
begin
  FNotifier.Duration := 300;
  FNotifier.Show('a');
  Wait(200);
  FNotifier.Show('a');
  AssertEquals('não duplica', 1, VisibleCount);
  Wait(200);
  AssertEquals('o tempo recomeçou', 1, VisibleCount);
  Wait(300);
  AssertEquals(0, VisibleCount);
end;

procedure TTestNotification.SameTextOtherKind;
begin
  FNotifier.Show('a', nkInfo);
  FNotifier.Show('a', nkError);
  AssertEquals(2, VisibleCount);
end;

procedure TTestNotification.TooManyDropsOldest;
var
  I: Integer;
begin
  for I := 1 to 40 do
    FNotifier.Show('aviso ' + IntToStr(I), nkError);
  AssertTrue(VisibleCount < 40);
  AssertEquals(VisibleCount, FNotifier.Count);
  AssertTrue('nenhum fora do form', Notice(0).Top >= 0);
  AssertEquals('o último ficou', 'aviso 40', Notice(VisibleCount - 1).Caption);
end;

procedure TTestNotification.FollowsResize;
begin
  FNotifier.Show('a', nkError);
  FForm.SetBounds(100, 100, 800, 500);
  Pump;
  AssertEquals(FForm.ClientWidth - FForm.Scale96ToFont(12), Notice(0).BoundsRect.Right);
  AssertEquals(FForm.ClientHeight - FForm.Scale96ToFont(12), Notice(0).BoundsRect.Bottom);
end;

procedure TTestNotification.LongTextGrows;
var
  Short, I: Integer;
  Text: string;
begin
  FNotifier.Show('curto', nkError);
  Short := Notice(0).Height;
  Text := '';
  for I := 1 to 30 do
    Text := Text + 'palavra ';
  FNotifier.Show(Text, nkError);
  AssertTrue('mais linhas', Notice(1).Height > Short);
  for I := 1 to 5 do
    Text := Text + Text;
  FNotifier.Clear;
  FNotifier.Show(Text, nkError);
  AssertTrue('até metade do form', Notice(0).Height <= FForm.ClientHeight div 2);
end;

procedure TTestNotification.NarrowForm;
begin
  FForm.SetBounds(100, 100, 200, 150);
  Pump;
  FNotifier.Show('Texto que não cabe numa linha só', nkError);
  AssertTrue(Notice(0).Left >= 0);
  AssertTrue(Notice(0).Top >= 0);
end;

procedure TTestNotification.EmptyTextIgnored;
begin
  FNotifier.Show('');
  FNotifier.Show('  ', nkError);
  AssertEquals(0, FNotifier.Count);
end;

procedure TTestNotification.ClearClosesAll;
begin
  FNotifier.Show('a', nkError);
  FNotifier.Show('b', nkError);
  FNotifier.Clear;
  AssertEquals(0, VisibleCount);
  AssertEquals(0, FNotifier.Count);
end;

// Como as telas que abrem dentro de abas.
procedure TTestNotification.EmbeddedFormUsesOuter;
var
  Inner: TForm;
  Notifier: THyeNotification;
begin
  Inner := TForm.CreateNew(FForm);
  Inner.BorderStyle := bsNone;
  Inner.Parent := FForm;
  Inner.SetBounds(0, 40, 200, 100);
  Inner.Visible := True;
  Notifier := THyeNotification.Create(Inner);
  Notifier.Show('a', nkError);
  AssertEquals(0, VisibleCount(Inner));
  AssertEquals(1, VisibleCount(FForm));
  Inner.Free;
  AssertEquals('some com a tela', 0, VisibleCount(FForm));
end;

procedure TTestNotification.FormWithAutoSize;
var
  Before: TRect;
begin
  FEdit.AutoSize := False;
  FEdit.SetBounds(0, 0, 500, 200);
  FForm.AutoSize := True;
  Pump;
  Before := FForm.BoundsRect;
  FNotifier.Show('a', nkError);
  Pump;
  AssertTrue('o aviso não muda o tamanho do form', EqualRect(Before, FForm.BoundsRect));
end;

procedure TTestNotification.TwoForms;
var
  Other: TForm;
  Notifier: THyeNotification;
begin
  Other := NewForm;
  try
    Notifier := THyeNotification.Create(Other);
    Other.Show;
    Notifier.Show('b', nkError);
    FNotifier.Show('a', nkError);
    AssertEquals('b', Notice(0, Other).Caption);
    AssertEquals('a', Notice(0).Caption);
  finally
    Other.Free;
  end;
  AssertEquals(1, VisibleCount);
end;

// Componente num TDataModule: o form do aviso pode morrer antes dele.
procedure TTestNotification.FormFreedWhileShowing;
var
  Module: TDataModule;
  Notifier: THyeNotification;
begin
  Module := TDataModule.CreateNew(nil);
  try
    Notifier := THyeNotification.Create(Module);
    Notifier.Duration := 100;
    Notifier.Show('a');
    Notifier.Show('b', nkError);
    AssertEquals(2, Notifier.Count);
    FreeAndNil(FForm);
    Wait(300);
    Notifier.Clear;
    AssertEquals(0, Notifier.Count);
  finally
    Module.Free;
  end;
end;

procedure TTestNotification.NotifierFreedWhileShowing;
begin
  FNotifier.Show('a');
  FreeAndNil(FNotifier);
  AssertEquals(0, VisibleCount);
  Wait(250);
end;

procedure TTestNotification.FreedRightAfterClick;
begin
  FNotifier.Show('a');
  FNotifier.Clear;
  FreeAndNil(FForm);   // com o aviso ainda na fila para ser destruído
  Pump;
end;

procedure TTestNotification.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeNotification;
begin
  AssertEquals(150, FNotifier.Duration);
  FNotifier.Duration := 0;
  FNotifier.Show('a');
  Stream := TMemoryStream.Create;
  Copy := THyeNotification.Create(nil);
  try
    AssertEquals('padrão', 4000, Copy.Duration);
    Stream.WriteComponent(FNotifier);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertEquals(0, Copy.Duration);
    AssertEquals('os avisos não são gravados', 0, Copy.ComponentCount);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

initialization
  RegisterTest(TTestNotification);
end.
