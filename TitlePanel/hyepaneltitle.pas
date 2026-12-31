unit HyePanelTitle;

{ THyePanelTitle: barra de título própria no lugar da original do Windows.

  - Form com borda (bsSizeable, o padrão): some só a barra original. Continuam a borda, a
    sombra, o redimensionar e o encaixe nos cantos da tela (HideCaption). Em sessão remota sem
    a composição do Windows, a borda é desenhada aqui, fina e na cor da barra.
  - Form com BorderStyle = bsNone: janela sem borda nenhuma, de tamanho fixo.

  Mostra título, subtítulo e versão, e os botões minimizar, maximizar/restaurar e fechar.
  Arrastar a barra move a janela; duplo clique maximiza ou restaura.

  Os botões usam ControlImages. Sem lista de imagens, ou com UseGlyphs = True, são desenhados
  pelo próprio componente na cor de TitleFont, para acompanhar o tema da aplicação.

  Com TabStop = True, a barra entra na ordem do Tab: as setas trocam de botão, Enter ou espaço
  aperta. Os leitores de tela veem os botões de qualquer jeito (hyetitleaccess.pas).

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, LMessages, LazUTF8, Windows, MultiMon,
  Controls, ExtCtrls, Graphics, Forms, ImgList, HyeTitleAccess;

type
  TWindowActionEvent = procedure(Sender: TObject) of object;

  // O mesmo tipo, para quando outra unit da aplicação tiver um com o nome curto.
  THyeWindowActionEvent = TWindowActionEvent;

  THyeTitleButton = (tbNone, tbClose, tbMaximize, tbMinimize);

  { O tema da aplicação, do pacote hyeapptheme, sem depender dele. A mesma declaração está na unit
    HyeTheme: mudar um campo exige mudar lá. Colors: TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;
    Count: Integer;
    Colors, OldColors: PColor;
  end;

  { THyePanelTitle }

  THyePanelTitle = class(TPanel)
  private
    FThemed: Boolean;       // há um tema na aplicação
    FThemeColors: array[0..3] of TColor;   // o que o tema pôs no fundo e nas três letras; clNone: nada
    FTitle: string;
    FSubTitle: string;
    FVersion: string;
    FLineColor: TColor;
    FControlImages: TImageList;
    FCloseImageIndex: Integer;
    FMaximizeImageIndex: Integer;
    FRestoreImageIndex: Integer;
    FMinimizeImageIndex: Integer;
    FUseGlyphs: Boolean;
    FHideCaption: Boolean;
    FHookedForm: HWND;          // form que está sem a barra original
    FSkipErase: Boolean;        // o fundo é pintado por PaintFullClient
    FFrameOverdrawn: Boolean;   // o Windows foi visto desenhando a moldura antiga
    FShowMinimizeButton: Boolean;
    FShowMaximizeButton: Boolean;
    FShowCloseButton: Boolean;
    FShowVersionLine: Boolean;
    FEnableMinimizeButton: Boolean;
    FEnableMaximizeButton: Boolean;
    FEnableCloseButton: Boolean;
    FTitleFont: TFont;
    FSubTitleFont: TFont;
    FVersionFont: TFont;

    FMaximized: Boolean;
    FReported: Boolean;         // o último estado avisado por OnMaximize ou OnRestore
    FOpened: Boolean;           // a barra já apareceu na tela
    FNormalBounds: TRect;       // lugar da janela fora do maximizado
    FHot: THyeTitleButton;      // botão sob o mouse
    FDown: THyeTitleButton;     // botão apertado
    FKeyButton: THyeTitleButton;   // botão com o foco do teclado
    FAccess: THyeTitleAccess;      // o que o leitor de tela recebeu
    FAccessRef: IUnknown;          // mantém FAccess vivo
    FDragArmed: Boolean;        // apertou na barra; vira arrasto quando o mouse andar
    FDragStart: TPoint;

    FOnMinimize: TWindowActionEvent;
    FOnMaximize: TWindowActionEvent;
    FOnRestore: TWindowActionEvent;
    FOnClose: TWindowActionEvent;

    procedure SetTitle(const AValue: string);
    procedure SetSubTitle(const AValue: string);
    procedure SetVersion(const AValue: string);
    procedure SetLineColor(const AValue: TColor);
    procedure SetControlImages(const AValue: TImageList);
    procedure SetCloseImageIndex(const AValue: Integer);
    procedure SetMaximizeImageIndex(const AValue: Integer);
    procedure SetRestoreImageIndex(const AValue: Integer);
    procedure SetMinimizeImageIndex(const AValue: Integer);
    procedure SetUseGlyphs(const AValue: Boolean);
    procedure SetHideCaption(const AValue: Boolean);
    procedure SetShowMinimizeButton(const AValue: Boolean);
    procedure SetShowMaximizeButton(const AValue: Boolean);
    procedure SetShowCloseButton(const AValue: Boolean);
    procedure SetShowVersionLine(const AValue: Boolean);
    procedure SetMinimizeButton(const AValue: Boolean);
    procedure SetMaximizeButton(const AValue: Boolean);
    procedure SetCloseButton(const AValue: Boolean);
    procedure SetTitleFont(const AValue: TFont);
    procedure SetSubTitleFont(const AValue: TFont);
    procedure SetVersionFont(const AValue: TFont);

    function NewFont(ASize: Integer; AStyle: TFontStyles): TFont;
    procedure FontModified(Sender: TObject);
    procedure SetBoolean(var AField: Boolean; AValue: Boolean);
    procedure SetInteger(var AField: Integer; AValue: Integer);

    function DrawsGlyphs: Boolean;
    function IsButtonVisible(AButton: THyeTitleButton): Boolean;
    function IsButtonEnabled(AButton: THyeTitleButton): Boolean;
    function ButtonCaption(AButton: THyeTitleButton): string;
    procedure PressButton(AButton: THyeTitleButton);
    procedure QueuedPress(Data: PtrInt);
    procedure SetKeyButton(AButton: THyeTitleButton);
    function NextButton(AFrom, AStep: Integer): THyeTitleButton;
    function ButtonNumber(AButton: THyeTitleButton): Integer;
    function AccessObject: IUnknown;
    procedure NotifyName(AButton: THyeTitleButton);
    procedure LeaveSnap;
    procedure SnapClick(APressed: Boolean);
    function SnapsAt(const AScreen: TPoint): Boolean;
    function ButtonImageIndex(AButton: THyeTitleButton): Integer;
    function ButtonsLeft: Integer;
    procedure SetHot(AButton: THyeTitleButton);
    procedure PaintButton(AButton: THyeTitleButton);
    procedure PaintGlyph(AButton: THyeTitleButton; const ARect: TRect; AColor: TColor);
    procedure PaintLabel(const AText: string; AFont: TFont; const ARect: TRect; AAlign: TAlignment);

    function OwnerForm: TForm;
    function IsEmbedded: Boolean;
    procedure ReportState(Data: PtrInt);
    procedure HookCaption;
    procedure UnhookCaption;
    function DrawsFrame: Boolean;
    procedure FrameOverdrawn;
    procedure RefreshForm;
    procedure PaintFrame;
    function TopEdgeAt(X, Y: Integer): Integer;
    procedure RestoreForm(AForm: TForm);
    procedure DragForm;
    procedure CMColorChanged(var Message: TLMessage); message CM_COLORCHANGED;
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
    procedure FollowCurrentTheme;
  protected
    procedure Loaded; override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Paint; override;
    procedure Resize; override;
    procedure SetName(const AValue: TComponentName); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EraseBackground(DC: HDC); override;
    procedure ScaleFontsPPI(const AToPPI: Integer; const AProportion: Double); override;
    procedure FixDesignFontsPPI(const ADesignTimePPI: Integer); override;

    // O que os botões fazem, para chamar por código (atalho, menu).
    procedure MinimizeForm;
    procedure ToggleMaximize;
    procedure CloseForm;

    { Informa que a janela já foi aberta maximizada (ou não). Se ela abriu maximizada, preencha
      também NormalBounds; sem isso, restaurar a deixa centralizada, com 3/4 da tela. }
    procedure UpdateMaximizeState(IsMaximized: Boolean);

    // Área do botão dentro da barra; vazia se ele não aparece.
    function ButtonRect(AButton: THyeTitleButton): TRect;
    function ButtonAt(X, Y: Integer): THyeTitleButton;

    property Maximized: Boolean read FMaximized;
    property NormalBounds: TRect read FNormalBounds write FNormalBounds;
  published
    property Title: string read FTitle write SetTitle;
    property SubTitle: string read FSubTitle write SetSubTitle;
    property Version: string read FVersion write SetVersion;

    property LineColor: TColor read FLineColor write SetLineColor default $000A9BFA;

    property TitleFont: TFont read FTitleFont write SetTitleFont;
    property SubTitleFont: TFont read FSubTitleFont write SetSubTitleFont;
    property VersionFont: TFont read FVersionFont write SetVersionFont;

    property ControlImages: TImageList read FControlImages write SetControlImages;
    property CloseImageIndex: Integer read FCloseImageIndex write SetCloseImageIndex default -1;
    property MaximizeImageIndex: Integer read FMaximizeImageIndex write SetMaximizeImageIndex default -1;
    property RestoreImageIndex: Integer read FRestoreImageIndex write SetRestoreImageIndex default -1;
    property MinimizeImageIndex: Integer read FMinimizeImageIndex write SetMinimizeImageIndex default -1;
    // Botões desenhados na cor de TitleFont, mesmo havendo ControlImages.
    property UseGlyphs: Boolean read FUseGlyphs write SetUseGlyphs default False;

    // Esconde a barra de título original do form. Sem efeito com BorderStyle = bsNone.
    property HideCaption: Boolean read FHideCaption write SetHideCaption default True;

    property ShowMinimizeButton: Boolean read FShowMinimizeButton write SetShowMinimizeButton default True;
    property ShowMaximizeButton: Boolean read FShowMaximizeButton write SetShowMaximizeButton default True;
    property ShowCloseButton: Boolean read FShowCloseButton write SetShowCloseButton default True;
    property ShowVersionLine: Boolean read FShowVersionLine write SetShowVersionLine default True;

    property EnableMinimizeButton: Boolean read FEnableMinimizeButton write SetMinimizeButton default True;
    property EnableMaximizeButton: Boolean read FEnableMaximizeButton write SetMaximizeButton default True;
    property EnableCloseButton: Boolean read FEnableCloseButton write SetCloseButton default True;

    // OnMinimize e OnClose substituem a ação padrão; OnMaximize e OnRestore vêm depois dela.
    property OnMinimize: TWindowActionEvent read FOnMinimize write FOnMinimize;
    property OnMaximize: TWindowActionEvent read FOnMaximize write FOnMaximize;
    property OnRestore: TWindowActionEvent read FOnRestore write FOnRestore;
    property OnClose: TWindowActionEvent read FOnClose write FOnClose;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyepaneltitle_icons.res}

resourcestring
  rsFechar = 'Fechar';
  rsMinimizar = 'Minimizar';
  rsMaximizar = 'Maximizar';
  rsRestaurar = 'Restaurar';
  rsTitulo = 'Título';
  rsSubtitulo = 'Subtítulo';

const
  // Medidas a 96 DPI.
  MARGIN = 8;
  SUBTITLE_TOP = 40;    // desce se o título for mais alto
  IMAGE_SIZE = 20;
  GLYPH_WIDTH = 44;     // área de clique do botão desenhado
  GLYPH_HEIGHT = 32;
  GLYPH_SIZE = 10;
  CLOSE_HOT_COLOR = TColor($002311E8);
  TOP_EDGE = 5;         // faixa que redimensiona pela borda de cima
  FRAME_MARK = COLORREF($00FD01FE);   // cor que o tema não usa
  THIN_FRAME = 4;       // borda desenhada aqui, quando o Windows não compõe a janela

  DWMWA_NCRENDERING_ENABLED = 1;
  WM_NCUAHDRAWCAPTION = $00AE;      // sem documentação: o tema pedindo para desenhar a barra
  WM_NCUAHDRAWFRAME = $00AF;
  WM_DWMCOMPOSITIONCHANGED = $031E;
  WM_DWMNCRENDERINGCHANGED = $031F;
  TME_NONCLIENT = $10;

type
  TSubclassProc = function(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
    AId, AData: PtrUInt): LRESULT; stdcall;

// Por número: a comctl32 sem temas não exporta os nomes.
function SetWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId, AData: PtrUInt): BOOL; stdcall;
  external 'comctl32.dll' index 410;
function RemoveWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId: PtrUInt): BOOL; stdcall;
  external 'comctl32.dll' index 412;
function GetWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId: PtrUInt; AData: PPtrUInt): BOOL; stdcall;
  external 'comctl32.dll' index 411;
function DefSubclassProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' index 413;

function DwmGetWindowAttribute(AWnd: HWND; AAttribute: DWORD; AValue: Pointer; ASize: DWORD): HRESULT; stdcall;
  external 'dwmapi.dll';

type
  TGetDpiForWindow = function(AWnd: HWND): UINT; stdcall;
  TGetSystemMetricsForDpi = function(AIndex: Integer; ADpi: UINT): Integer; stdcall;
  TAdjustWindowRectExForDpi = function(ARect: PRECT; AStyle: DWORD; AMenu: BOOL; AExStyle: DWORD; ADpi: UINT): BOOL; stdcall;

var
  // Do Windows 10 1607 em diante; nil nos mais antigos, que têm uma escala só.
  GetDpiForWindow: TGetDpiForWindow;
  GetSystemMetricsForDpi: TGetSystemMetricsForDpi;
  AdjustWindowRectExForDpi: TAdjustWindowRectExForDpi;
  IsWindows11: Boolean;

procedure LoadSystem;
type
  TRtlGetVersion = function(AInfo: POSVersionInfo): LongInt; stdcall;
var
  User: HMODULE;
  GetVersion: TRtlGetVersion;
  Info: TOSVersionInfo;
begin
  User := GetModuleHandle('user32.dll');
  Pointer(GetDpiForWindow) := GetProcAddress(User, 'GetDpiForWindow');
  Pointer(GetSystemMetricsForDpi) := GetProcAddress(User, 'GetSystemMetricsForDpi');
  Pointer(AdjustWindowRectExForDpi) := GetProcAddress(User, 'AdjustWindowRectExForDpi');
  // GetVersionEx responde pela compatibilidade declarada no manifesto, e não pelo Windows.
  Pointer(GetVersion) := GetProcAddress(GetModuleHandle('ntdll.dll'), 'RtlGetVersion');
  Info := Default(TOSVersionInfo);
  Info.dwOSVersionInfoSize := SizeOf(Info);
  if Assigned(GetVersion) then
    GetVersion(@Info);
  IsWindows11 := Info.dwBuildNumber >= 22000;
end;

function HasWindowDpi: Boolean;
begin
  Result := Assigned(GetDpiForWindow) and Assigned(GetSystemMetricsForDpi) and Assigned(AdjustWindowRectExForDpi);
end;

// Medida do Windows na escala do monitor em que a janela está, e não na do principal.
function WindowMetric(AWnd: HWND; AIndex: Integer): Integer;
begin
  if HasWindowDpi then
    Result := GetSystemMetricsForDpi(AIndex, GetDpiForWindow(AWnd))
  else
    Result := GetSystemMetrics(AIndex);
end;

{ Sem composição, é o próprio Windows que desenha a barra e as bordas antigas, por cima da
  janela, a cada troca de ativação, título ou ícone. }
function IsComposed(AWnd: HWND): Boolean;
var
  Enabled: BOOL;
begin
  Enabled := False;
  Result := (DwmGetWindowAttribute(AWnd, DWMWA_NCRENDERING_ENABLED, @Enabled, SizeOf(Enabled)) = S_OK) and Enabled;
end;

// Menu := nil destrói o menu sem avisar a janela: GetMenu ainda devolve o antigo.
function HasMenu(AWnd: HWND): Boolean;
begin
  Result := IsMenu(GetMenu(AWnd));
end;

// Faz o Windows recalcular a área da janela.
procedure RefreshFrame(AWnd: HWND);
begin
  SetWindowPos(AWnd, 0, 0, 0, 0, 0,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

// Janela, área dentro da borda (contando as barras de rolagem) e área cliente, em coordenadas da janela.
procedure GetFrame(AWnd: HWND; out AWindow, AInner, AClient: Windows.TRect);
var
  Style: PtrInt;
begin
  Windows.GetWindowRect(AWnd, AWindow);
  Windows.GetClientRect(AWnd, AClient);
  MapWindowPoints(AWnd, 0, AClient, 2);
  Windows.OffsetRect(AClient, -AWindow.Left, -AWindow.Top);
  Windows.OffsetRect(AWindow, -AWindow.Left, -AWindow.Top);
  AInner := AClient;
  Style := GetWindowLongPtr(AWnd, GWL_STYLE);
  if Style and WS_VSCROLL <> 0 then
    Inc(AInner.Right, WindowMetric(AWnd, SM_CXVSCROLL));
  if Style and WS_HSCROLL <> 0 then
    Inc(AInner.Bottom, WindowMetric(AWnd, SM_CYHSCROLL));
end;

{ As barras de rolagem do form ficam com o Windows. O tema ignora a região pedida e pinta também
  a barra antiga: a do componente é redesenhada logo em seguida. }
procedure PaintScrollBars(AWnd, APanel: HWND; ALParam: LPARAM);
var
  Wnd, Inner, Client, Screen: Windows.TRect;
  Region, Hole: HRGN;
begin
  if GetWindowLongPtr(AWnd, GWL_STYLE) and (WS_VSCROLL or WS_HSCROLL) = 0 then
    Exit;
  GetFrame(AWnd, Wnd, Inner, Client);
  Windows.GetWindowRect(AWnd, Screen);
  Windows.OffsetRect(Inner, Screen.Left, Screen.Top);
  Windows.OffsetRect(Client, Screen.Left, Screen.Top);
  Region := CreateRectRgnIndirect(Inner);
  Hole := CreateRectRgnIndirect(Client);
  CombineRgn(Region, Region, Hole, RGN_DIFF);
  DefSubclassProc(AWnd, WM_NCPAINT, WPARAM(Region), ALParam);
  DeleteObject(Hole);
  DeleteObject(Region);
  RedrawWindow(APanel, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

{ Entrega ao Windows uma mensagem que redesenha a moldura e confere se ele a pintou mesmo. Em
  sessão remota ele pode responder que a composição está ligada e ainda assim desenhar a barra
  antiga. Um pixel marcado na borda decide: com composição, ninguém passa por cima dele. }
function DefFramePaint(APanel: THyePanelTitle; AWnd: HWND; AMsg: UINT; AWParam: WPARAM;
  ALParam: LPARAM): LRESULT;
var
  Points: array[0..2] of Windows.TPoint;
  Colors: array[0..2] of COLORREF;
  Wnd: Windows.TRect;
  DC: HDC;
  I: Integer;
  Color: COLORREF;
  Painted: Boolean;

  function OpenDC: HDC;
  begin
    Result := GetDCEx(AWnd, 0, DCX_WINDOW or DCX_CACHE);
  end;

begin
  Windows.GetWindowRect(AWnd, Wnd);
  Windows.OffsetRect(Wnd, -Wnd.Left, -Wnd.Top);
  if IsZoomed(AWnd) then
  begin
    // A borda está fora da tela: vale a faixa onde a barra antiga apareceria.
    for I := 0 to 2 do
      Points[I] := Types.Point(Wnd.Right * (I + 1) div 4, WindowMetric(AWnd, SM_CYSIZEFRAME) + 12);
  end
  else
  begin
    Points[0] := Types.Point(2, Wnd.Bottom div 2);
    Points[1] := Types.Point(Wnd.Right - 3, Wnd.Bottom div 2);
    Points[2] := Types.Point(Wnd.Right div 2, Wnd.Bottom - 3);
  end;

  DC := OpenDC;
  for I := 0 to 2 do
  begin
    Colors[I] := GetPixel(DC, Points[I].X, Points[I].Y);   // CLR_INVALID: coberto por outra janela
    if Colors[I] <> CLR_INVALID then
    begin
      SetPixel(DC, Points[I].X, Points[I].Y, FRAME_MARK);
      if GetPixel(DC, Points[I].X, Points[I].Y) <> FRAME_MARK then
        Colors[I] := CLR_INVALID;
    end;
  end;
  ReleaseDC(AWnd, DC);

  Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);

  Painted := False;
  DC := OpenDC;
  for I := 0 to 2 do
    if Colors[I] <> CLR_INVALID then
    begin
      Color := GetPixel(DC, Points[I].X, Points[I].Y);
      if Color = FRAME_MARK then
        SetPixel(DC, Points[I].X, Points[I].Y, Colors[I])
      else if Color <> CLR_INVALID then
        Painted := True;
    end;
  ReleaseDC(AWnd, DC);
  if Painted then
    APanel.FrameOverdrawn;
end;

{ O Windows só respeita a barra de tarefas ao maximizar janela que se redimensiona. Nas demais, o
  tamanho é corrigido aqui, com a borda para fora da tela, como nas outras. }
procedure KeepTaskbar(AWnd: HWND; APos: PWindowPos);
var
  Style: PtrInt;
  ExStyle: DWORD;
  R, Border: Windows.TRect;
  Info: TMonitorInfo;
begin
  Style := GetWindowLongPtr(AWnd, GWL_STYLE);
  if not IsZoomed(AWnd) or (APos^.flags and SWP_NOSIZE <> 0)
    or (Style and (WS_THICKFRAME or WS_MAXIMIZEBOX) = WS_THICKFRAME or WS_MAXIMIZEBOX) then
    Exit;
  R := Types.Bounds(APos^.x, APos^.y, APos^.cx, APos^.cy);
  Info.cbSize := SizeOf(Info);
  if not GetMonitorInfo(MonitorFromRect(@R, MONITOR_DEFAULTTONEAREST), @Info) then
    Exit;
  Border := Default(Windows.TRect);
  ExStyle := DWORD(GetWindowLongPtr(AWnd, GWL_EXSTYLE));
  if HasWindowDpi then
    AdjustWindowRectExForDpi(@Border, DWORD(Style), False, ExStyle, GetDpiForWindow(AWnd))
  else
    AdjustWindowRectEx(@Border, DWORD(Style), False, ExStyle);
  R := Info.rcWork;
  Windows.InflateRect(R, Border.Right, Border.Right);
  APos^.x := R.Left;
  APos^.y := R.Top;
  APos^.cx := R.Right - R.Left;
  APos^.cy := R.Bottom - R.Top;
end;

{ A LCL conta o tamanho do form como se a moldura original existisse, e pinta num bitmap desse
  tamanho. No espaço ganho da barra, os controles sem janela própria, como TLabel, sumiriam. }
function NeedsFullPaint(AWnd: HWND; AForm: TCustomForm): Boolean;
var
  Client: Windows.TRect;
begin
  Result := Assigned(AForm) and AForm.DoubleBuffered and Windows.GetClientRect(AWnd, Client)
    and ((Client.Bottom > AForm.Height) or (Client.Right > AForm.Width));
end;

// Pinta o form num bitmap do tamanho real da janela. Com um DC pronto, a LCL usa o que recebe.
procedure PaintFullClient(APanel: THyePanelTitle; AWnd: HWND);
var
  PS: TPaintStruct;
  Client: Windows.TRect;
  DC, Buffer: HDC;
  Bitmap, Old: HBITMAP;
begin
  APanel.FSkipErase := True;   // o fundo vai no bitmap; apagar a tela antes faria piscar
  DC := BeginPaint(AWnd, @PS);
  APanel.FSkipErase := False;
  if DC = 0 then
    Exit;
  Windows.GetClientRect(AWnd, Client);
  Buffer := CreateCompatibleDC(DC);
  Bitmap := CreateCompatibleBitmap(DC, Client.Right, Client.Bottom);
  Old := SelectObject(Buffer, Bitmap);
  try
    Windows.IntersectClipRect(Buffer, PS.rcPaint.Left, PS.rcPaint.Top, PS.rcPaint.Right, PS.rcPaint.Bottom);
    DefSubclassProc(AWnd, WM_PAINT, WPARAM(Buffer), 0);
    BitBlt(DC, PS.rcPaint.Left, PS.rcPaint.Top, PS.rcPaint.Right - PS.rcPaint.Left,
      PS.rcPaint.Bottom - PS.rcPaint.Top, Buffer, PS.rcPaint.Left, PS.rcPaint.Top, SRCCOPY);
  finally
    SelectObject(Buffer, Old);
    DeleteObject(Bitmap);
    DeleteDC(Buffer);
    EndPaint(AWnd, @PS);
  end;
end;

function ScreenPoint(ALParam: LPARAM): TPoint;
begin
  Result := Types.Point(SmallInt(LOWORD(ALParam)), SmallInt(HIWORD(ALParam)));
end;

// A janela do painel.
function PanelProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
  AId, AData: PtrUInt): LRESULT; stdcall;
var
  Panel: THyePanelTitle;
begin
  Panel := THyePanelTitle(AData);
  // Sobre o maximizar, quem responde é o form: veja WM_NCHITTEST em NoCaptionProc.
  if (AMsg = WM_NCHITTEST) and Panel.SnapsAt(ScreenPoint(ALParam)) then
    Result := HTTRANSPARENT
  else if (AMsg = WM_GETOBJECT) and (DWORD(ALParam) = OBJID_CLIENT) then
    Result := LresultFromObject(IAccessible, AWParam, Panel.AccessObject)
  else
    Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
end;

{ Devolve à área da janela o espaço da barra original, sem mexer nas bordas laterais e de
  baixo. Maximizada, o Windows põe a borda para fora da tela: em cima, o desconto é igual ao
  do lado. Sem composição, a borda também afina e é pintada por PaintFrame. }
function NoCaptionProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
  AId, AData: PtrUInt): LRESULT; stdcall;
var
  Old, Client: Windows.TRect;
  R: Windows.PRect;
  Panel: THyePanelTitle;
  Form: TCustomForm;
  Brush: HBRUSH;
  Style: PtrInt;
  Extra: Integer;
  Track: TTrackMouseEvent;
begin
  Panel := THyePanelTitle(AData);
  if AMsg = WM_WINDOWPOSCHANGING then
  begin
    KeepTaskbar(AWnd, PWindowPos(ALParam));
    Exit(DefSubclassProc(AWnd, AMsg, AWParam, ALParam));
  end;
  // O TMainMenu é desenhado pelo Windows junto da barra original: com ele, ela fica.
  if HasMenu(AWnd) then
    Exit(DefSubclassProc(AWnd, AMsg, AWParam, ALParam));
  case AMsg of
    { No Windows 11, é por HTMAXBUTTON que ele mostra os layouts de encaixe sobre o maximizar. Em
      troca, o mouse ali passa a vir pelas mensagens da moldura. }
    WM_NCHITTEST:
      if Panel.SnapsAt(ScreenPoint(ALParam)) then
        Result := HTMAXBUTTON
      else
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);

    WM_NCMOUSEMOVE:
      if AWParam = HTMAXBUTTON then
      begin
        Panel.SetHot(tbMaximize);
        Track := Default(TTrackMouseEvent);
        Track.cbSize := SizeOf(Track);
        Track.dwFlags := TME_LEAVE or TME_NONCLIENT;
        Track.hwndTrack := AWnd;
        TrackMouseEvent(@Track);
        Result := 0;
      end
      else
      begin
        Panel.LeaveSnap;
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
      end;

    WM_NCMOUSELEAVE:
      begin
        Panel.LeaveSnap;
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
      end;

    // O Windows desenharia e apertaria o botão da barra antiga.
    WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK, WM_NCLBUTTONUP:
      if AWParam <> HTMAXBUTTON then
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam)
      else
      begin
        Result := 0;
        Panel.SnapClick(AMsg <> WM_NCLBUTTONUP);
      end;

    WM_SETCURSOR:
      if LOWORD(ALParam) = HTMAXBUTTON then
      begin
        Windows.SetCursor(Screen.Cursors[crHandPoint]);
        Result := 1;
      end
      else
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);

    WM_PAINT:
      if (AWParam = 0) and NeedsFullPaint(AWnd, GetParentForm(Panel, False)) then
      begin
        PaintFullClient(Panel, AWnd);
        Result := 0;
      end
      else
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);

    WM_ERASEBKGND:
      begin
        if Panel.FSkipErase then
          Exit(1);
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
        { A LCL conta o tamanho do form como se a moldura original existisse, e só apaga até
          ali. O que falta para o fim da janela é pintado aqui. }
        Form := GetParentForm(Panel, False);
        if Assigned(Form) and Windows.GetClientRect(AWnd, Client)
          and ((Client.Bottom > Form.Height) or (Client.Right > Form.Width)) then
        begin
          Brush := CreateSolidBrush(ColorToRGB(Form.GetColorResolvingParent));
          Old := Client;
          Old.Top := Form.Height;
          Windows.FillRect(HDC(AWParam), Old, Brush);
          Old := Client;
          Old.Left := Form.Width;
          Windows.FillRect(HDC(AWParam), Old, Brush);
          DeleteObject(Brush);
        end;
        Panel.PaintFrame;   // a cor do form pode ter mudado
      end;

    WM_NCCALCSIZE:
      begin
        // Com ou sem AWParam, a estrutura começa pelo retângulo da janela.
        R := Windows.PRect(ALParam);
        Old := R^;
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
        if IsIconic(AWnd) then
          Exit;
        if IsZoomed(AWnd) then
        begin
          R^.Top := Old.Top + (R^.Left - Old.Left);
          Exit;
        end;
        R^.Top := Old.Top;
        Extra := R^.Left - Old.Left - Panel.Scale96ToFont(THIN_FRAME);
        if (Extra > 0) and Panel.DrawsFrame then
        begin
          Dec(R^.Left, Extra);
          Inc(R^.Right, Extra);
          Inc(R^.Bottom, Extra);
        end;
      end;

    WM_NCPAINT:
      if IsIconic(AWnd) then
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam)
      else if not Panel.DrawsFrame then
        Result := DefFramePaint(Panel, AWnd, AMsg, AWParam, ALParam)
      else
      begin
        PaintScrollBars(AWnd, Panel.Handle, ALParam);
        Panel.PaintFrame;
        Result := 0;
      end;

    WM_NCUAHDRAWCAPTION, WM_NCUAHDRAWFRAME:
      if IsIconic(AWnd) then
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam)
      else if not Panel.DrawsFrame then
        Result := DefFramePaint(Panel, AWnd, AMsg, AWParam, ALParam)
      else
        Result := 0;

    WM_NCACTIVATE, WM_SETTEXT, WM_SETICON:
      begin
        // O Windows só redesenha a barra se a janela estiver marcada como visível.
        Style := GetWindowLongPtr(AWnd, GWL_STYLE);
        if (Style and WS_VISIBLE = 0) or IsIconic(AWnd) then
          Exit(DefSubclassProc(AWnd, AMsg, AWParam, ALParam));
        if not Panel.DrawsFrame then
          Exit(DefFramePaint(Panel, AWnd, AMsg, AWParam, ALParam));
        SetWindowLongPtr(AWnd, GWL_STYLE, Style and not PtrInt(WS_VISIBLE));
        try
          Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
        finally
          SetWindowLongPtr(AWnd, GWL_STYLE, GetWindowLongPtr(AWnd, GWL_STYLE) or WS_VISIBLE);
        end;
      end;

    WM_DWMCOMPOSITIONCHANGED, WM_DWMNCRENDERINGCHANGED:
      begin
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
        Panel.FFrameOverdrawn := False;
        Panel.RefreshForm;
      end;
  else
    Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
  end;
end;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyePanelTitle]);
end;

// AAmount de 0 (só AFrom) a 100 (só ATo).
function MixColor(AFrom, ATo: TColor; AAmount: Integer): TColor;

  function Mix(A, B: Byte): Byte;
  begin
    Result := (A * (100 - AAmount) + B * AAmount) div 100;
  end;

begin
  AFrom := ColorToRGB(AFrom);
  ATo := ColorToRGB(ATo);
  Result := RGBToColor(Mix(Red(AFrom), Red(ATo)), Mix(Green(AFrom), Green(ATo)), Mix(Blue(AFrom), Blue(ATo)));
end;

{ ---------------------------------------------------------------- Leitor de tela }

type

  { TTitleInfo }

  TTitleInfo = class(THyeTitleInfo)
  private
    FPanel: THyePanelTitle;
    function ButtonBy(AIndex: Integer): THyeTitleButton;
  public
    function Handle: HWND; override;
    function Title: string; override;
    function ButtonCount: Integer; override;
    function ButtonName(AIndex: Integer): string; override;
    function ButtonBounds(AIndex: Integer): TRect; override;
    function ButtonEnabled(AIndex: Integer): Boolean; override;
    function FocusedButton: Integer; override;
    function Focusable: Boolean; override;
    procedure Press(AIndex: Integer); override;
  end;

function TTitleInfo.ButtonBy(AIndex: Integer): THyeTitleButton;
begin
  for Result := tbClose to tbMinimize do
    if FPanel.ButtonNumber(Result) = AIndex then
      Exit;
  Result := tbNone;
end;

function TTitleInfo.Handle: HWND;
begin
  Result := FPanel.Handle;
end;

function TTitleInfo.Title: string;
begin
  Result := FPanel.Title;
  if (Result <> '') and (FPanel.SubTitle <> '') then
    Result := Result + ', ';
  Result := Result + FPanel.SubTitle;
end;

function TTitleInfo.ButtonCount: Integer;
var
  B: THyeTitleButton;
begin
  Result := 0;
  for B := tbClose to tbMinimize do
    if FPanel.IsButtonVisible(B) then
      Inc(Result);
end;

function TTitleInfo.ButtonName(AIndex: Integer): string;
begin
  Result := FPanel.ButtonCaption(ButtonBy(AIndex));
end;

function TTitleInfo.ButtonBounds(AIndex: Integer): TRect;
begin
  Result := FPanel.ClientToScreen(FPanel.ButtonRect(ButtonBy(AIndex)));
end;

function TTitleInfo.ButtonEnabled(AIndex: Integer): Boolean;
begin
  Result := FPanel.IsButtonEnabled(ButtonBy(AIndex));
end;

function TTitleInfo.FocusedButton: Integer;
begin
  Result := FPanel.ButtonNumber(FPanel.FKeyButton);
end;

function TTitleInfo.Focusable: Boolean;
begin
  Result := FPanel.TabStop;
end;

// Depois: quem pediu espera a resposta, e fechar pode abrir uma pergunta.
procedure TTitleInfo.Press(AIndex: Integer);
begin
  Application.QueueAsyncCall(@FPanel.QueuedPress, Ord(ButtonBy(AIndex)));
end;

{ THyePanelTitle }

const
  // Posições em THyeThemeColor.
  THEME_BRAND = 0;
  THEME_TEXT = 4;
  DEFAULT_COLOR = TColor($001509B9);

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

constructor THyePanelTitle.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited Create(AOwner);
  // O Caption não é usado: sem isto, o nome do componente aparecia no meio da barra.
  ControlStyle := ControlStyle - [csSetCaption] + [csOpaque];

  Align := alTop;
  Height := 64;
  BevelOuter := bvNone;
  Color := DEFAULT_COLOR;

  FLineColor := $000A9BFA;
  FCloseImageIndex := -1;
  FMaximizeImageIndex := -1;
  FRestoreImageIndex := -1;
  FMinimizeImageIndex := -1;
  FHideCaption := True;
  FShowMinimizeButton := True;
  FShowMaximizeButton := True;
  FShowCloseButton := True;
  FShowVersionLine := True;
  FEnableMinimizeButton := True;
  FEnableMaximizeButton := True;
  FEnableCloseButton := True;

  FTitleFont := NewFont(16, []);
  FSubTitleFont := NewFont(10, []);
  FVersionFont := NewFont(10, [fsItalic]);
  for I := 0 to High(FThemeColors) do
    FThemeColors[I] := clNone;
  FollowCurrentTheme;
end;

procedure THyePanelTitle.FollowCurrentTheme;
var
  Theme: THyeThemeMessage;
begin
  QueryTheme(Theme);
  if Assigned(Theme.Colors) then
    ThemeChanged(Theme);
end;

// O .lfm pode trazer as cores padrão gravadas: elas também seguem o tema.
procedure THyePanelTitle.Loaded;
begin
  inherited Loaded;
  FollowCurrentTheme;
end;

{ Fundo na cor da marca, textos em branco e botões desenhados. Em marca clara, os textos ficam na cor
  de texto do tema, para dar leitura. }
procedure THyePanelTitle.ThemeChanged(var Message: THyeThemeMessage);
var
  Ink: Integer;
  Brand: TColor;
  TextColors: array[0..THEME_TEXT] of TColor;
  TextTheme: THyeThemeMessage;

  procedure FollowFont(AFont: TFont; AIndex: Integer);
  begin
    AFont.Color := FollowTheme(TextTheme, AFont.Color, clWhite, THEME_TEXT, FThemeColors[AIndex]);
  end;

begin
  Message.Handled := True;
  FThemed := Assigned(Message.Colors);
  TextTheme := Message;
  if FThemed then
  begin
    Brand := ColorToRGB(Message.Colors[THEME_BRAND]);
    Ink := (299 * Red(Brand) + 587 * Green(Brand) + 114 * Blue(Brand)) div 1000;
    TextColors[THEME_TEXT] := clWhite;
    if Ink > 160 then
      TextColors[THEME_TEXT] := Message.Colors[THEME_TEXT];
    TextTheme.Colors := @TextColors[0];
  end;
  Color := FollowTheme(Message, Color, DEFAULT_COLOR, THEME_BRAND, FThemeColors[0]);
  FollowFont(FTitleFont, 1);
  FollowFont(FSubTitleFont, 2);
  FollowFont(FVersionFont, 3);
  Invalidate;
end;

destructor THyePanelTitle.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  if Assigned(FAccess) then
    FAccess.Disconnect;
  FreeAndNil(FTitleFont);
  FreeAndNil(FSubTitleFont);
  FreeAndNil(FVersionFont);
  inherited Destroy;
end;

function THyePanelTitle.NewFont(ASize: Integer; AStyle: TFontStyles): TFont;
begin
  Result := TFont.Create;
  Result.Name := 'Segoe UI';
  Result.Size := ASize;
  Result.Color := clWhite;
  Result.Style := AStyle;
  Result.OnChange := @FontModified;
end;

{ Os textos de exemplo só entram ao soltar o componente no designer. Como padrão no
  construtor, eles voltavam ao reabrir um form em que o texto tinha sido apagado. }
procedure THyePanelTitle.SetName(const AValue: TComponentName);
var
  Dropped: Boolean;
begin
  Dropped := (Name = '') and (csDesigning in ComponentState) and not (csLoading in ComponentState);
  inherited SetName(AValue);
  if Dropped and (FTitle = '') and (FSubTitle = '') and (FVersion = '') then
  begin
    Title := rsTitulo;
    SubTitle := rsSubtitulo;
    Version := '1.0.0';
  end;
end;

procedure THyePanelTitle.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FControlImages) then
    ControlImages := nil;
end;

{ ---------------------------------------------------------------- Barra original }

procedure THyePanelTitle.CreateWnd;
begin
  inherited CreateWnd;
  if not (csDesigning in ComponentState) then
    SetWindowSubclass(Handle, @PanelProc, 2, PtrUInt(Self));
  HookCaption;
end;

procedure THyePanelTitle.DestroyWnd;
begin
  UnhookCaption;
  RemoveWindowSubclass(Handle, @PanelProc, 2);
  inherited DestroyWnd;
end;

// Só um painel cuida da janela. Se há outro no form, este espera por UnhookCaption.
procedure THyePanelTitle.HookCaption;
var
  F: TForm;
begin
  F := OwnerForm;
  if not FHideCaption or (F = nil) or not F.HandleAllocated or (F.Parent <> nil)
    or (F.BorderStyle = bsNone) or GetWindowSubclass(F.Handle, @NoCaptionProc, 1, nil) then
    Exit;
  if SetWindowSubclass(F.Handle, @NoCaptionProc, 1, PtrUInt(Self)) then
  begin
    FHookedForm := F.Handle;
    RefreshForm;
  end;
end;

// A borda é por conta do componente, e não do Windows.
function THyePanelTitle.DrawsFrame: Boolean;
begin
  Result := not HasMenu(FHookedForm) and (FFrameOverdrawn or not IsComposed(FHookedForm));
end;

procedure THyePanelTitle.FrameOverdrawn;
begin
  if FFrameOverdrawn or (FHookedForm = 0) then
    Exit;
  FFrameOverdrawn := True;
  RefreshForm;
  PaintFrame;
  if HandleAllocated then
    RedrawWindow(Handle, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

// Com a borda fina, a área útil muda sem mudar o tamanho da janela, e a LCL não percebe sozinha.
procedure THyePanelTitle.RefreshForm;
var
  F: TForm;
begin
  RefreshFrame(FHookedForm);
  F := OwnerForm;
  if (F = nil) or not DrawsFrame then
    Exit;
  F.InvalidateClientRectCache(False);
  F.ReAlign;
end;

procedure THyePanelTitle.UnhookCaption;
var
  Wnd: HWND;
  F: TWinControl;

  // Passa a janela a outro painel do form, se houver.
  function HandOver(AParent: TWinControl): Boolean;
  var
    I: Integer;
    C: TControl;
  begin
    for I := 0 to AParent.ControlCount - 1 do
    begin
      C := AParent.Controls[I];
      if (C = Self) or not (C is TWinControl) or not TWinControl(C).HandleAllocated then
        Continue;
      if C is THyePanelTitle then
      begin
        THyePanelTitle(C).HookCaption;
        if THyePanelTitle(C).FHookedForm <> 0 then
          Exit(True);
      end;
      if HandOver(TWinControl(C)) then
        Exit(True);
    end;
    Result := False;
  end;

begin
  if FHookedForm = 0 then
    Exit;
  Wnd := FHookedForm;
  FHookedForm := 0;
  FFrameOverdrawn := False;
  RemoveWindowSubclass(Wnd, @NoCaptionProc, 1);
  F := FindControl(Wnd);
  if (F = nil) or (csDestroying in F.ComponentState) then
    Exit;
  if not HandOver(F) then
    RefreshFrame(Wnd);
end;

{ Bordas da janela sem composição: na cor da barra ao lado dela, na cor do form no resto, com
  um contorno na cor da barra. Maximizada, elas ficam fora da tela. }
procedure THyePanelTitle.PaintFrame;
var
  F: TForm;
  DC: HDC;
  Wnd, Inner, Client, R: Windows.TRect;
  Bar, Back: HBRUSH;
begin
  F := OwnerForm;
  if (FHookedForm = 0) or (F = nil) or IsIconic(FHookedForm) or not DrawsFrame then
    Exit;
  GetFrame(FHookedForm, Wnd, Inner, Client);
  DC := GetWindowDC(FHookedForm);
  if DC = 0 then
    Exit;
  Bar := CreateSolidBrush(ColorToRGB(GetColorResolvingParent));
  Back := CreateSolidBrush(ColorToRGB(F.GetColorResolvingParent));
  try
    ExcludeClipRect(DC, Inner.Left, Inner.Top, Inner.Right, Inner.Bottom);
    Windows.FillRect(DC, Wnd, Back);
    if Align = alTop then
    begin
      R := Wnd;
      R.Bottom := Client.Top + Top + Height;
      Windows.FillRect(DC, R, Bar);
    end;
    Windows.FrameRect(DC, Wnd, Bar);
  finally
    DeleteObject(Bar);
    DeleteObject(Back);
    ReleaseDC(FHookedForm, DC);
  end;
end;

procedure THyePanelTitle.CMColorChanged(var Message: TLMessage);
begin
  inherited;
  PaintFrame;
end;

procedure THyePanelTitle.SetHideCaption(const AValue: Boolean);
begin
  if FHideCaption = AValue then
    Exit;
  FHideCaption := AValue;
  if HandleAllocated then
    if FHideCaption then
      HookCaption
    else
      UnhookCaption;
end;

{ A borda de cima da janela fica coberta pela barra: ela mesma redimensiona ali. Devolve o lado
  a puxar (WMSZ_*), ou 0. }
function THyePanelTitle.TopEdgeAt(X, Y: Integer): Integer;
var
  F: TForm;
  P: TPoint;
  Edge: Integer;
begin
  Result := 0;
  F := OwnerForm;
  if (FHookedForm = 0) or FMaximized or (F = nil) or HasMenu(FHookedForm)
    or not (F.BorderStyle in [bsSizeable, bsSizeToolWin]) then
    Exit;
  Edge := Scale96ToFont(TOP_EDGE);
  // No form, e não na barra, que pode estar em outro lugar dele.
  P := F.ScreenToClient(ClientToScreen(Types.Point(X, Y)));
  if (P.Y < 0) or (P.Y >= Edge) then
    Exit;
  if P.X < 2 * Edge then
    Result := WMSZ_TOPLEFT
  else if P.X >= F.ClientWidth - 2 * Edge then
    Result := WMSZ_TOPRIGHT
  else
    Result := WMSZ_TOP;
end;

procedure THyePanelTitle.ScaleFontsPPI(const AToPPI: Integer; const AProportion: Double);
begin
  inherited ScaleFontsPPI(AToPPI, AProportion);
  DoScaleFontPPI(FTitleFont, AToPPI, AProportion);
  DoScaleFontPPI(FSubTitleFont, AToPPI, AProportion);
  DoScaleFontPPI(FVersionFont, AToPPI, AProportion);
end;

procedure THyePanelTitle.FixDesignFontsPPI(const ADesignTimePPI: Integer);
begin
  inherited FixDesignFontsPPI(ADesignTimePPI);
  DoFixDesignFontPPI(FTitleFont, ADesignTimePPI);
  DoFixDesignFontPPI(FSubTitleFont, ADesignTimePPI);
  DoFixDesignFontPPI(FVersionFont, ADesignTimePPI);
end;

{ ---------------------------------------------------------------- Botões }

function THyePanelTitle.DrawsGlyphs: Boolean;
begin
  Result := FUseGlyphs or FThemed or not Assigned(FControlImages);
end;

{ No form com borda, os botões são os que a barra original teria: BorderIcons, e só o fechar em
  diálogo e janela de ferramenta. Em bsNone e em form embutido não há barra original, e
  BorderIcons não vale. }
function THyePanelTitle.IsButtonVisible(AButton: THyeTitleButton): Boolean;
var
  F: TForm;
  Icons: TBorderIcons;
begin
  Icons := [biSystemMenu, biMinimize, biMaximize];
  F := OwnerForm;
  if Assigned(F) and not IsEmbedded and (F.BorderStyle <> bsNone) then
  begin
    Icons := F.BorderIcons;
    if not (F.BorderStyle in [bsSingle, bsSizeable]) then
      Icons := Icons - [biMinimize, biMaximize];
  end;
  case AButton of
    tbClose: Result := FShowCloseButton and (biSystemMenu in Icons);
    tbMaximize: Result := FShowMaximizeButton and (biMaximize in Icons) and not IsEmbedded;
    tbMinimize: Result := FShowMinimizeButton and (biMinimize in Icons)
      and (Assigned(FOnMinimize) or not IsEmbedded);
  else
    Result := False;
  end;
end;

function THyePanelTitle.IsButtonEnabled(AButton: THyeTitleButton): Boolean;
begin
  case AButton of
    tbClose: Result := FEnableCloseButton;
    tbMaximize: Result := FEnableMaximizeButton;
    tbMinimize: Result := FEnableMinimizeButton;
  else
    Result := False;
  end;
end;

function THyePanelTitle.ButtonImageIndex(AButton: THyeTitleButton): Integer;
begin
  case AButton of
    tbClose: Result := FCloseImageIndex;
    tbMinimize: Result := FMinimizeImageIndex;
    tbMaximize:
      if FMaximized then
        Result := FRestoreImageIndex
      else
        Result := FMaximizeImageIndex;
  else
    Result := -1;
  end;
end;

function THyePanelTitle.ButtonRect(AButton: THyeTitleButton): TRect;
var
  B: THyeTitleButton;
  R, W, H, Gap: Integer;
begin
  Result := Default(TRect);
  if not IsButtonVisible(AButton) then
    Exit;

  if DrawsGlyphs then
  begin
    R := ClientWidth;
    W := Scale96ToFont(GLYPH_WIDTH);
    H := Scale96ToFont(GLYPH_HEIGHT);
    Gap := 0;
  end
  else
  begin
    R := ClientWidth - Scale96ToFont(MARGIN);
    W := Scale96ToFont(IMAGE_SIZE);
    H := W;
    Gap := 1;
  end;

  // Da direita para a esquerda, na ordem do tipo.
  for B := tbClose to Pred(AButton) do
    if IsButtonVisible(B) then
      Dec(R, W + Gap);

  Result := Types.Bounds(R - W, 0, W, H);
  if not DrawsGlyphs then
    Types.OffsetRect(Result, 0, Scale96ToFont(MARGIN));
end;

function THyePanelTitle.ButtonAt(X, Y: Integer): THyeTitleButton;
begin
  for Result := tbClose to tbMinimize do
    if Types.PtInRect(ButtonRect(Result), Types.Point(X, Y)) then
      Exit;
  Result := tbNone;
end;

function THyePanelTitle.ButtonCaption(AButton: THyeTitleButton): string;
begin
  case AButton of
    tbClose: Result := rsFechar;
    tbMinimize: Result := rsMinimizar;
    tbMaximize:
      if FMaximized then
        Result := rsRestaurar
      else
        Result := rsMaximizar;
  else
    Result := '';
  end;
end;

// O form pode ser destruído aqui: nada deve vir depois.
procedure THyePanelTitle.PressButton(AButton: THyeTitleButton);
begin
  if not IsButtonVisible(AButton) or not IsButtonEnabled(AButton) then
    Exit;
  SetHot(tbNone);
  case AButton of
    tbClose: CloseForm;
    tbMaximize: ToggleMaximize;
    tbMinimize: MinimizeForm;
  end;
end;

procedure THyePanelTitle.QueuedPress(Data: PtrInt);
begin
  PressButton(THyeTitleButton(Data));
end;

{ ---------------------------------------------------------------- Teclado e leitor de tela }

// Posição do botão entre os visíveis, da esquerda para a direita; 0 se ele não aparece.
function THyePanelTitle.ButtonNumber(AButton: THyeTitleButton): Integer;
var
  B: THyeTitleButton;
begin
  Result := 0;
  if IsButtonVisible(AButton) then
    for B := AButton to tbMinimize do
      if IsButtonVisible(B) then
        Inc(Result);
end;

{ O próximo que se pode apertar, sem dar a volta; sem outro, o que já tem o foco. No tipo, a ordem
  é da direita para a esquerda. }
function THyePanelTitle.NextButton(AFrom, AStep: Integer): THyeTitleButton;
begin
  Inc(AFrom, AStep);
  while (AFrom >= Ord(tbClose)) and (AFrom <= Ord(tbMinimize)) do
  begin
    Result := THyeTitleButton(AFrom);
    if IsButtonVisible(Result) and IsButtonEnabled(Result) then
      Exit;
    Inc(AFrom, AStep);
  end;
  Result := FKeyButton;
end;

procedure THyePanelTitle.SetKeyButton(AButton: THyeTitleButton);
begin
  if FKeyButton = AButton then
    Exit;
  FKeyButton := AButton;
  Invalidate;
  if (AButton <> tbNone) and HandleAllocated then
    NotifyWinEvent(EVENT_OBJECT_FOCUS, Handle, LongInt(OBJID_CLIENT), ButtonNumber(AButton));
end;

procedure THyePanelTitle.DoEnter;
begin
  inherited DoEnter;
  // Só o foco da própria barra: o de um controle posto dentro dela também passa por aqui.
  if Focused and TabStop then
    SetKeyButton(NextButton(Ord(tbMinimize) + 1, -1));
end;

procedure THyePanelTitle.DoExit;
begin
  SetKeyButton(tbNone);
  inherited DoExit;
end;

procedure THyePanelTitle.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (FKeyButton = tbNone) or (Shift <> []) then
    Exit;
  case Key of
    VK_LEFT:
      begin
        Key := 0;
        SetKeyButton(NextButton(Ord(FKeyButton), 1));
      end;
    VK_RIGHT:
      begin
        Key := 0;
        SetKeyButton(NextButton(Ord(FKeyButton), -1));
      end;
    VK_RETURN, VK_SPACE:
      begin
        Key := 0;
        PressButton(FKeyButton);
      end;
  end;
end;

function THyePanelTitle.AccessObject: IUnknown;
var
  Info: TTitleInfo;
begin
  if FAccess = nil then
  begin
    Info := TTitleInfo.Create;
    Info.FPanel := Self;
    FAccess := THyeTitleAccess.Create(Info);
    FAccessRef := FAccess;
  end;
  Result := FAccessRef;
end;

// Só importa a quem já pediu o objeto. tbNone: a própria barra.
procedure THyePanelTitle.NotifyName(AButton: THyeTitleButton);
begin
  if Assigned(FAccess) and HandleAllocated then
    NotifyWinEvent(EVENT_OBJECT_NAMECHANGE, Handle, LongInt(OBJID_CLIENT), ButtonNumber(AButton));
end;

{ ---------------------------------------------------------------- Layouts de encaixe }

{ O ponto da tela está sobre um maximizar que oferece os layouts. Só com o painel direto no form:
  dentro de outro controle, o clique pararia nele. }
function THyePanelTitle.SnapsAt(const AScreen: TPoint): Boolean;
var
  P: TPoint;
  F: TForm;
begin
  Result := False;
  if not IsWindows11 or (FHookedForm = 0) or not HandleAllocated or HasMenu(FHookedForm) then
    Exit;
  F := OwnerForm;
  if (F = nil) or (Parent <> F) or (F.BorderStyle <> bsSizeable) or not Showing then
    Exit;
  P := ScreenToClient(AScreen);
  Result := (ButtonAt(P.X, P.Y) = tbMaximize) and FEnableMaximizeButton and (TopEdgeAt(P.X, P.Y) = 0);
end;

procedure THyePanelTitle.LeaveSnap;
begin
  if FHot = tbMaximize then
    SetHot(tbNone);
  if FDown = tbMaximize then
    FDown := tbNone;
end;

procedure THyePanelTitle.SnapClick(APressed: Boolean);
var
  Clicked: Boolean;
begin
  Clicked := not APressed and (FDown = tbMaximize);
  if APressed then
    FDown := tbMaximize
  else
    FDown := tbNone;
  Invalidate;
  if Clicked then
    PressButton(tbMaximize);
end;

{ ---------------------------------------------------------------- Pintura dos botões }

function THyePanelTitle.ButtonsLeft: Integer;
var
  B: THyeTitleButton;
begin
  Result := ClientWidth;
  for B := tbClose to tbMinimize do
    if IsButtonVisible(B) then
      Result := Min(Result, ButtonRect(B).Left);
end;

procedure THyePanelTitle.SetHot(AButton: THyeTitleButton);
begin
  if not IsButtonEnabled(AButton) then
    AButton := tbNone;
  if FHot = AButton then
    Exit;
  FHot := AButton;
  if FHot = tbNone then
    Cursor := crDefault
  else
    Cursor := crHandPoint;
  Invalidate;
end;

{ ---------------------------------------------------------------- Pintura }

// Paint cobre a barra inteira: apagar antes só faria piscar.
procedure THyePanelTitle.EraseBackground(DC: HDC);
begin
end;

procedure THyePanelTitle.Paint;
var
  M, SubTop, W, LineTop: Integer;
  B: THyeTitleButton;
begin
  // Abrir já maximizada não conta como maximizar.
  if not FOpened then
  begin
    FOpened := True;
    FReported := FMaximized;
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := GetColorResolvingParent;
  Canvas.FillRect(ClientRect);

  M := Scale96ToFont(MARGIN);
  SubTop := Scale96ToFont(SUBTITLE_TOP);
  if FTitle <> '' then
  begin
    Canvas.Font.Assign(FTitleFont);
    SubTop := Max(SubTop, M + Canvas.TextHeight('Tg'));
  end;

  Canvas.Font.Assign(FVersionFont);
  W := Canvas.TextWidth(FVersion);
  LineTop := SubTop + Canvas.TextHeight('Tg') + 1;

  PaintLabel(FTitle, FTitleFont, Types.Rect(M, M, ButtonsLeft - M, SubTop), taLeftJustify);
  PaintLabel(FSubTitle, FSubTitleFont, Types.Rect(M, SubTop, ClientWidth - W - 3 * M, ClientHeight), taLeftJustify);
  PaintLabel(FVersion, FVersionFont, Types.Rect(M, SubTop, ClientWidth - M, LineTop), taRightJustify);

  if FShowVersionLine then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := FLineColor;
    Canvas.FillRect(ClientWidth - ClientWidth div 2 + M, LineTop, ClientWidth, LineTop + Scale96ToFont(2));
  end;

  for B := tbClose to tbMinimize do
    if IsButtonVisible(B) then
      PaintButton(B);

  if Assigned(OnPaint) then
    OnPaint(Self);
end;

procedure THyePanelTitle.PaintLabel(const AText: string; AFont: TFont; const ARect: TRect; AAlign: TAlignment);
var
  Style: TTextStyle;
  S: string;
  Fits: Integer;
begin
  if (AText = '') or (ARect.Right <= ARect.Left) then
    Exit;
  Canvas.Font.Assign(AFont);
  S := AText;
  if Canvas.TextWidth(S) > ARect.Right - ARect.Left then
  begin
    Fits := Canvas.TextFitInfo(S, ARect.Right - ARect.Left - Canvas.TextWidth('…'));
    S := UTF8Copy(S, 1, Fits) + '…';
  end;
  Canvas.Brush.Style := bsClear;
  Style := Canvas.TextStyle;
  Style.Alignment := AAlign;
  Style.Layout := tlTop;
  Style.SingleLine := True;
  Style.Clipping := True;
  Style.ShowPrefix := False;
  Style.Opaque := False;
  Canvas.TextRect(ARect, ARect.Left, ARect.Top, S, Style);
end;

procedure THyePanelTitle.PaintButton(AButton: THyeTitleButton);
var
  R: TRect;
  Back, Ink: TColor;
  Index: Integer;
begin
  R := ButtonRect(AButton);
  Back := GetColorResolvingParent;
  Ink := FTitleFont.Color;

  if (AButton = FHot) and ((FDown = tbNone) or (FDown = AButton)) then
  begin
    if DrawsGlyphs and (AButton = tbClose) then
    begin
      Back := CLOSE_HOT_COLOR;
      Ink := clWhite;
    end
    else
      Back := MixColor(Back, Ink, 18);
    if FDown = AButton then
      Back := MixColor(Back, clBlack, 18);
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Back;
    Canvas.FillRect(R);
  end;

  if DrawsGlyphs then
  begin
    if not IsButtonEnabled(AButton) then
      Ink := MixColor(Ink, Back, 60);
    PaintGlyph(AButton, R, Ink);
  end
  else
  begin
    Index := ButtonImageIndex(AButton);
    if (Index >= 0) and (Index < FControlImages.Count) then
      FControlImages.StretchDraw(Canvas, Index, R, IsButtonEnabled(AButton));
  end;

  if AButton = FKeyButton then
  begin
    if DrawsGlyphs then
      Types.InflateRect(R, -Scale96ToFont(3), -Scale96ToFont(3));
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Ink;
    Canvas.FrameRect(R);
  end;
end;

procedure THyePanelTitle.PaintGlyph(AButton: THyeTitleButton; const ARect: TRect; AColor: TColor);
var
  S, X, Y, D: Integer;
begin
  S := Scale96ToFont(GLYPH_SIZE);
  X := (ARect.Left + ARect.Right - S) div 2;
  Y := (ARect.Top + ARect.Bottom - S) div 2;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := AColor;
  Canvas.Pen.Width := Max(1, Scale96ToFont(1));
  case AButton of
    tbMinimize:
      Canvas.Line(X, Y + S div 2, X + S, Y + S div 2);
    tbMaximize:
      if FMaximized then
      begin
        // Duas janelas, a de trás só com a parte que sobra.
        D := Max(2, S div 5);
        Canvas.Rectangle(X, Y + D, X + S - D, Y + S);
        Canvas.Polyline([Types.Point(X + D, Y + D), Types.Point(X + D, Y), Types.Point(X + S - 1, Y),
          Types.Point(X + S - 1, Y + S - D - 1), Types.Point(X + S - D - 1, Y + S - D - 1)]);
      end
      else
        Canvas.Rectangle(X, Y, X + S, Y + S);
    tbClose:
      begin
        Canvas.Line(X, Y, X + S, Y + S);
        Canvas.Line(X + S - 1, Y, X - 1, Y + S);
      end;
  end;
  Canvas.Pen.Width := 1;
end;

procedure THyePanelTitle.CMHintShow(var Message: TCMHintShow);
var
  B: THyeTitleButton;
begin
  inherited;
  B := ButtonAt(Message.HintInfo^.CursorPos.X, Message.HintInfo^.CursorPos.Y);
  if B = tbNone then
    Exit;
  Message.HintInfo^.HintStr := ButtonCaption(B);
  Message.HintInfo^.CursorRect := ButtonRect(B);
end;

{ ---------------------------------------------------------------- Mouse }

procedure THyePanelTitle.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or (csDesigning in ComponentState) then
    Exit;

  if TopEdgeAt(X, Y) <> 0 then
  begin
    MouseCapture := False;
    ReleaseCapture;
    SendMessage(FHookedForm, WM_SYSCOMMAND, SC_SIZE or TopEdgeAt(X, Y), 0);
    Exit;
  end;

  FDown := ButtonAt(X, Y);
  // No duplo clique o arrasto não é armado: com o mouse ainda apertado, desfaria o maximizar.
  FDragArmed := (FDown = tbNone) and not (ssDouble in Shift);
  FDragStart := Types.Point(X, Y);
  if FDown <> tbNone then
  begin
    SetHot(FDown);
    Invalidate;
  end
  else if (ssDouble in Shift) and IsButtonVisible(tbMaximize) and FEnableMaximizeButton then
    ToggleMaximize;
end;

procedure THyePanelTitle.MouseMove(Shift: TShiftState; X, Y: Integer);

  procedure ShowEdge(ACursor: TCursor);
  begin
    SetHot(tbNone);
    Cursor := ACursor;
  end;

begin
  inherited MouseMove(Shift, X, Y);
  if csDesigning in ComponentState then
    Exit;
  if FDragArmed and not (ssLeft in Shift) then
    FDragArmed := False;

  if FDragArmed then
  begin
    if (Abs(X - FDragStart.X) >= WindowMetric(Handle, SM_CXDRAG))
      or (Abs(Y - FDragStart.Y) >= WindowMetric(Handle, SM_CYDRAG)) then
    begin
      FDragArmed := False;
      DragForm;
    end;
  end
  else
    case TopEdgeAt(X, Y) of
      0:
        begin
          if FHot = tbNone then
            Cursor := crDefault;
          SetHot(ButtonAt(X, Y));
        end;
      WMSZ_TOPLEFT: ShowEdge(crSizeNWSE);
      WMSZ_TOPRIGHT: ShowEdge(crSizeNESW);
    else
      ShowEdge(crSizeNS);
    end;
end;

procedure THyePanelTitle.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Clicked: THyeTitleButton;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if Button <> mbLeft then
    Exit;
  FDragArmed := False;
  Clicked := FDown;
  FDown := tbNone;
  if Clicked = tbNone then
    Exit;

  Invalidate;
  if ButtonAt(X, Y) = Clicked then
    PressButton(Clicked);
end;

procedure THyePanelTitle.MouseLeave;
begin
  inherited MouseLeave;
  SetHot(tbNone);
end;

{ ---------------------------------------------------------------- Janela }

// O form em que o painel está, mesmo que ele esteja dentro de outro. No designer, nil.
function THyePanelTitle.OwnerForm: TForm;
var
  F: TCustomForm;
begin
  Result := nil;
  if csDesigning in ComponentState then
    Exit;
  F := GetParentForm(Self, False);
  if F is TForm then
    Result := TForm(F);
end;

{ Form aberto dentro de outro (numa aba, por exemplo): não é uma janela que se arraste, minimize
  ou maximize. Só o fechar vale. }
function THyePanelTitle.IsEmbedded: Boolean;
var
  F: TForm;
begin
  F := OwnerForm;
  Result := Assigned(F) and Assigned(F.Parent);
end;

{ O arrasto fica com o Windows, que já cuida de vários monitores e do Esc para desistir.
  Se a janela está maximizada, ela é restaurada debaixo do mouse antes. }
procedure THyePanelTitle.DragForm;
var
  F: TForm;
  P: TPoint;
  OldWidth: Integer;
begin
  F := OwnerForm;
  if (F = nil) or IsEmbedded then
    Exit;

  if FMaximized then
  begin
    if not (IsButtonVisible(tbMaximize) and FEnableMaximizeButton) then
      Exit;
    P := Mouse.CursorPos;
    OldWidth := Max(1, F.Width);
    RestoreForm(F);
    F.SetBounds(P.X - FDragStart.X * F.Width div OldWidth, P.Y - FDragStart.Y, F.Width, F.Height);
  end;

  SetHot(tbNone);
  MouseCapture := False;
  ReleaseCapture;
  SendMessage(F.Handle, WM_SYSCOMMAND, SC_MOVE or HTCAPTION, 0);
end;

procedure THyePanelTitle.MinimizeForm;
var
  F: TForm;
begin
  if csDesigning in ComponentState then
    Exit;
  if Assigned(FOnMinimize) then
  begin
    FOnMinimize(Self);
    Exit;
  end;
  F := OwnerForm;
  if (F = nil) or IsEmbedded then
    Exit;
  // Só o modal minimizado deixaria à vista o form principal, bloqueado. Por este comando, a LCL
  // minimiza a aplicação inteira.
  if fsModal in F.FormState then
    SendMessage(F.Handle, WM_SYSCOMMAND, SC_MINIMIZE, 0)
  else
    F.WindowState := wsMinimized;
end;

procedure THyePanelTitle.ToggleMaximize;
var
  F: TForm;
begin
  F := OwnerForm;
  if (F = nil) or IsEmbedded then
    Exit;
  if FMaximized then
  begin
    RestoreForm(F);
    Exit;
  end;

  FNormalBounds := F.BoundsRect;
  FMaximized := True;
  FReported := True;
  // Sem borda, wsMaximized cobriria a barra de tarefas.
  if F.BorderStyle = bsNone then
    F.BoundsRect := F.Monitor.WorkareaRect
  else
    F.WindowState := wsMaximized;
  Invalidate;
  if Assigned(FOnMaximize) then
    FOnMaximize(Self);
end;

procedure THyePanelTitle.RestoreForm(AForm: TForm);
var
  Area, R: TRect;
begin
  FMaximized := False;
  FReported := False;
  AForm.WindowState := wsNormal;
  if AForm.BorderStyle = bsNone then
  begin
    R := FNormalBounds;
    if (R.Right <= R.Left) or (R.Bottom <= R.Top) then
    begin
      Area := AForm.Monitor.WorkareaRect;
      R := Types.Bounds(Area.Left + Area.Width div 8, Area.Top + Area.Height div 8,
        Area.Width * 3 div 4, Area.Height * 3 div 4);
    end;
    AForm.BoundsRect := R;
  end;
  Invalidate;
  if Assigned(FOnRestore) then
    FOnRestore(Self);
end;

procedure THyePanelTitle.CloseForm;
var
  F: TForm;
begin
  if csDesigning in ComponentState then
    Exit;
  if Assigned(FOnClose) then
  begin
    FOnClose(Self);
    Exit;
  end;
  F := OwnerForm;
  if Assigned(F) then
    F.Close;
end;

procedure THyePanelTitle.UpdateMaximizeState(IsMaximized: Boolean);
begin
  FMaximized := IsMaximized;
  FReported := IsMaximized;
  Invalidate;
end;

procedure THyePanelTitle.Resize;
var
  F: TForm;
begin
  inherited Resize;
  // Com borda, o Windows também maximiza (Win + seta): o botão acompanha.
  F := OwnerForm;
  // Pergunta à janela, porque WindowState só muda depois deste evento.
  if Assigned(F) and F.HandleAllocated and (F.BorderStyle <> bsNone) and not IsIconic(F.Handle) then
  begin
    FMaximized := IsZoomed(F.Handle);
    // Mais tarde: no meio do redimensionamento, o evento encontraria o form pela metade.
    if FOpened and (FMaximized <> FReported) then
      Application.QueueAsyncCall(@ReportState, 0);
  end;
  Invalidate;
  PaintFrame;
end;

// Avisa a mudança feita pelo Windows (Win + seta, arrastar para o topo da tela).
procedure THyePanelTitle.ReportState(Data: PtrInt);
begin
  if FMaximized = FReported then
    Exit;
  FReported := FMaximized;
  if FMaximized then
  begin
    if Assigned(FOnMaximize) then
      FOnMaximize(Self);
  end
  else if Assigned(FOnRestore) then
    FOnRestore(Self);
end;

{ ---------------------------------------------------------------- Propriedades }

procedure THyePanelTitle.FontModified(Sender: TObject);
begin
  Invalidate;
end;

procedure THyePanelTitle.SetBoolean(var AField: Boolean; AValue: Boolean);
begin
  if AField = AValue then
    Exit;
  AField := AValue;
  Invalidate;
end;

procedure THyePanelTitle.SetInteger(var AField: Integer; AValue: Integer);
begin
  if AField = AValue then
    Exit;
  AField := AValue;
  Invalidate;
end;

procedure THyePanelTitle.SetTitle(const AValue: string);
begin
  FTitle := AValue;
  Invalidate;
  NotifyName(tbNone);
end;

procedure THyePanelTitle.SetSubTitle(const AValue: string);
begin
  FSubTitle := AValue;
  Invalidate;
  NotifyName(tbNone);
end;

procedure THyePanelTitle.SetVersion(const AValue: string);
begin
  FVersion := AValue;
  Invalidate;
end;

procedure THyePanelTitle.SetLineColor(const AValue: TColor);
begin
  FLineColor := AValue;
  Invalidate;
end;

procedure THyePanelTitle.SetControlImages(const AValue: TImageList);
begin
  if FControlImages = AValue then
    Exit;
  if Assigned(FControlImages) then
    FControlImages.RemoveFreeNotification(Self);
  FControlImages := AValue;
  if Assigned(FControlImages) then
    FControlImages.FreeNotification(Self);
  Invalidate;
end;

procedure THyePanelTitle.SetCloseImageIndex(const AValue: Integer);
begin
  SetInteger(FCloseImageIndex, AValue);
end;

procedure THyePanelTitle.SetMaximizeImageIndex(const AValue: Integer);
begin
  SetInteger(FMaximizeImageIndex, AValue);
end;

procedure THyePanelTitle.SetRestoreImageIndex(const AValue: Integer);
begin
  SetInteger(FRestoreImageIndex, AValue);
end;

procedure THyePanelTitle.SetMinimizeImageIndex(const AValue: Integer);
begin
  SetInteger(FMinimizeImageIndex, AValue);
end;

procedure THyePanelTitle.SetUseGlyphs(const AValue: Boolean);
begin
  SetBoolean(FUseGlyphs, AValue);
end;

procedure THyePanelTitle.SetShowMinimizeButton(const AValue: Boolean);
begin
  SetBoolean(FShowMinimizeButton, AValue);
end;

procedure THyePanelTitle.SetShowMaximizeButton(const AValue: Boolean);
begin
  SetBoolean(FShowMaximizeButton, AValue);
end;

procedure THyePanelTitle.SetShowCloseButton(const AValue: Boolean);
begin
  SetBoolean(FShowCloseButton, AValue);
end;

procedure THyePanelTitle.SetShowVersionLine(const AValue: Boolean);
begin
  SetBoolean(FShowVersionLine, AValue);
end;

procedure THyePanelTitle.SetMinimizeButton(const AValue: Boolean);
begin
  SetBoolean(FEnableMinimizeButton, AValue);
end;

procedure THyePanelTitle.SetMaximizeButton(const AValue: Boolean);
begin
  SetBoolean(FEnableMaximizeButton, AValue);
end;

procedure THyePanelTitle.SetCloseButton(const AValue: Boolean);
begin
  SetBoolean(FEnableCloseButton, AValue);
end;

procedure THyePanelTitle.SetTitleFont(const AValue: TFont);
begin
  FTitleFont.Assign(AValue);
end;

procedure THyePanelTitle.SetSubTitleFont(const AValue: TFont);
begin
  FSubTitleFont.Assign(AValue);
end;

procedure THyePanelTitle.SetVersionFont(const AValue: TFont);
begin
  FVersionFont.Assign(AValue);
end;

initialization
  LoadSystem;
end.
