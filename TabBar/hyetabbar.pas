unit HyeTabBar;

{ THyeTabBar: abas com o desenho da suíte para um TPageControl.

    abaPrincipal.PageControl := pgcPrincipal;

  Ponha a barra em cima (alTop) e o TPageControl embaixo (alClient). Com o programa em execução, as abas
  originais somem e a barra as mostra. O TPageControl continua cuidando das páginas: ActivePage,
  TabVisible, OnChanging e OnChange funcionam como antes, e a barra acompanha as mudanças por código.

  Só Windows: a moldura das páginas some por um subclass da janela do TPageControl (comctl32).

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math, Windows, Types, LCLType, Controls, ComCtrls, Graphics, Forms;

type
  { O tema da aplicação, do pacote hyeapptheme, sem depender dele. A mesma declaração está na unit
    HyeTheme: mudar um campo exige mudar lá. Colors: TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;
    Count: Integer;
    Colors, OldColors: PColor;
  end;

  THyeThemeCardMessage = record
    Name: string[31];
    Canvas: TCanvas;
    Bounds: TRect;
    Radius: Integer;
    Fill, Border: TColor;
  end;

  { THyeTabBar }

  THyeTabBar = class(TCustomControl)
  private
    FPageControl: TPageControl;
    FHot: Integer;          // a página sob o mouse; -1: nenhuma
    FShown: string;         // o que está desenhado, para saber se mudou
    FHooked: HWND;          // a janela do TPageControl com o subclass
    FShowFocus: Boolean;    // o foco veio do teclado: só assim ele tem contorno
    FPageBack: TColor;      // o fundo que a barra pôs nas páginas; clDefault: nenhum
    procedure SetPageControl(AValue: TPageControl);
    procedure SetHot(AValue: Integer);
    procedure SetShowFocus(AValue: Boolean);
    procedure HideTabs(AHide: Boolean);
    procedure LimitPages(ALimit: Boolean);
    procedure HookPages;
    procedure UnhookPages;
    procedure ColorPages(ABack: TColor);
    procedure SelectPage(AIndex: Integer);
    procedure CheckPages(Sender: TObject; var Done: Boolean);
    function State: string;
    function TabWidths: TIntegerDynArray;
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  protected
    class function GetControlClassDefaultSize: TSize; override;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure EraseBackground(DC: HDC); override;
    destructor Destroy; override;
    // A página da aba em X, Y; -1: nenhuma. O índice é o de PageControl.Pages.
    function PageAt(X, Y: Integer): Integer;
    // O retângulo da aba; vazio se ela não aparece.
    function TabRect(AIndex: Integer): TRect;
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    // As páginas. Ao ligar, as abas originais somem; ao desligar, voltam.
    property PageControl: TPageControl read FPageControl write SetPageControl;
    property ParentColor default True;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyetabbar_icons.res}

const
  // Medidas a 96 DPI.
  TAB_PADDING = 16;
  LINE_HEIGHT = 3;
  MIN_PAGE = 60;
  // Posições em THyeThemeColor.
  THEME_BRAND = 0;
  THEME_BORDER = 3;
  THEME_SOFT_TEXT = 5;
  THEME_HIGHLIGHT = 13;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeTabBar]);
end;

// O tema em uso; Colors = nil se não há.
function QueryTheme(out AMessage: THyeThemeMessage): TComponent;
begin
  AMessage := Default(THyeThemeMessage);
  AMessage.Name := 'HyeThemeColors';
  Result := Application.FindComponent('HyeThemeHub');
  if Assigned(Result) then
    Result.DispatchStr(AMessage);
end;

// Retângulo de cantos arredondados, desenhado pelo tema.
procedure DrawCard(AHub: TComponent; ACanvas: TCanvas; const ARect: TRect; ARadius: Integer; AFill, ABorder: TColor);
var
  Msg: THyeThemeCardMessage;
begin
  Msg.Name := 'HyeThemeCard';
  Msg.Canvas := ACanvas;
  Msg.Bounds := ARect;
  Msg.Radius := ARadius;
  Msg.Fill := AFill;
  Msg.Border := ABorder;
  AHub.DispatchStr(Msg);
end;

function MixColor(ABack, AFront: TColor; APercent: Integer): TColor;
begin
  ABack := ColorToRGB(ABack);
  AFront := ColorToRGB(AFront);
  Result := RGBToColor(
    (Red(ABack) * (100 - APercent) + Red(AFront) * APercent) div 100,
    (Green(ABack) * (100 - APercent) + Green(AFront) * APercent) div 100,
    (Blue(ABack) * (100 - APercent) + Blue(AFront) * APercent) div 100);
end;

type
  TSubclassProc = function(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM; AId, AData: PtrUInt): LRESULT; stdcall;

function SetWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId, AData: PtrUInt): BOOL; stdcall; external 'comctl32.dll';
function RemoveWindowSubclass(AWnd: HWND; AProc: TSubclassProc; AId: PtrUInt): BOOL; stdcall; external 'comctl32.dll';
function DefSubclassProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall; external 'comctl32.dll';

{ A altura que os controles alTop ocupam, descendo pelos alClient: o que há numa página pode estar num
  painel, num form embutido ou em outras abas. }
function TopHeight(AParent: TWinControl): Integer;
var
  I, Inner: Integer;
  Child: TControl;
begin
  Result := 0;
  Inner := 0;
  for I := 0 to AParent.ControlCount - 1 do
  begin
    Child := AParent.Controls[I];
    if AParent is TCustomTabControl then
      Inner := Max(Inner, TopHeight(TWinControl(Child)))   // qualquer página pode ser a próxima
    else if Child.IsControlVisible then
      case Child.Align of
        alTop:
          Inc(Result, Child.Height + Child.BorderSpacing.AroundTop + Child.BorderSpacing.AroundBottom);
        alClient:
          if Child is TWinControl then
            Inner := Max(Inner, TopHeight(TWinControl(Child)) + Child.BorderSpacing.AroundTop
              + Child.BorderSpacing.AroundBottom);
      end;
  end;
  Inc(Result, Inner);
end;

{ O TPageControl pergunta por TCM_ADJUSTRECT quanto sobra para a página, descontada a moldura. Sem mexer
  no retângulo, a página ocupa tudo e a cobre. }
function PagesProc(AWnd: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM; AId, AData: PtrUInt): LRESULT; stdcall;
const
  TCM_ADJUSTRECT = $1300 + 40;
begin
  if AMsg = TCM_ADJUSTRECT then
    Exit(0);
  if AMsg = WM_NCDESTROY then
    RemoveWindowSubclass(AWnd, TSubclassProc(@PagesProc), AId);
  Result := DefSubclassProc(AWnd, AMsg, AWParam, ALParam);
end;

constructor THyeTabBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPageBack := clDefault;
  FHot := -1;
  TabStop := True;
  ParentColor := True;
  DoubleBuffered := True;
  with GetControlClassDefaultSize do
    SetInitialBounds(0, 0, CX, CY);
  if not (csDesigning in ComponentState) then
    Application.AddOnIdleHandler(@CheckPages);
end;

destructor THyeTabBar.Destroy;
begin
  Application.RemoveOnIdleHandler(@CheckPages);
  PageControl := nil;
  inherited Destroy;
end;

class function THyeTabBar.GetControlClassDefaultSize: TSize;
begin
  Result.CX := 300;
  Result.CY := 36;
end;

procedure THyeTabBar.Loaded;
begin
  inherited Loaded;
  HideTabs(True);
end;

procedure THyeTabBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FPageControl) then
  begin
    FPageControl := nil;
    FHooked := 0;
    Invalidate;
  end;
end;

procedure THyeTabBar.SetPageControl(AValue: TPageControl);
begin
  if FPageControl = AValue then
    Exit;
  if Assigned(FPageControl) then
  begin
    HideTabs(False);
    FPageControl.RemoveFreeNotification(Self);
  end;
  FPageControl := AValue;
  FHot := -1;
  if Assigned(AValue) then
  begin
    AValue.FreeNotification(Self);
    HideTabs(True);
  end;
  Invalidate;
end;

// No designer as abas originais ficam: é por elas que se troca de página.
procedure THyeTabBar.HideTabs(AHide: Boolean);
begin
  if Assigned(FPageControl) and (ComponentState * [csDesigning, csLoading] = [])
    and not (csDestroying in FPageControl.ComponentState) then
  begin
    LimitPages(AHide);
    if AHide then
      HookPages
    else
    begin
      UnhookPages;
      ColorPages(clDefault);
    end;
    FPageControl.ShowTabs := not AHide;   // refaz também o tamanho das páginas
    if AHide then
      ColorPages(GetRGBColorResolvingParent);
  end;
end;

{ Uma página mais baixa que os controles alTop dela, como ao minimizar, faz os alBottom trocarem de lugar
  sem parar, e a LCL desiste com "loop detected". Com o mínimo, a página para de encolher, e o que passa da
  área fica escondido. É o mínimo da interface: Constraints continua do programador. }
procedure THyeTabBar.LimitPages(ALimit: Boolean);
var
  I, MinWidth, MinHeight: Integer;
  Page: TTabSheet;
begin
  for I := 0 to FPageControl.PageCount - 1 do
  begin
    Page := FPageControl.Pages[I];
    MinWidth := 0;
    MinHeight := 0;
    if ALimit then
    begin
      MinWidth := Scale96ToFont(MIN_PAGE);
      MinHeight := MinWidth + TopHeight(Page);
    end;
    if (Page.Constraints.MinInterfaceHeight <> MinHeight) or (Page.Constraints.MinInterfaceWidth <> MinWidth) then
      Page.Constraints.SetInterfaceConstraints(MinWidth, MinHeight, 0, 0);
  end;
end;

procedure THyeTabBar.HookPages;
begin
  if not FPageControl.HandleAllocated or (FHooked = FPageControl.Handle) then
    Exit;
  FHooked := FPageControl.Handle;
  SetWindowSubclass(FHooked, @PagesProc, PtrUInt(Self), 0);
end;

procedure THyeTabBar.UnhookPages;
begin
  if FHooked <> 0 then
    RemoveWindowSubclass(FHooked, @PagesProc, PtrUInt(Self));
  FHooked := 0;
end;

{ As páginas ficam com o fundo da barra: o Windows as pintaria de quase branco. A que tem cor escolhida
  pelo programador fica com ela. }
procedure THyeTabBar.ColorPages(ABack: TColor);
var
  I: Integer;
  Page: TTabSheet;
begin
  for I := 0 to FPageControl.PageCount - 1 do
  begin
    Page := FPageControl.Pages[I];
    if (Page.Color = clDefault) or (Page.Color = FPageBack) then
      Page.Color := ABack;
    // Sem csOpaque, a LCL ignora Color e deixa o Windows pintar a página.
    if ABack = clDefault then
      Page.ControlStyle := Page.ControlStyle - [csOpaque]
    else
      Page.ControlStyle := Page.ControlStyle + [csOpaque];
  end;
  FPageBack := ABack;
end;

{ Trocar de página por código não dispara evento nenhum que a barra possa ouvir sem tomar o do
  programador. Por isso ela confere quando a aplicação fica ociosa. }
procedure THyeTabBar.CheckPages(Sender: TObject; var Done: Boolean);
begin
  if FPageControl = nil then
    Exit;
  // Janela criada, ou recriada, depois de ligar.
  if FPageControl.HandleAllocated and (FHooked <> FPageControl.Handle) then
  begin
    FPageControl.ShowTabs := True;
    HideTabs(True);
  end;
  LimitPages(True);   // o conteúdo das páginas pode ter mudado
  if (State = FShown) and (FPageBack = GetRGBColorResolvingParent) then
    Exit;
  ColorPages(GetRGBColorResolvingParent);
  Invalidate;
end;

function THyeTabBar.State: string;
var
  I: Integer;
begin
  Result := '';
  if FPageControl = nil then
    Exit;
  Result := IntToStr(FPageControl.ActivePageIndex) + #3 + IntToStr(GetRGBColorResolvingParent);
  for I := 0 to FPageControl.PageCount - 1 do
    if FPageControl.Pages[I].TabVisible then
      Result := Result + #1 + IntToStr(I) + #2 + FPageControl.Pages[I].Caption;
end;

// Sem marcar Handled: Color e Font, se tiverem cor do tema anterior, mudam como nos controles comuns.
procedure THyeTabBar.ThemeChanged(var Message: THyeThemeMessage);
begin
  if Assigned(FPageControl) and (ComponentState * [csDesigning, csLoading] = []) then
    ColorPages(GetRGBColorResolvingParent);
  Invalidate;
end;

{ A largura de cada aba; 0 para a que não aparece. O texto é sempre medido em negrito, para a aba não
  mudar de largura ao ser escolhida. Se não cabem, todas encolhem na mesma proporção. }
function THyeTabBar.TabWidths: TIntegerDynArray;
var
  I, Total: Integer;
begin
  Result := nil;
  if (FPageControl = nil) or not HandleAllocated then
    Exit;
  SetLength(Result, FPageControl.PageCount);
  Canvas.Font := Font;
  Canvas.Font.Style := Font.Style + [fsBold];
  Total := 0;
  for I := 0 to High(Result) do
  begin
    Result[I] := 0;
    if FPageControl.Pages[I].TabVisible then
      Result[I] := Canvas.TextWidth(FPageControl.Pages[I].Caption) + 2 * Scale96ToFont(TAB_PADDING);
    Inc(Total, Result[I]);
  end;
  if Total > ClientWidth then
    for I := 0 to High(Result) do
      Result[I] := Int64(Result[I]) * ClientWidth div Total;
end;

function THyeTabBar.TabRect(AIndex: Integer): TRect;
var
  Widths: TIntegerDynArray;
  I, X: Integer;
begin
  Result := Rect(0, 0, 0, 0);
  Widths := TabWidths;
  if (AIndex < 0) or (AIndex > High(Widths)) or (Widths[AIndex] = 0) then
    Exit;
  X := 0;
  for I := 0 to AIndex - 1 do
    Inc(X, Widths[I]);
  Result := Rect(X, 0, X + Widths[AIndex], ClientHeight);
end;

function THyeTabBar.PageAt(X, Y: Integer): Integer;
var
  Widths: TIntegerDynArray;
  Right: Integer;
begin
  Result := -1;
  if (X < 0) or (Y < 0) or (Y >= ClientHeight) then
    Exit;
  Widths := TabWidths;
  Right := 0;
  for Result := 0 to High(Widths) do
  begin
    Inc(Right, Widths[Result]);
    if X < Right then
      Exit;
  end;
  Result := -1;
end;

type
  // Só para alcançar CanChange.
  TOpenPageControl = class(TPageControl);

{ Como na aba original: OnChanging pode impedir, e OnChange vem depois. Trocar por código não os
  dispara, a não ser com nboDoChangeOnSetIndex. }
procedure THyeTabBar.SelectPage(AIndex: Integer);
var
  Pages: TPageControl;
begin
  Pages := FPageControl;
  if (Pages = nil) or (AIndex < 0) or (AIndex = Pages.ActivePageIndex) then
    Exit;
  if nboDoChangeOnSetIndex in Pages.Options then
  begin
    Invalidate;
    Pages.ActivePageIndex := AIndex;
    Exit;
  end;
  if not TOpenPageControl(Pages).CanChange or (Pages <> FPageControl) or (AIndex >= Pages.PageCount) then
    Exit;
  Invalidate;
  Pages.ActivePageIndex := AIndex;
  // Por último: o OnChange pode destruir a barra.
  if Assigned(Pages.OnChange) then
    Pages.OnChange(Pages);
end;

// O Paint cobre tudo.
procedure THyeTabBar.EraseBackground(DC: HDC);
begin
end;

procedure THyeTabBar.Paint;
var
  Theme: THyeThemeMessage;
  Hub: TComponent;
  Widths: TIntegerDynArray;
  Back, Active, Soft, Line, Highlight: TColor;
  Style: TTextStyle;
  I, X, Padding, Thickness: Integer;
  R: TRect;
begin
  Hub := QueryTheme(Theme);
  Back := GetRGBColorResolvingParent;
  if Assigned(Theme.Colors) then
  begin
    Active := Theme.Colors[THEME_BRAND];
    Soft := Theme.Colors[THEME_SOFT_TEXT];
    Line := Theme.Colors[THEME_BORDER];
    Highlight := Theme.Colors[THEME_HIGHLIGHT];
  end
  else
  begin
    Active := clWindowText;
    Soft := MixColor(Back, clWindowText, 65);
    Line := MixColor(Back, clWindowText, 20);
    Highlight := clHighlight;
  end;
  if not IsEnabled then
  begin
    Active := MixColor(Back, Active, 45);
    Soft := Active;
    Highlight := Active;
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Back;
  Canvas.FillRect(ClientRect);
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := Line;
  Canvas.Line(0, ClientHeight - 1, ClientWidth, ClientHeight - 1);
  FShown := State;

  Style := Default(TTextStyle);
  Style.Alignment := taCenter;
  Style.Layout := tlCenter;
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  Style.Clipping := True;
  Widths := TabWidths;
  Padding := Scale96ToFont(TAB_PADDING);
  Thickness := Scale96ToFont(LINE_HEIGHT);
  X := 0;
  for I := 0 to High(Widths) do
  begin
    if Widths[I] = 0 then
      Continue;
    R := Rect(X, 0, X + Widths[I], ClientHeight - Thickness);
    Inc(X, Widths[I]);
    Canvas.Font := Font;
    Canvas.Font.Color := Soft;
    if I = FPageControl.ActivePageIndex then
    begin
      Canvas.Font.Style := Font.Style + [fsBold];
      Canvas.Font.Color := Active;
    end
    else if (I = FHot) and IsEnabled then
      Canvas.Font.Color := Highlight;
    Canvas.Brush.Style := bsClear;
    Canvas.TextRect(Rect(R.Left + Padding div 4, R.Top, R.Right - Padding div 4, R.Bottom), R.Left, R.Top,
      FPageControl.Pages[I].Caption, Style);
    if I <> FPageControl.ActivePageIndex then
      Continue;
    InflateRect(R, -Padding * 3 div 4, 0);
    R := Rect(R.Left, ClientHeight - Thickness - 1, R.Right, ClientHeight);
    if Assigned(Theme.Colors) then
      DrawCard(Hub, Canvas, R, Thickness div 2, Highlight, clNone)
    else
    begin
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := Highlight;
      Canvas.FillRect(R);
    end;
    if Focused and FShowFocus then
    begin
      Canvas.Brush.Style := bsClear;
      Canvas.Pen.Color := Highlight;
      Canvas.Rectangle(Rect(X - Widths[I] + Padding div 4, Thickness, X - Padding div 4, ClientHeight - 2 * Thickness));
    end;
  end;
end;

procedure THyeTabBar.SetShowFocus(AValue: Boolean);
begin
  if FShowFocus = AValue then
    Exit;
  FShowFocus := AValue;
  Invalidate;
end;

procedure THyeTabBar.SetHot(AValue: Integer);
begin
  if FHot = AValue then
    Exit;
  FHot := AValue;
  if FHot >= 0 then
    Cursor := crHandPoint
  else
    Cursor := crDefault;
  Invalidate;
end;

procedure THyeTabBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  SetShowFocus(False);
  if Button = mbLeft then
    SelectPage(PageAt(X, Y));
end;

procedure THyeTabBar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  SetHot(PageAt(X, Y));
end;

procedure THyeTabBar.MouseLeave;
begin
  inherited MouseLeave;
  SetHot(-1);
end;

procedure THyeTabBar.KeyDown(var Key: Word; Shift: TShiftState);
var
  I, Step: Integer;
begin
  inherited KeyDown(Key, Shift);
  if (FPageControl = nil) or (Shift * [ssShift, ssCtrl, ssAlt] <> []) then
    Exit;
  Step := 1;
  case Key of
    VK_LEFT:
      begin
        Step := -1;
        I := FPageControl.ActivePageIndex - 1;
      end;
    VK_RIGHT: I := FPageControl.ActivePageIndex + 1;
    VK_HOME: I := 0;
    VK_END:
      begin
        Step := -1;
        I := FPageControl.PageCount - 1;
      end;
  else
    Exit;
  end;
  Key := 0;
  SetShowFocus(True);
  while (I >= 0) and (I < FPageControl.PageCount) and not FPageControl.Pages[I].TabVisible do
    Inc(I, Step);
  if (I >= 0) and (I < FPageControl.PageCount) then
    SelectPage(I);
end;

procedure THyeTabBar.DoEnter;
begin
  inherited DoEnter;
  FShowFocus := GetKeyState(VK_TAB) < 0;
  Invalidate;
end;

procedure THyeTabBar.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

end.
