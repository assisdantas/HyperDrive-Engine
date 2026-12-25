unit HyePanelTitle;

{ THyePanelTitle: barra de título própria no lugar da original do Windows.

  - Form com borda (bsSizeable, o padrão): some só a barra original. Continuam a borda, a
    sombra, o redimensionar e o encaixe nos cantos da tela (HideCaption). Em sessão remota sem
    a composição do Windows, a borda é desenhada aqui, fina e na cor da barra.
  - Form com BorderStyle = bsNone: janela sem borda nenhuma, de tamanho fixo.

  Mostra título, subtítulo e versão, e os botões minimizar, maximizar/restaurar e fechar.
  Arrastar a barra move a janela; duplo clique maximiza ou restaura.

  Os botões usam ControlImages. Sem lista de imagens, ou com UseGlyphs = True, são desenhados
  pelo próprio componente na cor de TitleFont, para acompanhar o tema da rotina. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, LMessages, LazUTF8, Windows,
  Controls, ExtCtrls, Graphics, Forms, ImgList;

type
  TWindowActionEvent = procedure(Sender: TObject) of object;

  THyeTitleButton = (tbNone, tbClose, tbMaximize, tbMinimize);

  { THyePanelTitle }

  THyePanelTitle = class(TPanel)
  private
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
    FNormalBounds: TRect;       // lugar da janela fora do maximizado
    FHot: THyeTitleButton;      // botão sob o mouse
    FDown: THyeTitleButton;     // botão apertado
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
    function ButtonImageIndex(AButton: THyeTitleButton): Integer;
    function ButtonsLeft: Integer;
    procedure SetHot(AButton: THyeTitleButton);
    procedure PaintButton(AButton: THyeTitleButton);
    procedure PaintGlyph(AButton: THyeTitleButton; const ARect: TRect; AColor: TColor);
    procedure PaintLabel(const AText: string; AFont: TFont; const ARect: TRect; AAlign: TAlignment);

    function OwnerForm: TForm;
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
  protected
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

const
  // Medidas a 96 DPI.
  MARGIN = 8;
  SUBTITLE_TOP = 40;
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

type
  TSubclassProc = function(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM;
    AId, AData: PtrUInt): LRESULT; stdcall;

// Por número: a comctl32 sem temas não exporta os nomes.
function SetWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId, AData: PtrUInt): BOOL; stdcall;
  external 'comctl32.dll' index 410;
function RemoveWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId: PtrUInt): BOOL; stdcall;
  external 'comctl32.dll' index 412;
function DefSubclassProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' index 413;

function DwmGetWindowAttribute(AWnd: HWND; AAttribute: DWORD; AValue: Pointer; ASize: DWORD): HRESULT; stdcall;
  external 'dwmapi.dll';

{ Sem composição, é o próprio Windows que desenha a barra e as bordas antigas, por cima da
  janela, a cada troca de ativação, título ou ícone. }
function IsComposed(AWnd: HWND): Boolean;
var
  Enabled: BOOL;
begin
  Enabled := False;
  Result := (DwmGetWindowAttribute(AWnd, DWMWA_NCRENDERING_ENABLED, @Enabled, SizeOf(Enabled)) = S_OK) and Enabled;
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
    Inc(AInner.Right, GetSystemMetrics(SM_CXVSCROLL));
  if Style and WS_HSCROLL <> 0 then
    Inc(AInner.Bottom, GetSystemMetrics(SM_CYHSCROLL));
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
      Points[I] := Types.Point(Wnd.Right * (I + 1) div 4, GetSystemMetrics(SM_CYSIZEFRAME) + 12);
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
begin
  Panel := THyePanelTitle(AData);
  case AMsg of
    WM_ERASEBKGND:
      begin
        Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
        { A LCL conta o tamanho do form como se a moldura original existisse, e só apaga até
          ali. O que falta para o fim da janela é pintado aqui. }
        Form := GetParentForm(Panel);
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

{ THyePanelTitle }

constructor THyePanelTitle.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  // O Caption não é usado: sem isto, o nome do componente aparecia no meio da barra.
  ControlStyle := ControlStyle - [csSetCaption] + [csOpaque];

  Align := alTop;
  Height := 64;
  BevelOuter := bvNone;
  Color := $001509B9;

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
end;

destructor THyePanelTitle.Destroy;
begin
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
    Title := 'Título';
    SubTitle := 'Subtítulo';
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
  HookCaption;
end;

procedure THyePanelTitle.DestroyWnd;
begin
  UnhookCaption;
  inherited DestroyWnd;
end;

procedure THyePanelTitle.HookCaption;
var
  F: TForm;
begin
  F := OwnerForm;
  if not FHideCaption or (F = nil) or not F.HandleAllocated or (F.Parent <> nil)
    or (F.BorderStyle = bsNone) then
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
  Result := FFrameOverdrawn or not IsComposed(FHookedForm);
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
begin
  if FHookedForm = 0 then
    Exit;
  RemoveWindowSubclass(FHookedForm, @NoCaptionProc, 1);
  if IsWindow(FHookedForm) and not (csDestroying in ComponentState) then
    RefreshFrame(FHookedForm);
  FHookedForm := 0;
  FFrameOverdrawn := False;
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

{ A borda de cima fica coberta pela barra: ela mesma redimensiona ali. Devolve o lado a
  puxar (WMSZ_*), ou 0. }
function THyePanelTitle.TopEdgeAt(X, Y: Integer): Integer;
var
  F: TForm;
  Edge: Integer;
begin
  Result := 0;
  F := OwnerForm;
  Edge := Scale96ToFont(TOP_EDGE);
  if (FHookedForm = 0) or FMaximized or (F = nil) or (Y < 0) or (Y >= Edge)
    or not (F.BorderStyle in [bsSizeable, bsSizeToolWin]) then
    Exit;
  if X < 2 * Edge then
    Result := WMSZ_TOPLEFT
  else if X >= ClientWidth - 2 * Edge then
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
  Result := FUseGlyphs or not Assigned(FControlImages);
end;

function THyePanelTitle.IsButtonVisible(AButton: THyeTitleButton): Boolean;
begin
  case AButton of
    tbClose: Result := FShowCloseButton;
    tbMaximize: Result := FShowMaximizeButton;
    tbMinimize: Result := FShowMinimizeButton;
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
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := GetColorResolvingParent;
  Canvas.FillRect(ClientRect);

  M := Scale96ToFont(MARGIN);
  SubTop := Scale96ToFont(SUBTITLE_TOP);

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
  case B of
    tbClose: Message.HintInfo^.HintStr := 'Fechar';
    tbMinimize: Message.HintInfo^.HintStr := 'Minimizar';
    tbMaximize:
      if FMaximized then
        Message.HintInfo^.HintStr := 'Restaurar'
      else
        Message.HintInfo^.HintStr := 'Maximizar';
  else
    Exit;
  end;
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
  else if (ssDouble in Shift) and FShowMaximizeButton and FEnableMaximizeButton then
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
    if (Abs(X - FDragStart.X) >= GetSystemMetrics(SM_CXDRAG))
      or (Abs(Y - FDragStart.Y) >= GetSystemMetrics(SM_CYDRAG)) then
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
  if (ButtonAt(X, Y) <> Clicked) or not IsButtonEnabled(Clicked) then
    Exit;
  SetHot(tbNone);
  // Por último: a janela pode ser destruída aqui.
  case Clicked of
    tbClose: CloseForm;
    tbMaximize: ToggleMaximize;
    tbMinimize: MinimizeForm;
  end;
end;

procedure THyePanelTitle.MouseLeave;
begin
  inherited MouseLeave;
  SetHot(tbNone);
end;

{ ---------------------------------------------------------------- Janela }

function THyePanelTitle.OwnerForm: TForm;
var
  F: TCustomForm;
begin
  Result := nil;
  if csDesigning in ComponentState then
    Exit;
  F := GetParentForm(Self);
  if F is TForm then
    Result := TForm(F);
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
  if F = nil then
    Exit;

  if FMaximized then
  begin
    if not (FShowMaximizeButton and FEnableMaximizeButton) then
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
  if Assigned(F) then
    F.WindowState := wsMinimized;
end;

procedure THyePanelTitle.ToggleMaximize;
var
  F: TForm;
begin
  F := OwnerForm;
  if F = nil then
    Exit;
  if FMaximized then
  begin
    RestoreForm(F);
    Exit;
  end;

  FNormalBounds := F.BoundsRect;
  FMaximized := True;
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
    FMaximized := IsZoomed(F.Handle);
  Invalidate;
  PaintFrame;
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
end;

procedure THyePanelTitle.SetSubTitle(const AValue: string);
begin
  FSubTitle := AValue;
  Invalidate;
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

end.
