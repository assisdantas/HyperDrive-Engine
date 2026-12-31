unit HyeSectionPanel;

{ THyeSectionPanel: painel com título, para separar as partes de uma tela.

    pnlFiltros.Caption := 'Filtros';

  Faz o papel do TGroupBox: os controles alinhados dentro dele ficam abaixo do título e com uma folga
  nas bordas. Sem título, só a folga.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, Controls, ExtCtrls, Graphics, Forms;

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

  { THyeSectionPanel }

  THyeSectionPanel = class(TCustomPanel)
  private
    FThemeBack: TColor;     // o que o tema pôs em Color; clNone: nada
    FAccentColor: TColor;
    procedure SetAccentColor(const AValue: TColor);
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  protected
    class function GetControlClassDefaultSize: TSize; override;
    procedure AdjustClientRect(var ARect: TRect); override;
    procedure TextChanged; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure EraseBackground(DC: HDC); override;
  published
    { O filete da esquerda. clNone: sem filete. Uma cor do tema passa para a equivalente a cada troca. }
    property AccentColor: TColor read FAccentColor write SetAccentColor default clNone;
    property Align;
    property Anchors;
    property AutoSize;
    property BorderSpacing;
    // O título. Vazio, o painel fica sem a faixa de cima.
    property Caption;
    property ChildSizing;
    property Color default clWindow;
    property Constraints;
    property Enabled;
    // Com Color no padrão, o título sai em negrito, na cor da marca se há tema.
    property Font;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property Visible;
    property OnClick;
    property OnResize;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyesectionpanel_icons.res}

const
  // Medidas a 96 DPI.
  TITLE_HEIGHT = 34;
  TITLE_MARGIN = 12;
  INSET = 8;
  CARD_RADIUS = 6;
  ACCENT_WIDTH = 4;
  ACCENT_INSET = 10;
  // Posições em THyeThemeColor.
  THEME_BRAND = 0;
  THEME_SURFACE = 2;
  THEME_BORDER = 3;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeSectionPanel]);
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

constructor THyeSectionPanel.Create(AOwner: TComponent);
var
  Theme: THyeThemeMessage;
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  Color := clWindow;
  DoubleBuffered := True;
  with GetControlClassDefaultSize do
    SetInitialBounds(0, 0, CX, CY);
  FThemeBack := clNone;
  FAccentColor := clNone;
  QueryTheme(Theme);
  if Assigned(Theme.Colors) then
    ThemeChanged(Theme);
end;

class function THyeSectionPanel.GetControlClassDefaultSize: TSize;
begin
  Result.CX := 240;
  Result.CY := 140;
end;

{ O fundo fica em Color, e não só no desenho, para os rótulos de dentro o herdarem. Color fora do padrão
  é do programador e fica. }
procedure THyeSectionPanel.ThemeChanged(var Message: THyeThemeMessage);
var
  I: Integer;
begin
  Message.Handled := True;
  if (FAccentColor <> clNone) and Assigned(Message.Colors) and Assigned(Message.OldColors) then
    for I := 0 to Message.Count - 1 do
      if Message.OldColors[I] = FAccentColor then
      begin
        FAccentColor := Message.Colors[I];
        Break;
      end;
  if (Color = clWindow) or ((FThemeBack <> clNone) and (Color = FThemeBack)) then
  begin
    FThemeBack := clNone;
    if Assigned(Message.Colors) then
    begin
      FThemeBack := Message.Colors[THEME_SURFACE];
      Color := FThemeBack;
    end
    else
      Color := clWindow;
  end
  else
    FThemeBack := clNone;
  Invalidate;
end;

procedure THyeSectionPanel.SetAccentColor(const AValue: TColor);
begin
  if FAccentColor = AValue then
    Exit;
  FAccentColor := AValue;
  Invalidate;
end;

procedure THyeSectionPanel.AdjustClientRect(var ARect: TRect);
begin
  inherited AdjustClientRect(ARect);
  InflateRect(ARect, -Scale96ToFont(INSET), -Scale96ToFont(INSET));
  if Caption <> '' then
    Inc(ARect.Top, Scale96ToFont(TITLE_HEIGHT - INSET));
end;

procedure THyeSectionPanel.TextChanged;
begin
  inherited TextChanged;
  AdjustSize;   // o título pode ter aparecido ou sumido
  Invalidate;
end;

// O Paint cobre tudo.
procedure THyeSectionPanel.EraseBackground(DC: HDC);
begin
end;

procedure THyeSectionPanel.Paint;
var
  Theme: THyeThemeMessage;
  Hub: TComponent;
  Style: TTextStyle;
  R: TRect;
  Ink: TColor;
begin
  Hub := QueryTheme(Theme);
  Ink := clWindowText;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  if Assigned(Theme.Colors) then
  begin
    Ink := Theme.Colors[THEME_BRAND];
    // Fora dos cantos, o que está atrás.
    Canvas.Brush.Color := clBtnFace;
    if Assigned(Parent) then
      Canvas.Brush.Color := Parent.GetRGBColorResolvingParent;
    Canvas.FillRect(ClientRect);
    DrawCard(Hub, Canvas, ClientRect, Scale96ToFont(CARD_RADIUS), Color, Theme.Colors[THEME_BORDER]);
  end
  else
  begin
    Canvas.Brush.Color := Color;
    Canvas.Pen.Color := MixColor(Color, clWindowText, 20);
    Canvas.Rectangle(ClientRect);
  end;
  if FAccentColor <> clNone then
  begin
    R := Rect(0, 0, Scale96ToFont(ACCENT_WIDTH), ClientHeight);
    // Com os cantos arredondados, o filete não chega a eles.
    if Assigned(Theme.Colors) then
      InflateRect(R, 0, -Scale96ToFont(ACCENT_INSET));
    if R.Bottom > R.Top then
      if Assigned(Theme.Colors) then
        DrawCard(Hub, Canvas, Rect(R.Left, R.Top, R.Right + 1, R.Bottom + 1), Scale96ToFont(ACCENT_WIDTH) div 2, FAccentColor, clNone)
      else
      begin
        Canvas.Brush.Color := FAccentColor;
        Canvas.FillRect(R);
      end;
  end;
  if Caption = '' then
    Exit;

  Canvas.Font := Font;
  Canvas.Font.Style := Font.Style + [fsBold];
  if Font.Color = clDefault then
    Canvas.Font.Color := Ink;
  if not IsEnabled then
    Canvas.Font.Color := MixColor(Color, Canvas.Font.Color, 45);
  Canvas.Brush.Style := bsClear;
  Style := Default(TTextStyle);
  Style.Layout := tlCenter;
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  Style.Clipping := True;
  R := Rect(Scale96ToFont(TITLE_MARGIN), Scale96ToFont(2), ClientWidth - Scale96ToFont(TITLE_MARGIN), Scale96ToFont(TITLE_HEIGHT));
  Canvas.TextRect(R, R.Left, R.Top, Caption, Style);
end;

end.
