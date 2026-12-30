unit TestPanelTitle;

{ THyePanelTitle na janela de verdade, nos dois modos: com borda e bsNone. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Forms, Controls, Graphics, Menus, StdCtrls, ExtCtrls, Windows,
  testregistry, HyeTestCase, HyePanelTitle, HyeTitleAccess;

type

  { TTestPanelTitle }

  TTestPanelTitle = class(THyeTestCase)
  private
    FPanel: THyePanelTitle;
    FEvents: string;
    FClosed: Boolean;
    FDialog: TForm;
    FDialogOk: Boolean;
    procedure ActionMinimize(Sender: TObject);
    procedure ActionMaximize(Sender: TObject);
    procedure ActionRestore(Sender: TObject);
    procedure ActionClose(Sender: TObject);
    procedure FormClose(Sender: TObject; var ACloseAction: TCloseAction);
    procedure DialogTimer(Sender: TObject);
    function NewPanel(AForm: TForm): THyePanelTitle;
    procedure ShowWith(ABorder: TFormBorderStyle);
    procedure ClickButton(AButton: THyeTitleButton);
    procedure DoubleClick;
    procedure CheckMaximize;
    procedure AddMenu;
    function CoversTaskbar: Boolean;
    function BarPainted: Boolean;
    function SubtitleTop: Integer;
    function Access: IAccessible;
    function AccessText(AChild: Integer): string;
    procedure MenuTimer(Sender: TObject);
    function HitTest(AButton: THyeTitleButton): Integer;
    procedure MouseAt(AMessage: UINT; AButton: THyeTitleButton);
  published
    procedure HidesCaption;
    procedure HideCaptionOff;
    procedure BorderlessKeepsSize;
    procedure MaximizeWithBorder;
    procedure MaximizeBorderless;
    procedure DoubleClickMaximizes;
    procedure WindowsMaximizes;
    procedure ButtonsLayout;
    procedure DisabledButton;
    procedure Events;
    procedure CloseButtonClosesForm;
    procedure HandleRecreated;
    procedure CreateAndDestroy;
    procedure ControlImagesReleased;
    procedure WithoutComposition;
    procedure FixedBorders;
    procedure MinimizedReturnsMaximized;
    procedure BorderIconsRespected;
    procedure BorderIconsChanged;
    procedure DialogOnlyCloses;
    procedure BorderlessIgnoresBorderIcons;
    procedure EmbeddedForm;
    procedure EmbeddedThenDetached;
    procedure MainMenuVisible;
    procedure MainMenuRemoved;
    procedure SecondPanelFreed;
    procedure FirstPanelFreed;
    procedure TwoPanelsRecreated;
    procedure PanelFreed;
    procedure MinimizeModal;
    procedure EventsWhenWindowsMaximizes;
    procedure OpenMaximizedWithoutEvent;
    procedure RecreatedMaximizedWithoutEvent;
    procedure PanelFreedInsideEvent;
    procedure TopEdge;
    procedure PanelAwayFromTop;
    procedure LabelAtBottom;
    procedure SubtitleBelowLargeTitle;
    procedure MixedScales;
    procedure KeyboardOff;
    procedure Keyboard;
    procedure SystemMenuKey;
    procedure ScreenReader;
    procedure ScreenReaderAfterFree;
    procedure SnapLayouts;
    procedure SnapOnlyWhereItApplies;
  end;

implementation

type
  TPanelAccess = class(THyePanelTitle);

function DwmSetWindowAttribute(AWnd: HWND; AAttribute: DWORD; AValue: Pointer; ASize: DWORD): HRESULT; stdcall;
  external 'dwmapi.dll';

type
  TGUIThreadInfo = record
    cbSize, flags: DWORD;
    hwndActive, hwndFocus, hwndCapture, hwndMenuOwner, hwndMoveSize, hwndCaret: HWND;
    rcCaret: Windows.TRect;
  end;

function GetGUIThreadInfo(AThread: DWORD; AInfo: Pointer): BOOL; stdcall; external 'user32.dll';

const
  GUI_SYSTEMMENUMODE = $8;
  DWMWA_NCRENDERING_POLICY = 2;
  DWMNCRP_DISABLED: DWORD = 1;

procedure TTestPanelTitle.ActionMinimize(Sender: TObject);
begin
  FEvents := FEvents + 'min;';
end;

procedure TTestPanelTitle.ActionMaximize(Sender: TObject);
begin
  FEvents := FEvents + 'max;';
end;

procedure TTestPanelTitle.ActionRestore(Sender: TObject);
begin
  FEvents := FEvents + 'rest;';
end;

procedure TTestPanelTitle.ActionClose(Sender: TObject);
begin
  FEvents := FEvents + 'close;';
end;

procedure TTestPanelTitle.FormClose(Sender: TObject; var ACloseAction: TCloseAction);
begin
  FClosed := True;
  ACloseAction := caNone;
end;

function TTestPanelTitle.NewPanel(AForm: TForm): THyePanelTitle;
begin
  Result := THyePanelTitle.Create(AForm);
  Result.Title := 'Pedidos';
  Result.SubTitle := 'Consulta';
  Result.Version := '1.0.0';
  Result.Parent := AForm;
end;

procedure TTestPanelTitle.ShowWith(ABorder: TFormBorderStyle);
begin
  FForm.BorderStyle := ABorder;
  FPanel := NewPanel(FForm);
  FForm.Show;
  Pump;
end;

procedure TTestPanelTitle.ClickButton(AButton: THyeTitleButton);
var
  R: TRect;
begin
  R := FPanel.ButtonRect(AButton);
  TPanelAccess(FPanel).MouseDown(mbLeft, [ssLeft], R.Left + 5, R.Top + 10);
  TPanelAccess(FPanel).MouseUp(mbLeft, [], R.Left + 5, R.Top + 10);
  Pump;
end;

procedure TTestPanelTitle.DoubleClick;
begin
  TPanelAccess(FPanel).MouseDown(mbLeft, [ssLeft, ssDouble], 100, 20);
  TPanelAccess(FPanel).MouseUp(mbLeft, [], 100, 20);
  Pump;
end;

function TTestPanelTitle.CoversTaskbar: Boolean;
var
  Border: Integer;
begin
  Border := GetSystemMetrics(SM_CYSIZEFRAME) + GetSystemMetrics(SM_CXPADDEDBORDER);
  Result := WindowRect(FForm).Bottom > FForm.Monitor.WorkareaRect.Bottom + Border;
end;

procedure TTestPanelTitle.CheckMaximize;
var
  Before, After: Windows.TRect;
begin
  Before := WindowRect(FForm);
  FPanel.ToggleMaximize;
  Pump;
  AssertTrue('maximizada', FPanel.Maximized);
  AssertTrue('ocupa a largura', WindowRect(FForm).Right >= FForm.Monitor.WorkareaRect.Right);
  AssertFalse('não cobre a barra de tarefas', CoversTaskbar);
  FPanel.ToggleMaximize;
  Pump;
  AssertFalse('restaurada', FPanel.Maximized);
  After := WindowRect(FForm);
  AssertTrue('no mesmo lugar', EqualRect(Before, After));
end;

// A área ganha da barra original também precisa ser pintada.
procedure TTestPanelTitle.LabelAtBottom;
var
  Mark: TLabel;
  Buffered: Boolean;

  procedure Check(const AWhen: string);
  var
    DC: HDC;
  begin
    Mark.Invalidate;
    Pump;
    DC := GetDC(FForm.Handle);
    try
      AssertEquals(AWhen + ', no alto do rótulo', ColorToRGB(clRed), GetPixel(DC, 5, Mark.Top + 1));
      AssertEquals(AWhen + ', no fim da janela', ColorToRGB(clRed), GetPixel(DC, 5, FForm.ClientHeight - 2));
    finally
      ReleaseDC(FForm.Handle, DC);
    end;
  end;

begin
  Mark := TLabel.Create(FForm);
  Mark.AutoSize := False;
  Mark.Transparent := False;
  Mark.Color := clRed;
  Mark.Align := alBottom;
  Mark.Height := 40;
  Mark.Parent := FForm;
  ShowWith(bsSizeable);
  for Buffered in Boolean do
  begin
    FForm.DoubleBuffered := Buffered;
    Check('normal');
    FPanel.ToggleMaximize;
    Pump;
    Check('maximizada');
    FPanel.ToggleMaximize;
    Pump;
  end;
end;

procedure TTestPanelTitle.HidesCaption;
begin
  ShowWith(bsSizeable);
  AssertEquals('sem a barra original', 0, CaptionSize(FForm));
  AssertTrue('com a borda', GetWindowLong(FForm.Handle, GWL_STYLE) and WS_THICKFRAME <> 0);
  AssertTrue('barra pintada', BarPainted);
end;

procedure TTestPanelTitle.HideCaptionOff;
begin
  ShowWith(bsSizeable);
  FPanel.HideCaption := False;
  Pump;
  AssertTrue('barra original de volta', CaptionSize(FForm) > 0);
  FPanel.HideCaption := True;
  Pump;
  AssertEquals('escondida de novo', 0, CaptionSize(FForm));
end;

procedure TTestPanelTitle.BorderlessKeepsSize;
var
  R: Windows.TRect;
begin
  ShowWith(bsNone);
  R := WindowRect(FForm);
  AssertEquals('largura', 600, R.Right - R.Left);
  AssertEquals('altura', 300, R.Bottom - R.Top);
end;

procedure TTestPanelTitle.MaximizeWithBorder;
begin
  ShowWith(bsSizeable);
  CheckMaximize;
end;

procedure TTestPanelTitle.MaximizeBorderless;
begin
  ShowWith(bsNone);
  CheckMaximize;
end;

procedure TTestPanelTitle.DoubleClickMaximizes;
begin
  ShowWith(bsSizeable);
  DoubleClick;
  AssertTrue('maximiza', FPanel.Maximized);
  DoubleClick;
  AssertFalse('restaura', FPanel.Maximized);
  FPanel.EnableMaximizeButton := False;
  DoubleClick;
  AssertFalse('botão desligado', FPanel.Maximized);
end;

// Win + seta e arrastar para o topo da tela chegam por aqui.
procedure TTestPanelTitle.WindowsMaximizes;
begin
  ShowWith(bsSizeable);
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
  Pump;
  AssertTrue('o botão acompanha', FPanel.Maximized);
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_RESTORE, 0);
  Pump;
  AssertFalse('e volta', FPanel.Maximized);
end;

procedure TTestPanelTitle.ButtonsLayout;
var
  R: TRect;
begin
  ShowWith(bsSizeable);
  R := FPanel.ButtonRect(tbClose);
  AssertEquals('fechar encosta na direita', FPanel.ClientWidth, R.Right);
  AssertEquals('maximizar ao lado', R.Left, FPanel.ButtonRect(tbMaximize).Right);
  AssertTrue('localiza o fechar', FPanel.ButtonAt(R.Left + 1, 1) = tbClose);
  AssertTrue('fora dos botões', FPanel.ButtonAt(10, 10) = tbNone);
  FPanel.ShowMaximizeButton := False;
  AssertTrue('escondido não ocupa lugar', FPanel.ButtonRect(tbMinimize).Right = R.Left);
end;

procedure TTestPanelTitle.DisabledButton;
begin
  ShowWith(bsSizeable);
  FPanel.OnClose := @ActionClose;
  FPanel.EnableCloseButton := False;
  ClickButton(tbClose);
  AssertEquals('desligado não age', '', FEvents);
  FPanel.EnableCloseButton := True;
  ClickButton(tbClose);
  AssertEquals('ligado age', 'close;', FEvents);
end;

procedure TTestPanelTitle.Events;
begin
  ShowWith(bsSizeable);
  FForm.OnClose := @FormClose;
  FPanel.OnMinimize := @ActionMinimize;
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  FPanel.OnClose := @ActionClose;
  ClickButton(tbMinimize);
  AssertFalse('OnMinimize substitui a ação', IsIconic(FForm.Handle));
  ClickButton(tbMaximize);
  AssertTrue('OnMaximize vem depois da ação', FPanel.Maximized);
  ClickButton(tbMaximize);
  ClickButton(tbClose);
  AssertFalse('OnClose substitui a ação', FClosed);
  AssertEquals('ordem', 'min;max;rest;close;', FEvents);
end;

procedure TTestPanelTitle.CloseButtonClosesForm;
begin
  ShowWith(bsSizeable);
  FForm.OnClose := @FormClose;
  ClickButton(tbClose);
  AssertTrue('fechou', FClosed);
end;

procedure TTestPanelTitle.HandleRecreated;
begin
  ShowWith(bsSizeable);
  FForm.BorderStyle := bsNone;
  Pump;
  FForm.BorderStyle := bsSizeable;
  Pump;
  AssertEquals('continua sem a barra original', 0, CaptionSize(FForm));
end;

// Vazamento aparece no fim da execução, no relatório do heaptrc.
procedure TTestPanelTitle.CreateAndDestroy;
var
  I: Integer;
  F: TForm;
begin
  for I := 1 to 20 do
  begin
    F := NewForm;
    try
      NewPanel(F);
      F.Show;
      Application.ProcessMessages;
    finally
      F.Free;
    end;
  end;
end;

procedure TTestPanelTitle.ControlImagesReleased;
var
  Images: TImageList;
begin
  ShowWith(bsSizeable);
  Images := TImageList.Create(nil);
  FPanel.ControlImages := Images;
  Images.Free;
  AssertNull('solta a lista destruída', FPanel.ControlImages);
  Pump;
end;

// A cor da barra na tela, longe dos textos e dos botões.
function TTestPanelTitle.BarPainted: Boolean;
var
  DC: HDC;
  X: Integer;
begin
  Result := True;
  GdiFlush;
  DC := GetDC(FPanel.Handle);
  try
    for X := 20 to 40 do
      Result := Result and (GetPixel(DC, X * 10, 4) = COLORREF(ColorToRGB(FPanel.Color)));
  finally
    ReleaseDC(FPanel.Handle, DC);
  end;
end;

{ Janela sem a composição do Windows, como em sessão remota: a cada evento destes ele desenharia
  a barra antiga por cima. Confere sem processar mensagens, que é o que se vê com a aplicação
  ocupada em uma consulta. }
procedure TTestPanelTitle.WithoutComposition;
begin
  FForm.HandleNeeded;
  DwmSetWindowAttribute(FForm.Handle, DWMWA_NCRENDERING_POLICY, @DWMNCRP_DISABLED, SizeOf(DWORD));
  ShowWith(bsSizeable);
  Pump(10);
  AssertTrue('ao abrir', BarPainted);
  SendMessage(FForm.Handle, WM_NCACTIVATE, 0, 0);
  AssertTrue('ao desativar', BarPainted);
  SendMessage(FForm.Handle, WM_NCACTIVATE, 1, 0);
  AssertTrue('ao ativar', BarPainted);
  SetWindowText(FForm.Handle, 'Outro');
  AssertTrue('ao mudar o texto', BarPainted);
  SendMessage(FForm.Handle, WM_NCPAINT, 1, 0);
  AssertTrue('ao pintar a borda', BarPainted);
  AssertEquals('largura do painel', FForm.ClientWidth, FPanel.Width);
end;

procedure TTestPanelTitle.FixedBorders;
const
  BORDERS: array[0..3] of TFormBorderStyle = (bsSingle, bsDialog, bsToolWindow, bsSizeToolWin);
var
  B: TFormBorderStyle;
  P: Windows.TPoint;
  Area: TRect;
begin
  for B in BORDERS do
  begin
    ShowWith(B);
    AssertEquals('sem a barra original', 0, CaptionSize(FForm));
    CheckMaximize;
    FPanel.ToggleMaximize;
    Pump;
    // A área útil é a de trabalho do monitor, sem sobra nem corte.
    Area := FForm.Monitor.WorkareaRect;
    P := Types.Point(0, 0);
    Windows.ClientToScreen(FForm.Handle, P);
    AssertEquals('esquerda', Area.Left, P.X);
    AssertEquals('topo', Area.Top, P.Y);
    AssertEquals('largura', Area.Width, FForm.ClientWidth);
    AssertEquals('largura do painel', Area.Width, FPanel.Width);
    TearDown;
    SetUp;
  end;
end;

procedure TTestPanelTitle.MinimizedReturnsMaximized;
begin
  ShowWith(bsSingle);
  FPanel.ToggleMaximize;
  Pump;
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  ShowWindow(FForm.Handle, SW_MINIMIZE);
  Pump;
  ShowWindow(FForm.Handle, SW_RESTORE);
  Pump;
  AssertTrue('volta maximizada', IsZoomed(FForm.Handle) and FPanel.Maximized);
  AssertFalse('sem cobrir a barra de tarefas', CoversTaskbar);
  AssertEquals('sem eventos', '', FEvents);
end;

procedure TTestPanelTitle.BorderIconsRespected;
begin
  FForm.BorderIcons := [biSystemMenu];
  ShowWith(bsSizeable);
  AssertTrue('sem maximizar e minimizar', IsRectEmpty(FPanel.ButtonRect(tbMaximize))
    and IsRectEmpty(FPanel.ButtonRect(tbMinimize)));
  AssertFalse('com o fechar', IsRectEmpty(FPanel.ButtonRect(tbClose)));
  DoubleClick;
  AssertFalse('duplo clique não maximiza', FPanel.Maximized);
end;

procedure TTestPanelTitle.BorderIconsChanged;
begin
  ShowWith(bsSizeable);
  FForm.BorderIcons := [biSystemMenu, biMinimize];
  Pump;
  AssertTrue('some o maximizar', IsRectEmpty(FPanel.ButtonRect(tbMaximize)));
  AssertEquals('minimizar ocupa o lugar', FPanel.ButtonRect(tbClose).Left, FPanel.ButtonRect(tbMinimize).Right);
  AssertEquals('continua sem a barra original', 0, CaptionSize(FForm));
  FForm.BorderIcons := [];
  Pump;
  AssertTrue('sem ícones, some o fechar', IsRectEmpty(FPanel.ButtonRect(tbClose)));
end;

procedure TTestPanelTitle.DialogOnlyCloses;
begin
  ShowWith(bsDialog);
  AssertTrue('sem maximizar e minimizar', IsRectEmpty(FPanel.ButtonRect(tbMaximize))
    and IsRectEmpty(FPanel.ButtonRect(tbMinimize)));
  AssertFalse('com o fechar', IsRectEmpty(FPanel.ButtonRect(tbClose)));
  DoubleClick;
  AssertFalse('duplo clique não maximiza', FPanel.Maximized);
end;

// Há aplicação com bsNone e BorderIcons = []: os botões dela não podem sumir.
procedure TTestPanelTitle.BorderlessIgnoresBorderIcons;
begin
  FForm.BorderIcons := [];
  ShowWith(bsNone);
  AssertFalse('mostra os três', IsRectEmpty(FPanel.ButtonRect(tbMaximize))
    or IsRectEmpty(FPanel.ButtonRect(tbMinimize)) or IsRectEmpty(FPanel.ButtonRect(tbClose)));
  CheckMaximize;
end;

procedure TTestPanelTitle.EmbeddedForm;
var
  Child: TForm;
  Before: Integer;
begin
  FForm.OnClose := @FormClose;
  FForm.Show;
  Pump;
  Before := CaptionSize(FForm);
  Child := TForm.CreateNew(FForm);
  Child.BorderStyle := bsNone;
  Child.Parent := FForm;
  Child.SetBounds(20, 20, 300, 200);
  FPanel := NewPanel(Child);
  Child.Show;
  Pump;
  AssertEquals('a barra do principal continua', Before, CaptionSize(FForm));
  AssertTrue('só o fechar aparece', IsRectEmpty(FPanel.ButtonRect(tbMinimize))
    and IsRectEmpty(FPanel.ButtonRect(tbMaximize)) and not IsRectEmpty(FPanel.ButtonRect(tbClose)));
  DoubleClick;
  FPanel.ToggleMaximize;
  FPanel.MinimizeForm;
  Pump;
  AssertFalse('não maximiza', FPanel.Maximized or IsZoomed(FForm.Handle));
  AssertFalse('não minimiza', IsIconic(FForm.Handle) or IsIconic(Child.Handle));
  AssertEquals('mesma largura', 300, Child.Width);
  FPanel.OnMinimize := @ActionMinimize;
  ClickButton(tbMinimize);
  AssertEquals('com OnMinimize, o botão aparece e avisa', 'min;', FEvents);
  ClickButton(tbClose);
  AssertFalse('não fecha o principal', FClosed);
  AssertFalse('fecha a tela embutida', Child.Visible);
end;

procedure TTestPanelTitle.EmbeddedThenDetached;
begin
  FForm.Show;
  Pump;
  FDialog := NewForm;
  try
    FPanel := NewPanel(FDialog);
    FDialog.Parent := FForm;
    FDialog.Show;
    Pump;
    AssertTrue('a barra do principal continua', CaptionSize(FForm) > 0);
    FDialog.Parent := nil;
    Pump;
    AssertEquals('solto, esconde a própria barra', 0, CaptionSize(FDialog));
    AssertFalse('e mostra os botões', IsRectEmpty(FPanel.ButtonRect(tbMaximize)));
  finally
    FreeAndNil(FDialog);
  end;
end;

procedure TTestPanelTitle.AddMenu;
var
  Item: TMenuItem;
begin
  FForm.Menu := TMainMenu.Create(FForm);
  Item := TMenuItem.Create(FForm);
  Item.Caption := 'Arquivo';
  FForm.Menu.Items.Add(Item);
end;

procedure TTestPanelTitle.MainMenuVisible;
var
  R: Windows.TRect;
  P: Windows.TPoint;
begin
  AddMenu;
  ShowWith(bsSizeable);
  GetMenuItemRect(FForm.Handle, GetMenu(FForm.Handle), 0, R);
  P := Types.Point(0, 0);
  Windows.ClientToScreen(FForm.Handle, P);
  AssertTrue('o menu fica acima do painel', R.Bottom <= P.Y);
  AssertTrue('a barra pinta', BarPainted);
  CheckMaximize;
end;

procedure TTestPanelTitle.MainMenuRemoved;
var
  M: TMainMenu;
begin
  ShowWith(bsSizeable);
  AddMenu;
  Pump;
  AssertTrue('menu posto depois', CaptionSize(FForm) > 0);
  M := FForm.Menu;
  FForm.Menu := nil;
  M.Free;
  FForm.Width := FForm.Width + 20;   // a LCL não avisa a janela de que o menu saiu
  Pump;
  AssertEquals('sem o menu, esconde a barra', 0, CaptionSize(FForm));
end;

procedure TTestPanelTitle.SecondPanelFreed;
begin
  ShowWith(bsSizeable);
  NewPanel(FForm).Free;
  FForm.Width := FForm.Width + 20;
  Pump;
  AssertEquals('continua sem a barra original', 0, CaptionSize(FForm));
end;

procedure TTestPanelTitle.FirstPanelFreed;
var
  Holder: TPanel;
  Second: THyePanelTitle;
begin
  ShowWith(bsSizeable);
  Holder := TPanel.Create(FForm);   // o segundo, dentro de outro painel
  Holder.Align := alClient;
  Holder.Parent := FForm;
  Second := NewPanel(FForm);
  Second.Parent := Holder;
  Pump;
  FreeAndNil(FPanel);
  Pump;
  AssertEquals('o segundo assume', 0, CaptionSize(FForm));
  FForm.Width := FForm.Width + 20;
  Pump;
  AssertEquals('e continua ao redimensionar', 0, CaptionSize(FForm));
  Second.Free;
  Pump;
  AssertTrue('sem nenhum, a barra original volta', CaptionSize(FForm) > 0);
end;

procedure TTestPanelTitle.TwoPanelsRecreated;
begin
  ShowWith(bsSizeable);
  NewPanel(FForm);
  FForm.BorderStyle := bsNone;
  Pump;
  FForm.BorderStyle := bsSizeable;
  Pump;
  AssertEquals('continua sem a barra original', 0, CaptionSize(FForm));
end;

procedure TTestPanelTitle.PanelFreed;
begin
  ShowWith(bsSizeable);
  FreeAndNil(FPanel);
  Pump;
  AssertTrue('a barra original volta', CaptionSize(FForm) > 0);
end;

procedure TTestPanelTitle.DialogTimer(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  FPanel.MinimizeForm;
  Pump;
  // Ou o principal minimiza junto, ou o diálogo não minimiza.
  FDialogOk := not IsIconic(FDialog.Handle) or not IsWindowVisible(FForm.Handle) or IsIconic(FForm.Handle);
  Application.Restore;
  Pump;
  FDialog.ModalResult := mrOk;
end;

procedure TTestPanelTitle.MinimizeModal;
var
  Timer: TTimer;
begin
  FForm.Show;
  Pump;
  FDialog := NewForm;
  try
    FPanel := NewPanel(FDialog);
    Timer := TTimer.Create(FDialog);
    Timer.Interval := 200;
    Timer.OnTimer := @DialogTimer;
    FDialog.ShowModal;
  finally
    FreeAndNil(FDialog);
  end;
  AssertTrue('o principal não fica visível e bloqueado', FDialogOk);
  AssertFalse('voltou ao normal', IsIconic(FForm.Handle));
end;

procedure TTestPanelTitle.EventsWhenWindowsMaximizes;
begin
  ShowWith(bsSizeable);
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
  Pump;
  AssertEquals('maximizar', 'max;', FEvents);
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_RESTORE, 0);
  Pump;
  AssertEquals('restaurar', 'max;rest;', FEvents);
  FForm.Width := FForm.Width + 20;
  Pump;
  AssertEquals('redimensionar não avisa', 'max;rest;', FEvents);
end;

procedure TTestPanelTitle.OpenMaximizedWithoutEvent;
begin
  FForm.WindowState := wsMaximized;
  FPanel := NewPanel(FForm);
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  FForm.Show;
  Pump;
  AssertTrue('abre maximizada', FPanel.Maximized);
  AssertEquals('sem evento ao abrir', '', FEvents);
  ClickButton(tbMaximize);
  AssertEquals('restaurar avisa', 'rest;', FEvents);
end;

procedure TTestPanelTitle.RecreatedMaximizedWithoutEvent;
begin
  ShowWith(bsSizeable);
  FPanel.ToggleMaximize;
  Pump;
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  FForm.BorderStyle := bsSingle;
  Pump;
  AssertTrue('continua maximizada', FPanel.Maximized);
  AssertEquals('sem evento', '', FEvents);
end;

// O aviso fica na fila; o painel pode ser destruído antes dele.
procedure TTestPanelTitle.PanelFreedInsideEvent;
begin
  ShowWith(bsSizeable);
  FPanel.OnMaximize := @ActionMaximize;
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
  FreeAndNil(FPanel);
  Pump;
  AssertEquals('sem evento de painel destruído', '', FEvents);
end;

procedure TTestPanelTitle.TopEdge;
begin
  ShowWith(bsSizeable);
  TPanelAccess(FPanel).MouseMove([], 200, 1);
  AssertTrue('em cima', FPanel.Cursor = crSizeNS);
  TPanelAccess(FPanel).MouseMove([], 1, 1);
  AssertTrue('canto esquerdo', FPanel.Cursor = crSizeNWSE);
  TPanelAccess(FPanel).MouseMove([], FPanel.ClientWidth - 1, 1);
  AssertTrue('canto direito', FPanel.Cursor = crSizeNESW);
  TPanelAccess(FPanel).MouseMove([], 200, 30);
  AssertTrue('no meio', FPanel.Cursor = crDefault);
end;

procedure TTestPanelTitle.PanelAwayFromTop;
var
  Above: TPanel;
begin
  ShowWith(bsSizeable);
  Above := TPanel.Create(FForm);
  Above.Height := 40;
  Above.Top := 0;
  Above.Align := alTop;
  Above.Parent := FForm;
  FPanel.Top := 100;
  Pump;
  AssertTrue('painel abaixo', FPanel.Top >= 40);
  TPanelAccess(FPanel).MouseMove([], 200, 1);
  AssertTrue('não redimensiona', FPanel.Cursor = crDefault);
end;

// Primeira linha com a cor do subtítulo.
function TTestPanelTitle.SubtitleTop: Integer;
var
  Bitmap: Graphics.TBitmap;
  X: Integer;
begin
  Bitmap := Graphics.TBitmap.Create;
  try
    Bitmap.SetSize(FPanel.Width, FPanel.Height);
    FPanel.PaintTo(Bitmap.Canvas, 0, 0);
    for Result := 0 to Bitmap.Height - 1 do
      for X := 0 to 200 do
        if Bitmap.Canvas.Pixels[X, Result] = clLime then
          Exit;
    Result := -1;
  finally
    Bitmap.Free;
  end;
end;

procedure TTestPanelTitle.SubtitleBelowLargeTitle;
var
  Normal: Integer;
begin
  ShowWith(bsSizeable);
  FPanel.Height := 120;
  FPanel.SubTitle := '█';
  FPanel.SubTitleFont.Color := clLime;
  Normal := SubtitleTop;
  AssertTrue('no lugar de sempre', (Normal >= 40) and (Normal < 50));
  FPanel.TitleFont.Size := 40;
  AssertTrue('desce com o título', SubtitleTop > Normal + 15);
  FPanel.Title := '';
  AssertEquals('sem título, no lugar de sempre', Normal, SubtitleTop);
end;

// Um PPI de fonte diferente do da tela, como no segundo monitor: nada pode quebrar.
procedure TTestPanelTitle.MixedScales;
begin
  ShowWith(bsSingle);
  TPanelAccess(FPanel).ScaleFontsPPI(144, 1.5);
  AssertEquals('os botões crescem', 66, FPanel.ButtonRect(tbClose).Width);
  CheckMaximize;
end;

procedure TTestPanelTitle.KeyboardOff;
begin
  ShowWith(bsSizeable);
  AssertFalse('fora do Tab', FPanel.TabStop);
  FPanel.OnClose := @ActionClose;
  SendMessage(FPanel.Handle, WM_KEYDOWN, VK_RETURN, 0);
  SendMessage(FPanel.Handle, WM_KEYDOWN, VK_SPACE, 0);
  Pump;
  AssertEquals('teclas não agem', '', FEvents);
end;

procedure TTestPanelTitle.Keyboard;

  procedure Press(AKey: Word);
  begin
    SendMessage(FPanel.Handle, WM_KEYDOWN, AKey, 0);
    Pump(2);
  end;

var
  Edit: TEdit;
begin
  ShowWith(bsSizeable);
  FPanel.OnMinimize := @ActionMinimize;
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  FPanel.OnClose := @ActionClose;
  Edit := TEdit.Create(FForm);
  Edit.Top := 100;
  Edit.Parent := FForm;
  Edit.SetFocus;
  FPanel.TabStop := True;
  FForm.SelectNext(Edit, True, True);
  AssertTrue('chega pelo Tab', FPanel.Focused);
  Press(VK_RETURN);
  AssertEquals('começa no da esquerda', 'min;', FEvents);
  Press(VK_LEFT);
  Press(VK_SPACE);
  AssertEquals('não passa da ponta', 'min;min;', FEvents);
  FPanel.EnableMaximizeButton := False;
  Press(VK_RIGHT);
  Press(VK_SPACE);
  AssertEquals('pula o desligado', 'min;min;close;', FEvents);
  FPanel.EnableMaximizeButton := True;
  Press(VK_LEFT);
  Press(VK_RETURN);
  AssertEquals('maximiza', 'min;min;close;max;', FEvents);
  Press(VK_RETURN);
  AssertEquals('o foco continua nele', 'min;min;close;max;rest;', FEvents);
  Edit.SetFocus;
  Press(VK_RETURN);
  AssertEquals('sem o foco, não age', 'min;min;close;max;rest;', FEvents);
end;

procedure TTestPanelTitle.MenuTimer(Sender: TObject);
var
  Info: TGUIThreadInfo;
begin
  TTimer(Sender).Enabled := False;
  Info := Default(TGUIThreadInfo);
  Info.cbSize := SizeOf(Info);
  GetGUIThreadInfo(GetCurrentThreadId, @Info);
  if Info.flags and GUI_SYSTEMMENUMODE <> 0 then
    FEvents := FEvents + 'menu;';
  SendMessage(FForm.Handle, WM_CANCELMODE, 0, 0);
end;

// Alt + espaço: com a barra original escondida, o menu do sistema continua.
procedure TTestPanelTitle.SystemMenuKey;
var
  Timer: TTimer;
begin
  ShowWith(bsSizeable);
  Timer := TTimer.Create(FForm);
  Timer.Interval := 200;
  Timer.OnTimer := @MenuTimer;
  SendMessage(FForm.Handle, WM_SYSCOMMAND, SC_KEYMENU, Ord(' '));
  AssertEquals('menu;', FEvents);
end;

function TTestPanelTitle.Access: IAccessible;
begin
  Result := nil;
  AssertEquals('objeto', S_OK, AccessibleObjectFromWindow(FPanel.Handle, OBJID_CLIENT, IAccessible, Result));
end;

function Child(AIndex: Integer): TVarData;
begin
  Result := Default(TVarData);
  Result.vtype := varInteger;
  Result.vinteger := AIndex;
end;

procedure SysFreeString(AText: PWideChar); stdcall; external 'oleaut32.dll';

function TTestPanelTitle.AccessText(AChild: Integer): string;
var
  P: PWideChar;
begin
  AssertEquals('nome', S_OK, Access.get_accName(Child(AChild), P));
  Result := UTF8Encode(WideString(P));
  SysFreeString(P);
end;

procedure TTestPanelTitle.ScreenReader;
var
  Edit: TEdit;
  Count, X, Y, W, H: LongInt;
  V: TVarData;
  R: TRect;
  D: IDispatch;
begin
  ShowWith(bsSizeable);
  FPanel.OnClose := @ActionClose;
  Edit := TEdit.Create(FForm);
  Edit.Parent := FPanel;
  Edit.Left := 200;
  Pump;
  AssertEquals(S_OK, Access.get_accChildCount(Count));
  AssertEquals('três botões e o campo', 4, Count);
  AssertEquals('a barra', 'Pedidos, Consulta', AccessText(0));
  AssertEquals('Minimizar', AccessText(1));
  AssertEquals('Maximizar', AccessText(2));
  AssertEquals('Fechar', AccessText(3));
  AssertEquals('botão não é objeto', S_FALSE, Access.get_accChild(Child(1), D));
  AssertEquals('a janela é', S_OK, Access.get_accChild(Child(4), D));
  AssertTrue('e responde', Assigned(D));
  D := nil;
  AssertEquals('não existe', E_INVALIDARG, Access.get_accChild(Child(5), D));
  FPanel.ToggleMaximize;
  Pump;
  AssertEquals('acompanha a janela', 'Restaurar', AccessText(2));
  FPanel.ToggleMaximize;
  Pump;

  AssertEquals(S_OK, Access.accLocation(X, Y, W, H, Child(3)));
  R := FPanel.ClientToScreen(FPanel.ButtonRect(tbClose));
  AssertTrue('lugar', (X = R.Left) and (Y = R.Top) and (W = R.Width) and (H = R.Height));
  AssertEquals(S_OK, Access.accHitTest(X + 2, Y + 2, V));
  AssertEquals('botão no ponto', 3, V.vinteger);

  FPanel.EnableCloseButton := False;
  AssertEquals(S_OK, Access.get_accState(Child(3), V));
  AssertEquals('desligado', 1, V.vinteger);
  FPanel.EnableCloseButton := True;
  AssertEquals(S_OK, Access.accDoDefaultAction(Child(3)));
  AssertEquals('a ação vem depois da resposta', '', FEvents);
  Pump;
  AssertEquals('close;', FEvents);
  FPanel.ShowMinimizeButton := False;
  AssertEquals('escondido não aparece', 'Maximizar', AccessText(1));
end;

procedure TTestPanelTitle.ScreenReaderAfterFree;
var
  Kept: IAccessible;
  Count: LongInt;
begin
  ShowWith(bsSizeable);
  Kept := Access;
  FreeAndNil(FPanel);
  Pump;
  AssertTrue('responde que não existe mais', Kept.get_accChildCount(Count) <> S_OK);
end;

// O Win32BuildNumber responde pelo manifesto, e não pelo Windows.
function IsWindows11: Boolean;
var
  GetVersion: function(AInfo: POSVersionInfo): LongInt; stdcall;
  Info: TOSVersionInfo;
begin
  Pointer(GetVersion) := GetProcAddress(GetModuleHandle('ntdll.dll'), 'RtlGetVersion');
  Info := Default(TOSVersionInfo);
  Info.dwOSVersionInfoSize := SizeOf(Info);
  GetVersion(@Info);
  Result := Info.dwBuildNumber >= 22000;
end;

function TTestPanelTitle.HitTest(AButton: THyeTitleButton): Integer;
var
  P: TPoint;
begin
  P := FPanel.ClientToScreen(FPanel.ButtonRect(AButton).CenterPoint);
  Result := SendMessage(FPanel.Handle, WM_NCHITTEST, 0, MAKELPARAM(Word(P.X), Word(P.Y)));
  if Result = HTTRANSPARENT then
    Result := SendMessage(FForm.Handle, WM_NCHITTEST, 0, MAKELPARAM(Word(P.X), Word(P.Y)));
end;

procedure TTestPanelTitle.MouseAt(AMessage: UINT; AButton: THyeTitleButton);
var
  P: TPoint;
begin
  P := FPanel.ClientToScreen(FPanel.ButtonRect(AButton).CenterPoint);
  SendMessage(FForm.Handle, AMessage, HTMAXBUTTON, MAKELPARAM(Word(P.X), Word(P.Y)));
end;

procedure TTestPanelTitle.SnapLayouts;
begin
  if not IsWindows11 then
    Ignore('só no Windows 11');
  ShowWith(bsSizeable);
  FPanel.OnMaximize := @ActionMaximize;
  FPanel.OnRestore := @ActionRestore;
  AssertEquals('sobre o maximizar', HTMAXBUTTON, HitTest(tbMaximize));
  AssertEquals('sobre o fechar', HTCLIENT, HitTest(tbClose));
  MouseAt(WM_NCLBUTTONDOWN, tbMaximize);
  AssertFalse('só age ao soltar', FPanel.Maximized);
  MouseAt(WM_NCLBUTTONUP, tbMaximize);
  Pump;
  AssertTrue('maximiza', FPanel.Maximized);
  AssertEquals('maximizada, também', HTMAXBUTTON, HitTest(tbMaximize));
  MouseAt(WM_NCLBUTTONDOWN, tbMaximize);
  MouseAt(WM_NCLBUTTONUP, tbMaximize);
  Pump;
  AssertEquals('um evento de cada', 'max;rest;', FEvents);
  MouseAt(WM_NCLBUTTONDOWN, tbMaximize);
  SendMessage(FForm.Handle, WM_NCMOUSELEAVE, 0, 0);
  MouseAt(WM_NCLBUTTONUP, tbMaximize);
  Pump;
  AssertEquals('soltar fora desiste', 'max;rest;', FEvents);
end;

procedure TTestPanelTitle.SnapOnlyWhereItApplies;
var
  Holder: TPanel;
begin
  ShowWith(bsSizeable);
  FPanel.EnableMaximizeButton := False;
  AssertEquals('desligado', HTCLIENT, HitTest(tbMaximize));
  FPanel.EnableMaximizeButton := True;
  Holder := TPanel.Create(FForm);
  Holder.Align := alTop;
  Holder.Height := 64;
  Holder.Parent := FForm;
  FPanel.Parent := Holder;
  Pump;
  AssertEquals('dentro de outro painel, o clique é o comum', HTCLIENT, HitTest(tbMaximize));
  FPanel.Parent := FForm;
  FForm.BorderStyle := bsNone;
  Pump;
  AssertEquals('sem borda', HTCLIENT, HitTest(tbMaximize));
end;

initialization
  RegisterTest(TTestPanelTitle);
end.
