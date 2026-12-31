unit HyeDraw;

{ Desenho com as bordas suaves sobre um TCanvas, para gráficos e controles próprios. Só Windows (GDI+).

    Draw := THyeDraw.Create(PaintBox1.Canvas);
    try
      Draw.Column(20, 100, 30, 14, clHighlight);
    finally
      Draw.Free;
    end;

  Crie, desenhe e libere dentro do mesmo OnPaint. As medidas são em pixels, com fração.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Windows, Graphics;

type

  { THyeDraw }

  THyeDraw = class
  private
    FGraphics: Pointer;
    procedure FillPath(APath: Pointer; AColor: TColor);
  public
    constructor Create(ACanvas: TCanvas);
    destructor Destroy; override;
    // Retângulo de cantos arredondados. ABorder = clNone: sem contorno.
    procedure Card(const ARect: TRect; ARadius: Single; AFill, ABorder: TColor);
    // Barra com as pontas arredondadas.
    procedure Bar(X, Y, AWidth, AHeight: Single; AColor: TColor);
    // Coluna de gráfico, de ABase até ATop, para cima ou para baixo. Só a ponta do valor é arredondada.
    procedure Column(X, ABase, ATop, AWidth: Single; AColor: TColor);
    procedure Line(X1, Y1, X2, Y2: Single; AColor: TColor; AThickness: Single = 1);
    procedure Polyline(const APoints: array of TPointF; AColor: TColor; AThickness: Single = 2);
    // O espaço entre a linha e ABase, em degradê que some perto da base.
    procedure Area(const APoints: array of TPointF; ABase: Single; AColor: TColor);
    // ARing: o anel em volta. clNone: sem anel.
    procedure Dot(X, Y, ARadius: Single; AColor: TColor; ARing: TColor = clNone);
  end;

implementation

const
  GDIP = 'gdiplus.dll';
  SMOOTHING_ANTIALIAS = 4;
  UNIT_PIXEL = 2;
  LINE_JOIN_ROUND = 2;
  CAP_ROUND = 2;
  RING_WIDTH = 2;
  AREA_ALPHA = 72;

type
  PPointF = ^TPointF;

  TGdipStartup = record
    Version: Cardinal;
    DebugCallback: Pointer;
    NoThread, NoCodecs: LongBool;
  end;

function GdiplusStartup(out AToken: ULONG_PTR; const AInput: TGdipStartup; AOutput: Pointer): Integer; stdcall; external GDIP;
procedure GdiplusShutdown(AToken: ULONG_PTR); stdcall; external GDIP;
function GdipCreateFromHDC(ADC: HDC; out AGraphics: Pointer): Integer; stdcall; external GDIP;
function GdipDeleteGraphics(AGraphics: Pointer): Integer; stdcall; external GDIP;
function GdipSetSmoothingMode(AGraphics: Pointer; AMode: Integer): Integer; stdcall; external GDIP;
function GdipCreatePath(AMode: Integer; out APath: Pointer): Integer; stdcall; external GDIP;
function GdipDeletePath(APath: Pointer): Integer; stdcall; external GDIP;
function GdipAddPathArc(APath: Pointer; X, Y, W, H, AStart, ASweep: Single): Integer; stdcall; external GDIP;
function GdipAddPathLine(APath: Pointer; X1, Y1, X2, Y2: Single): Integer; stdcall; external GDIP;
function GdipAddPathEllipse(APath: Pointer; X, Y, W, H: Single): Integer; stdcall; external GDIP;
function GdipClosePathFigure(APath: Pointer): Integer; stdcall; external GDIP;
function GdipCreateSolidFill(AColor: Cardinal; out ABrush: Pointer): Integer; stdcall; external GDIP;
function GdipCreateLineBrush(const AStart, AEnd: TPointF; AFrom, ATo: Cardinal; AWrap: Integer; out ABrush: Pointer): Integer; stdcall; external GDIP;
function GdipDeleteBrush(ABrush: Pointer): Integer; stdcall; external GDIP;
function GdipCreatePen1(AColor: Cardinal; AWidth: Single; AUnit: Integer; out APen: Pointer): Integer; stdcall; external GDIP;
function GdipSetPenLineJoin(APen: Pointer; AJoin: Integer): Integer; stdcall; external GDIP;
function GdipSetPenLineCap(APen: Pointer; AStart, AEnd, ADash: Integer): Integer; stdcall; external GDIP name 'GdipSetPenLineCap197819';
function GdipDeletePen(APen: Pointer): Integer; stdcall; external GDIP;
function GdipFillPath(AGraphics, ABrush, APath: Pointer): Integer; stdcall; external GDIP;
function GdipDrawPath(AGraphics, APen, APath: Pointer): Integer; stdcall; external GDIP;
function GdipDrawLine(AGraphics, APen: Pointer; X1, Y1, X2, Y2: Single): Integer; stdcall; external GDIP;
function GdipDrawLines(AGraphics, APen: Pointer; APoints: PPointF; ACount: Integer): Integer; stdcall; external GDIP;
function GdipFillPolygon(AGraphics, ABrush: Pointer; APoints: PPointF; ACount, AFillMode: Integer): Integer; stdcall; external GDIP;

var
  Token: ULONG_PTR = 0;

procedure StartGdip;
var
  Input: TGdipStartup;
begin
  if Token <> 0 then
    Exit;
  Input := Default(TGdipStartup);
  Input.Version := 1;
  if GdiplusStartup(Token, Input, nil) <> 0 then
    Token := 0;
end;

function PointF(X, Y: Single): TPointF;
begin
  Result.X := X;
  Result.Y := Y;
end;

function Argb(AColor: TColor; AAlpha: Byte = 255): Cardinal;
begin
  AColor := ColorToRGB(AColor);
  Result := (Cardinal(AAlpha) shl 24) or (Cardinal(Red(AColor)) shl 16) or (Cardinal(Green(AColor)) shl 8) or Blue(AColor);
end;

{ Sem GDI+ (falta de recursos do Windows), FGraphics fica nil, e as funções dela só devolvem erro: nada é
  desenhado. }
constructor THyeDraw.Create(ACanvas: TCanvas);
begin
  inherited Create;
  StartGdip;
  if (Token = 0) or (GdipCreateFromHDC(ACanvas.Handle, FGraphics) <> 0) then
    FGraphics := nil
  else
    GdipSetSmoothingMode(FGraphics, SMOOTHING_ANTIALIAS);
end;

destructor THyeDraw.Destroy;
begin
  if Assigned(FGraphics) then
    GdipDeleteGraphics(FGraphics);
  inherited Destroy;
end;

procedure THyeDraw.FillPath(APath: Pointer; AColor: TColor);
var
  Brush: Pointer;
begin
  GdipCreateSolidFill(Argb(AColor), Brush);
  GdipFillPath(FGraphics, Brush, APath);
  GdipDeleteBrush(Brush);
end;

// Os cantos, no sentido do relógio. Raio 0: canto reto.
function RoundPath(X, Y, W, H, ATopRadius, ABottomRadius: Single): Pointer;

  procedure Corner(CX, CY, R, AStart: Single);
  begin
    if R > 0 then
      GdipAddPathArc(Result, CX - R, CY - R, 2 * R, 2 * R, AStart, 90)
    else
      GdipAddPathLine(Result, CX, CY, CX, CY);
  end;

begin
  GdipCreatePath(0, Result);
  Corner(X + ATopRadius, Y + ATopRadius, ATopRadius, 180);
  Corner(X + W - ATopRadius, Y + ATopRadius, ATopRadius, 270);
  Corner(X + W - ABottomRadius, Y + H - ABottomRadius, ABottomRadius, 0);
  Corner(X + ABottomRadius, Y + H - ABottomRadius, ABottomRadius, 90);
  GdipClosePathFigure(Result);
end;

procedure THyeDraw.Card(const ARect: TRect; ARadius: Single; AFill, ABorder: TColor);
var
  Path, Pen: Pointer;
  W, H: Single;
begin
  W := ARect.Right - ARect.Left - 1;
  H := ARect.Bottom - ARect.Top - 1;
  if (FGraphics = nil) or (W <= 0) or (H <= 0) then
    Exit;
  ARadius := EnsureRange(ARadius, 0, Math.Min(W, H) / 2);
  Path := RoundPath(ARect.Left, ARect.Top, W, H, ARadius, ARadius);
  FillPath(Path, AFill);
  if ABorder <> clNone then
  begin
    GdipCreatePen1(Argb(ABorder), 1, UNIT_PIXEL, Pen);
    GdipDrawPath(FGraphics, Pen, Path);
    GdipDeletePen(Pen);
  end;
  GdipDeletePath(Path);
end;

procedure THyeDraw.Bar(X, Y, AWidth, AHeight: Single; AColor: TColor);
var
  Path: Pointer;
  Radius: Single;
begin
  if (FGraphics = nil) or (AWidth <= 0) or (AHeight <= 0) then
    Exit;
  Radius := Math.Min(AWidth, AHeight) / 2;
  Path := RoundPath(X, Y, AWidth, AHeight, Radius, Radius);
  FillPath(Path, AColor);
  GdipDeletePath(Path);
end;

procedure THyeDraw.Column(X, ABase, ATop, AWidth: Single; AColor: TColor);
var
  Path: Pointer;
  Radius, Height: Single;
begin
  Height := Abs(ABase - ATop);
  if (FGraphics = nil) or (AWidth <= 0) or (Height = 0) then
    Exit;
  Radius := Math.Min(Math.Min(AWidth / 2, Height), 4);
  if ATop < ABase then
    Path := RoundPath(X, ATop, AWidth, Height, Radius, 0)
  else
    Path := RoundPath(X, ABase, AWidth, Height, 0, Radius);
  FillPath(Path, AColor);
  GdipDeletePath(Path);
end;

procedure THyeDraw.Line(X1, Y1, X2, Y2: Single; AColor: TColor; AThickness: Single);
var
  Pen: Pointer;
begin
  if FGraphics = nil then
    Exit;
  GdipCreatePen1(Argb(AColor), AThickness, UNIT_PIXEL, Pen);
  GdipDrawLine(FGraphics, Pen, X1, Y1, X2, Y2);
  GdipDeletePen(Pen);
end;

procedure THyeDraw.Polyline(const APoints: array of TPointF; AColor: TColor; AThickness: Single);
var
  Pen: Pointer;
begin
  if (FGraphics = nil) or (Length(APoints) < 2) then
    Exit;
  GdipCreatePen1(Argb(AColor), AThickness, UNIT_PIXEL, Pen);
  GdipSetPenLineJoin(Pen, LINE_JOIN_ROUND);
  GdipSetPenLineCap(Pen, CAP_ROUND, CAP_ROUND, 0);
  GdipDrawLines(FGraphics, Pen, @APoints[0], Length(APoints));
  GdipDeletePen(Pen);
end;

procedure THyeDraw.Area(const APoints: array of TPointF; ABase: Single; AColor: TColor);
var
  Polygon: array of TPointF;
  Brush: Pointer;
  I: Integer;
  Peak, Slack: Single;
begin
  if (FGraphics = nil) or (Length(APoints) < 2) then
    Exit;
  Peak := ABase;
  SetLength(Polygon, Length(APoints) + 2);
  for I := 0 to High(APoints) do
  begin
    Polygon[I] := APoints[I];
    if Abs(APoints[I].Y - ABase) > Abs(Peak - ABase) then
      Peak := APoints[I].Y;
  end;
  if Abs(Peak - ABase) < 1 then
    Exit;
  Polygon[High(Polygon) - 1] := PointF(APoints[High(APoints)].X, ABase);
  Polygon[High(Polygon)] := PointF(APoints[0].X, ABase);
  // O degradê recomeça no fim dele: com um pixel a mais de cada lado, o recomeço fica fora da área.
  Slack := Sign(Peak - ABase);
  GdipCreateLineBrush(PointF(0, Peak + Slack), PointF(0, ABase - Slack), Argb(AColor, AREA_ALPHA), Argb(AColor, 0), 0, Brush);
  GdipFillPolygon(FGraphics, Brush, @Polygon[0], Length(Polygon), 0);
  GdipDeleteBrush(Brush);
end;

procedure THyeDraw.Dot(X, Y, ARadius: Single; AColor, ARing: TColor);

  procedure Disc(R: Single; AInk: TColor);
  var
    Path: Pointer;
  begin
    GdipCreatePath(0, Path);
    GdipAddPathEllipse(Path, X - R, Y - R, 2 * R, 2 * R);
    FillPath(Path, AInk);
    GdipDeletePath(Path);
  end;

begin
  if (FGraphics = nil) or (ARadius <= 0) then
    Exit;
  if ARing <> clNone then
    Disc(ARadius + RING_WIDTH, ARing);
  Disc(ARadius, AColor);
end;

finalization
  if Token <> 0 then
    GdiplusShutdown(Token);

end.
