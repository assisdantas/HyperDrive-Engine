unit HyeLoadingPanel;

{ THyeLoadingPanel: aviso de espera sobre o form, com anel girando, texto e barra de progresso.

    HyeLoadingPanel1.BeginWait('Consultando pedidos...');
    try
      Query.Open;
    finally
      HyeLoadingPanel1.EndWait;
    end;

  O anel gira mesmo com a aplicação parada numa consulta: quem o desenha é outra thread, direto na
  janela do painel e só com a API do Windows, porque a LCL não pode ser usada fora da principal.

  Na aplicação, o painel fica escondido até BeginWait e aparece no centro do Parent. Com BlockForm,
  o form não recebe mouse nem teclado enquanto isso, e o que foi clicado ou digitado durante a
  espera é descartado, em vez de agir depois dela.

  Depois de uns 5 segundos sem resposta, o Windows troca a janela por uma cópia parada, com "Não está
  respondendo" no título. A primeira espera com anel desliga essa troca na aplicação inteira, até
  ela fechar: é o único jeito que o Windows oferece.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Windows, LCLType, LCLIntf, LMessages, Controls, ExtCtrls, Graphics, Forms;

type

  { O tema da aplicação, do pacote hyeapptheme, sem depender dele. A mesma declaração está na unit
    HyeTheme: mudar um campo exige mudar lá. Colors: TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;
    Count: Integer;
    Colors, OldColors: PColor;
  end;

  { THyeLoadingPanel }

  THyeLoadingPanel = class(TCustomPanel)
  private
    // O que o tema pôs em cada cor; clNone: nada.
    FThemeRing, FThemeBack: TColor;
    FThemeText: TColor;
    FWaitCount: Integer;
    FBlockForm: Boolean;
    FBlocked: HWND;         // a janela que está sem mouse e teclado; 0 se nenhuma
    FShowRing: Boolean;
    FRingColor: TColor;
    FMax: Integer;
    FPosition: Integer;
    FRing: TThread;
    procedure SetShowRing(const AValue: Boolean);
    procedure SetRingColor(const AValue: TColor);
    procedure SetMax(const AValue: Integer);
    procedure SetPosition(const AValue: Integer);
    function GetWaiting: Boolean;
    function RingRect: TRect;
    function BarWidth: Integer;
    procedure StartRing;
    procedure StopRing;
    procedure Block;
    procedure Unblock;
    procedure Changed;
    procedure CMColorChanged(var Message: TLMessage); message CM_COLORCHANGED;
    procedure CMTextChanged(var Message: TLMessage); message CM_TEXTCHANGED;
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  protected
    class function GetControlClassDefaultSize: TSize; override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Paint; override;
    procedure Resize; override;
    procedure SetName(const AValue: TComponentName); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EraseBackground(DC: HDC); override;

    { Mostra o aviso, já pintado na volta. AText vazio mantém o Caption. As chamadas podem ser
      aninhadas: o painel some no último EndWait. Só na thread principal. }
    procedure BeginWait(const AText: string = '');
    procedure EndWait;
    property Waiting: Boolean read GetWaiting;
  published
    // O texto, com uma ou mais linhas. Mudar durante a espera já pinta na hora.
    property Caption;
    { Barra de progresso no pé do painel, de 0 a Max. Com Max = 0, ela não aparece. Mudar durante a
      espera já pinta na hora. }
    property Max: Integer read FMax write SetMax default 0;
    property Position: Integer read FPosition write SetPosition default 0;
    property ShowRing: Boolean read FShowRing write SetShowRing default True;
    // Cor do anel e da barra.
    property RingColor: TColor read FRingColor write SetRingColor default clHighlight;
    // Durante a espera, o form não recebe mouse nem teclado.
    property BlockForm: Boolean read FBlockForm write FBlockForm default True;

    property Color default clWindow;
    property Constraints;
    property Font;
    property ParentFont;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyeloadingpanel_icons.res}

resourcestring
  rsAguarde = 'Aguarde...';
  rsSemParent = '%s: defina o Parent antes de BeginWait.';

const
  // Medidas a 96 DPI.
  MARGIN = 16;
  RING_SIZE = 28;
  BAR_HEIGHT = 3;

  RING_TURN = 1100;     // milissegundos por volta
  RING_FRAME = 30;
  RING_ARC = 100;       // graus
  SMOOTH = 4;           // o anel é desenhado maior e reduzido, para a borda sair lisa

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeLoadingPanel]);
end;

// AAmount de 0 (só AFrom) a 100 (só ATo).
function MixColor(AFrom, ATo: COLORREF; AAmount: Integer): COLORREF;

  function Mix(A, B: Byte): Byte;
  begin
    Result := (A * (100 - AAmount) + B * AAmount) div 100;
  end;

begin
  Result := RGB(Mix(GetRValue(AFrom), GetRValue(ATo)), Mix(GetGValue(AFrom), GetGValue(ATo)),
    Mix(GetBValue(AFrom), GetBValue(ATo)));
end;

{ ---------------------------------------------------------------- Anel }

// O quadro do momento, pelo relógio: a pintura do painel e a da thread saem iguais. Nada de LCL aqui.
procedure DrawRing(ADC: HDC; const ARect: TRect; ABack, AInk: COLORREF);
var
  Memory: HDC;
  Bitmap, OldBitmap: HBITMAP;
  OldPen, OldBrush: HGDIOBJ;
  Brush: HBRUSH;
  Area: Windows.TRect;
  Size, Thick, First, Last: Integer;
  Start: Double;

  procedure Stroke(AColor: COLORREF; AFrom, ATo: Double);
  var
    Pen: HPEN;
    Style: TLogBrush;
    Center: Integer;
  begin
    Style := Default(TLogBrush);
    Style.lbStyle := BS_SOLID;
    Style.lbColor := AColor;
    Pen := ExtCreatePen(PS_GEOMETRIC or PS_SOLID or PS_ENDCAP_ROUND, Thick, Style, 0, nil);
    SelectObject(Memory, Pen);
    Center := Size div 2;
    // O Arc vai no sentido anti-horário, do primeiro ponto ao segundo.
    Windows.Arc(Memory, First, First, Last, Last,
      Center + Round(Size * Cos(ATo)), Center + Round(Size * Sin(ATo)),
      Center + Round(Size * Cos(AFrom)), Center + Round(Size * Sin(AFrom)));
    SelectObject(Memory, OldPen);
    DeleteObject(Pen);
  end;

begin
  Size := (ARect.Right - ARect.Left) * SMOOTH;
  if Size <= 0 then
    Exit;
  Thick := Size div 9;
  First := Thick div 2 + 1;
  Last := Size - Thick div 2 - 1;
  Start := (GetTickCount64 mod RING_TURN) / RING_TURN * 2 * Pi;

  Memory := CreateCompatibleDC(ADC);
  Bitmap := CreateCompatibleBitmap(ADC, Size, Size);
  OldBitmap := SelectObject(Memory, Bitmap);
  OldPen := GetCurrentObject(Memory, OBJ_PEN);
  OldBrush := SelectObject(Memory, GetStockObject(NULL_BRUSH));
  Area := Types.Rect(0, 0, Size, Size);
  Brush := CreateSolidBrush(ABack);
  Windows.FillRect(Memory, Area, Brush);
  DeleteObject(Brush);

  Stroke(MixColor(ABack, AInk, 18), 0, 0);   // pontos iguais: a volta inteira
  Stroke(AInk, Start, Start + DegToRad(RING_ARC));

  SetStretchBltMode(ADC, HALFTONE);
  SetBrushOrgEx(ADC, 0, 0, nil);
  StretchBlt(ADC, ARect.Left, ARect.Top, ARect.Right - ARect.Left, ARect.Bottom - ARect.Top,
    Memory, 0, 0, Size, Size, SRCCOPY);
  SelectObject(Memory, OldBrush);
  SelectObject(Memory, OldBitmap);
  DeleteObject(Bitmap);
  DeleteDC(Memory);
end;

type

  { TRingThread }

  { Desenha o anel até ser destruída. O que ela usa não muda depois de criada: outra cor ou outro
    tamanho é outra thread. Ela não manda mensagem à janela, então a principal pode esperar por ela. }
  TRingThread = class(TThread)
  private
    FWnd: HWND;
    FRect: TRect;
    FBack: COLORREF;
    FInk: COLORREF;
    FStop: THandle;
  protected
    procedure Execute; override;
  public
    constructor Create(AWnd: HWND; const ARect: TRect; ABack, AInk: COLORREF);
    destructor Destroy; override;
  end;

constructor TRingThread.Create(AWnd: HWND; const ARect: TRect; ABack, AInk: COLORREF);
begin
  FWnd := AWnd;
  FRect := ARect;
  FBack := ABack;
  FInk := AInk;
  FStop := CreateEvent(nil, True, False, nil);
  inherited Create(False);
end;

destructor TRingThread.Destroy;
begin
  SetEvent(FStop);
  inherited Destroy;   // espera Execute terminar
  CloseHandle(FStop);
end;

procedure TRingThread.Execute;
var
  DC: HDC;
begin
  while WaitForSingleObject(FStop, RING_FRAME) = WAIT_TIMEOUT do
  begin
    if not IsWindowVisible(FWnd) then
      Continue;
    DC := Windows.GetDC(FWnd);
    if DC = 0 then
      Continue;
    DrawRing(DC, FRect, FBack, FInk);
    GdiFlush;
    Windows.ReleaseDC(FWnd, DC);
  end;
end;

procedure DisableProcessWindowsGhosting; stdcall; external 'user32.dll';

{ ---------------------------------------------------------------- Teclado }

var
  KeyHook: HHOOK = 0;
  KeyHookUsers: Integer = 0;

{ Desabilitar a janela barra o mouse, mas não as teclas do campo que já tinha o foco. Tirar o foco
  dele dispararia a validação do campo. }
function KeyProc(ACode: Integer; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  Wnd: HWND;
begin
  if ACode >= 0 then
  begin
    Wnd := Windows.GetFocus;
    if Wnd = 0 then
      Wnd := Windows.GetActiveWindow;
    if (Wnd <> 0) and not IsWindowEnabled(GetAncestor(Wnd, GA_ROOT)) then
      Exit(1);
  end;
  Result := CallNextHookEx(KeyHook, ACode, AWParam, ALParam);
end;

{ ---------------------------------------------------------------- THyeLoadingPanel }

const
  // Posições em THyeThemeColor.
  THEME_BRAND = 0;
  THEME_SURFACE = 2;
  THEME_TEXT = 4;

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

constructor THyeLoadingPanel.Create(AOwner: TComponent);
var
  Theme: THyeThemeMessage;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption, csAcceptsControls] + [csOpaque];
  BevelOuter := bvNone;
  Color := clWindow;
  FBlockForm := True;
  FShowRing := True;
  FRingColor := clHighlight;
  // No designer ele aparece, para ser ajustado.
  if not (csDesigning in ComponentState) then
    Visible := False;
  with GetControlClassDefaultSize do
    SetInitialBounds(0, 0, CX, CY);
  FThemeRing := clNone;
  FThemeBack := clNone;
  FThemeText := clWindowText;
  QueryTheme(Theme);
  if Assigned(Theme.Colors) then
    ThemeChanged(Theme);
end;

procedure THyeLoadingPanel.ThemeChanged(var Message: THyeThemeMessage);
begin
  Message.Handled := True;
  FThemeText := clWindowText;
  if Assigned(Message.Colors) then
    FThemeText := Message.Colors[THEME_TEXT];
  RingColor := FollowTheme(Message, RingColor, clHighlight, THEME_BRAND, FThemeRing);
  Color := FollowTheme(Message, Color, clWindow, THEME_SURFACE, FThemeBack);
  Invalidate;
end;

destructor THyeLoadingPanel.Destroy;
begin
  FWaitCount := 0;
  StopRing;
  Unblock;
  inherited Destroy;
end;

class function THyeLoadingPanel.GetControlClassDefaultSize: TSize;
begin
  Result.CX := 280;
  Result.CY := 64;
end;

// O texto de exemplo só entra ao soltar o componente no designer: apagado, ele não volta.
procedure THyeLoadingPanel.SetName(const AValue: TComponentName);
var
  Dropped: Boolean;
begin
  Dropped := (Name = '') and (csDesigning in ComponentState) and not (csLoading in ComponentState);
  inherited SetName(AValue);
  if Dropped and (Caption = '') then
    Caption := rsAguarde;
end;

procedure THyeLoadingPanel.CreateWnd;
begin
  inherited CreateWnd;
  StartRing;
end;

procedure THyeLoadingPanel.DestroyWnd;
begin
  StopRing;
  inherited DestroyWnd;
end;

procedure THyeLoadingPanel.Resize;
begin
  inherited Resize;
  StartRing;
  Invalidate;
end;

{ ---------------------------------------------------------------- Espera }

function THyeLoadingPanel.GetWaiting: Boolean;
begin
  Result := FWaitCount > 0;
end;

procedure THyeLoadingPanel.BeginWait(const AText: string);
var
  F: TCustomForm;
begin
  if Parent = nil then
    raise EComponentError.CreateFmt(rsSemParent, [Name]);
  if AText <> '' then
    Caption := AText;
  Inc(FWaitCount);
  if FWaitCount > 1 then
    Exit;

  AnchorHorizontalCenterTo(Parent);
  AnchorVerticalCenterTo(Parent);
  Visible := True;
  BringToFront;
  StartRing;
  if FBlockForm then
    Block;
  // A aplicação pode parar logo em seguida: o form e o aviso já ficam pintados.
  F := GetParentForm(Self);
  if Assigned(F) and F.HandleAllocated then
    RedrawWindow(F.Handle, nil, 0, RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

procedure THyeLoadingPanel.EndWait;
begin
  if FWaitCount = 0 then
    Exit;
  Dec(FWaitCount);
  if FWaitCount > 0 then
    Exit;
  StopRing;
  Visible := False;
  Unblock;
end;

procedure THyeLoadingPanel.Block;
var
  F: TCustomForm;
begin
  F := GetParentForm(Self);
  // Já desabilitada: há um form modal por cima, ou outro aviso de espera. Quem fez isso desfaz.
  if (F = nil) or not F.HandleAllocated or not IsWindowEnabled(F.Handle) then
    Exit;
  FBlocked := F.Handle;
  EnableWindow(FBlocked, False);
  if KeyHookUsers = 0 then
    KeyHook := SetWindowsHookEx(WH_KEYBOARD, @KeyProc, 0, GetCurrentThreadId);
  Inc(KeyHookUsers);
end;

procedure THyeLoadingPanel.Unblock;
var
  Msg: TMsg;
begin
  if FBlocked = 0 then
    Exit;
  { Com a aplicação parada, os cliques e as teclas ficam na fila e só são entregues agora. Saem
    antes de a janela voltar a aceitá-los. }
  while PeekMessage(Msg, 0, WM_MOUSEFIRST, WM_MOUSELAST, PM_REMOVE) do;
  while PeekMessage(Msg, 0, WM_KEYFIRST, WM_KEYLAST, PM_REMOVE) do;
  if IsWindow(FBlocked) then
    EnableWindow(FBlocked, True);
  FBlocked := 0;
  Dec(KeyHookUsers);
  if KeyHookUsers = 0 then
  begin
    UnhookWindowsHookEx(KeyHook);
    KeyHook := 0;
  end;
end;

procedure THyeLoadingPanel.StartRing;
begin
  StopRing;
  if (FWaitCount = 0) or not FShowRing or not HandleAllocated then
    Exit;
  DisableProcessWindowsGhosting;
  FRing := TRingThread.Create(Handle, RingRect, ColorToRGB(GetColorResolvingParent), ColorToRGB(FRingColor));
end;

procedure THyeLoadingPanel.StopRing;
begin
  FreeAndNil(FRing);
end;

// Durante a espera, pinta na hora: a aplicação pode estar num laço, sem tratar mensagens.
procedure THyeLoadingPanel.Changed;
begin
  Invalidate;
  if Waiting and HandleAllocated then
    UpdateWindow(Handle);
end;

{ ---------------------------------------------------------------- Pintura }

procedure THyeLoadingPanel.EraseBackground(DC: HDC);
begin
  // Paint cobre o painel inteiro.
end;

function THyeLoadingPanel.RingRect: TRect;
var
  Size: Integer;
begin
  Size := Min(Scale96ToFont(RING_SIZE), ClientHeight - 2 * Scale96ToFont(BAR_HEIGHT));
  Result := Types.Bounds(Scale96ToFont(MARGIN), (ClientHeight - Size) div 2, Size, Size);
end;

// Largura cheia da barra de progresso.
function THyeLoadingPanel.BarWidth: Integer;
begin
  Result := 0;
  if FMax > 0 then
    Result := Int64(ClientWidth - 2) * EnsureRange(FPosition, 0, FMax) div FMax;
end;

procedure THyeLoadingPanel.Paint;
var
  R, Ring: TRect;
  Back, Ink: TColor;
  Style: TTextStyle;
  Bar: Integer;
begin
  Back := ColorToRGB(GetColorResolvingParent);
  Ink := ColorToRGB(FRingColor);
  R := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Back;
  Canvas.FillRect(R);

  if FMax > 0 then
  begin
    Bar := R.Bottom - 1 - Scale96ToFont(BAR_HEIGHT);
    Canvas.Brush.Color := TColor(MixColor(Back, Ink, 18));
    Canvas.FillRect(1, Bar, R.Right - 1, R.Bottom - 1);
    Canvas.Brush.Color := Ink;
    Canvas.FillRect(1, Bar, 1 + BarWidth, R.Bottom - 1);
  end;

  Canvas.Font := Font;
  if Canvas.Font.Color = clDefault then
    Canvas.Font.Color := FThemeText;
  Canvas.Brush.Color := TColor(MixColor(Back, ColorToRGB(Canvas.Font.Color), 30));
  Canvas.FrameRect(R);

  Types.InflateRect(R, -Scale96ToFont(MARGIN), -1);
  if FShowRing then
  begin
    Ring := RingRect;
    DrawRing(Canvas.Handle, Ring, COLORREF(Back), COLORREF(Ink));
    R.Left := Ring.Right + Scale96ToFont(MARGIN) * 3 div 4;
  end;
  if R.Right <= R.Left then
    Exit;
  Style := Canvas.TextStyle;
  Style.SingleLine := False;
  Style.Wordbreak := True;
  Style.Layout := tlCenter;
  if FShowRing then
    Style.Alignment := taLeftJustify
  else
    Style.Alignment := taCenter;
  Style.Clipping := True;
  Style.Opaque := False;
  Style.ShowPrefix := False;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(R, R.Left, R.Top, Caption, Style);
end;

{ ---------------------------------------------------------------- Propriedades }

procedure THyeLoadingPanel.CMTextChanged(var Message: TLMessage);
begin
  inherited;
  Changed;
end;

procedure THyeLoadingPanel.CMColorChanged(var Message: TLMessage);
begin
  inherited;
  StartRing;
  Changed;
end;

procedure THyeLoadingPanel.SetShowRing(const AValue: Boolean);
begin
  if FShowRing = AValue then
    Exit;
  FShowRing := AValue;
  StartRing;
  Changed;
end;

procedure THyeLoadingPanel.SetRingColor(const AValue: TColor);
begin
  if FRingColor = AValue then
    Exit;
  FRingColor := AValue;
  StartRing;
  Changed;
end;

procedure THyeLoadingPanel.SetMax(const AValue: Integer);
begin
  if FMax = AValue then
    Exit;
  FMax := Math.Max(0, AValue);
  Changed;
end;

procedure THyeLoadingPanel.SetPosition(const AValue: Integer);
var
  Old: Integer;
begin
  if FPosition = AValue then
    Exit;
  Old := BarWidth;
  FPosition := AValue;
  // Num laço longo, a maioria das mudanças não anda nem um pixel.
  if BarWidth <> Old then
    Changed;
end;

end.
