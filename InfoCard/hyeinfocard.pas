unit HyeInfoCard;

{ THyeInfoCard: cartão com título, valor em destaque e detalhe, para painéis e resumos.

    HyeInfoCard1.Value := 'R$ ' + FormatCurr('#,##0.00', Saldo);
    HyeInfoCard1.Detail := Format('%d contas', [Contas]);
    if Saldo < 0 then
      HyeInfoCard1.ValueColor := clRed
    else
      HyeInfoCard1.ValueColor := clDefault;

  O título é o Caption. Com OnClick, o cartão inteiro vira um botão: mostra a mão, entra na ordem
  do Tab e responde a Enter e Espaço.

  Valor que não cabe diminui de letra antes de ser cortado. Sem valor, aparece um traço.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, LCLType, LMessages, Controls, Graphics, ImgList, Forms;

type

  { THyeInfoCard }

  THyeInfoCard = class(TCustomControl)
  private
    FValue: string;
    FDetail: TTranslateString;
    FAccentColor: TColor;
    FValueColor: TColor;
    FImages: TCustomImageList;
    FImageIndex: TImageIndex;
    FImagesLink: TChangeLink;
    FHot: Boolean;
    procedure SetValue(const AValue: string);
    procedure SetDetail(const AValue: TTranslateString);
    procedure SetAccentColor(const AValue: TColor);
    procedure SetValueColor(const AValue: TColor);
    procedure SetImages(const AValue: TCustomImageList);
    procedure SetImageIndex(const AValue: TImageIndex);
    procedure ImagesChanged(Sender: TObject);
    function GetClickable: Boolean;
    procedure CMColorChanged(var Message: TLMessage); message CM_COLORCHANGED;
  protected
    class function GetControlClassDefaultSize: TSize; override;
    function GetCursor: TCursor; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
    procedure FontChanged(Sender: TObject); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Paint; override;
    procedure TextChanged; override;
    // Deixa em Canvas.Font a letra do valor, no tamanho que couber em AWidth.
    procedure SelectValueFont(AWidth: Integer);
    property Clickable: Boolean read GetClickable;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function CanFocus: Boolean; override;
    function CanSetFocus: Boolean; override;
    procedure EraseBackground(DC: HDC); override;
  published
    // O título.
    property Caption;
    // O texto em destaque, já formatado. Vazio: aparece um traço.
    property Value: string read FValue write SetValue;
    // A linha de baixo.
    property Detail: TTranslateString read FDetail write SetDetail;
    // A faixa da esquerda. clNone: sem faixa.
    property AccentColor: TColor read FAccentColor write SetAccentColor default clHighlight;
    // A cor do valor. clDefault: a mesma do Font.
    property ValueColor: TColor read FValueColor write SetValueColor default clDefault;
    // O ícone, no canto direito.
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;

    property Align;
    property Anchors;
    property BorderSpacing;
    property Color default clWindow;
    property Constraints;
    property Enabled;
    property Font;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property OnClick;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyeinfocard_icons.res}

const
  // Medidas a 96 DPI.
  MARGIN = 12;
  ACCENT_WIDTH = 4;
  LINE_GAP = 4;

  VALUE_SCALE = 2;      // o valor tem o dobro da letra do título
  NO_VALUE = '—';

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeInfoCard]);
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

constructor THyeInfoCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque] - [csAcceptsControls];
  FAccentColor := clHighlight;
  FValueColor := clDefault;
  FImageIndex := -1;
  FImagesLink := TChangeLink.Create;
  FImagesLink.OnChange := @ImagesChanged;
  Color := clWindow;
  TabStop := True;
  DoubleBuffered := True;
  with GetControlClassDefaultSize do
    SetInitialBounds(0, 0, cx, cy);
end;

destructor THyeInfoCard.Destroy;
begin
  Images := nil;
  FreeAndNil(FImagesLink);
  inherited Destroy;
end;

class function THyeInfoCard.GetControlClassDefaultSize: TSize;
begin
  Result.cx := 220;
  Result.cy := 88;
end;

// Paint cobre tudo: apagar antes só faria piscar.
procedure THyeInfoCard.EraseBackground(DC: HDC);
begin
end;

{ ---------------------------------------------------------------- Clique }

function THyeInfoCard.GetClickable: Boolean;
begin
  Result := Assigned(OnClick) and IsEnabled and not (csDesigning in ComponentState);
end;

function THyeInfoCard.GetCursor: TCursor;
begin
  Result := inherited GetCursor;
  if (Result = crDefault) and Clickable then
    Result := crHandPoint;
end;

// Sem OnClick, é como um rótulo: não recebe o foco, e o Tab passa direto.
function THyeInfoCard.CanFocus: Boolean;
begin
  Result := (Clickable or (csDesigning in ComponentState)) and inherited CanFocus;
end;

// Na LCL, CanSetFocus não consulta o CanFocus do próprio controle.
function THyeInfoCard.CanSetFocus: Boolean;
begin
  Result := CanFocus and inherited CanSetFocus;
end;

procedure THyeInfoCard.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and TabStop and CanSetFocus then
    SetFocus;
end;

procedure THyeInfoCard.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (Shift = []) and Clickable and ((Key = VK_RETURN) or (Key = VK_SPACE)) then
  begin
    Key := 0;   // o Enter não aciona o botão Default do form
    Click;
  end;
end;

procedure THyeInfoCard.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure THyeInfoCard.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

procedure THyeInfoCard.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure THyeInfoCard.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ ---------------------------------------------------------------- Pintura }

procedure THyeInfoCard.SelectValueFont(AWidth: Integer);
var
  Shown: string;
  Base, Size: Integer;
begin
  Shown := FValue;
  if Shown = '' then
    Shown := NO_VALUE;
  // Font.Height pode ser 0, que é a letra padrão do sistema: vale a altura de verdade.
  Base := Abs(GetFontData(Font.Reference.Handle).Height);
  Canvas.Font := Font;
  Canvas.Font.Style := Canvas.Font.Style + [fsBold];
  Size := Base * VALUE_SCALE;
  Canvas.Font.Height := -Size;
  while (Size > Base) and (Canvas.TextWidth(Shown) > AWidth) do
  begin
    Dec(Size);
    Canvas.Font.Height := -Size;
  end;
end;

procedure THyeInfoCard.Paint;
var
  Content: TRect;
  Style: TTextStyle;
  Ink, Soft, Line: TColor;
  TitleHeight, ValueHeight, Gap, Y: Integer;
  Icon: TScaledImageListResolution;
  HasIcon: Boolean;

  procedure DrawLine(const AText: string; AHeight, ARight: Integer; AColor: TColor);
  begin
    Canvas.Font.Color := AColor;
    Canvas.TextRect(Rect(Content.Left, Y, ARight, Y + AHeight), Content.Left, Y, AText, Style);
  end;

begin
  Ink := Font.Color;
  if Ink = clDefault then
    Ink := clWindowText;
  Soft := MixColor(Color, Ink, 65);
  if not IsEnabled then
  begin
    Ink := MixColor(Color, Ink, 45);
    Soft := Ink;
  end;

  // Fundo, contorno e faixa.
  Line := MixColor(Color, clWindowText, 20);
  if Clickable and (FHot or Focused) then
    Line := clHighlight;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := Line;
  Canvas.Rectangle(ClientRect);
  Content := ClientRect;
  InflateRect(Content, -Scale96ToFont(MARGIN), -1);
  if FAccentColor <> clNone then
  begin
    Canvas.Brush.Color := FAccentColor;
    if not IsEnabled then
      Canvas.Brush.Color := MixColor(Color, FAccentColor, 45);
    Canvas.FillRect(0, 0, Scale96ToFont(ACCENT_WIDTH), ClientHeight);
    Inc(Content.Left, Scale96ToFont(ACCENT_WIDTH));
  end;

  { As alturas não dependem do conteúdo, nem do detalhe vazio: assim, os títulos de cartões vizinhos
    ficam alinhados. }
  Gap := Scale96ToFont(LINE_GAP);
  Canvas.Font := Font;
  TitleHeight := Canvas.TextHeight('Áj');
  HasIcon := Assigned(FImages) and (FImageIndex >= 0) and (FImageIndex < FImages.Count);
  if HasIcon then
    Icon := FImages.ResolutionForPPI[0, Font.PixelsPerInch, GetCanvasScaleFactor];

  SelectValueFont(MaxInt);
  ValueHeight := Canvas.TextHeight('Áj');
  Y := Max(1, (ClientHeight - 2 * (TitleHeight + Gap) - ValueHeight) div 2);

  Style := Default(TTextStyle);
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  Style.Clipping := True;
  Style.Layout := tlCenter;   // o valor que diminuiu fica no meio da linha
  Canvas.Brush.Style := bsClear;

  // O ícone fica na altura do título, que termina antes dele.
  Canvas.Font := Font;
  if HasIcon then
  begin
    Icon.Draw(Canvas, Content.Right - Icon.Width, Y, FImageIndex, IsEnabled);
    DrawLine(Caption, TitleHeight, Content.Right - Icon.Width - Gap, Soft);
  end
  else
    DrawLine(Caption, TitleHeight, Content.Right, Soft);
  Inc(Y, TitleHeight + Gap);

  SelectValueFont(Content.Width);
  if FValue = '' then
    DrawLine(NO_VALUE, ValueHeight, Content.Right, Soft)
  else if (FValueColor = clDefault) or not IsEnabled then
    DrawLine(FValue, ValueHeight, Content.Right, Ink)
  else
    DrawLine(FValue, ValueHeight, Content.Right, FValueColor);
  Inc(Y, ValueHeight + Gap);

  Canvas.Font := Font;
  if FDetail <> '' then
    DrawLine(FDetail, TitleHeight, Content.Right, Soft);

  // Com o foco, contorno duplo.
  if Focused and Clickable then
  begin
    Content := ClientRect;
    InflateRect(Content, -1, -1);
    Canvas.Rectangle(Content);
  end;
end;

{ ---------------------------------------------------------------- Propriedades }

procedure THyeInfoCard.SetValue(const AValue: string);
begin
  if FValue = AValue then
    Exit;
  FValue := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetDetail(const AValue: TTranslateString);
begin
  if FDetail = AValue then
    Exit;
  FDetail := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetAccentColor(const AValue: TColor);
begin
  if FAccentColor = AValue then
    Exit;
  FAccentColor := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetValueColor(const AValue: TColor);
begin
  if FValueColor = AValue then
    Exit;
  FValueColor := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetImages(const AValue: TCustomImageList);
begin
  if FImages = AValue then
    Exit;
  if Assigned(FImages) then
  begin
    FImages.UnRegisterChanges(FImagesLink);
    FImages.RemoveFreeNotification(Self);
  end;
  FImages := AValue;
  if Assigned(FImages) then
  begin
    FImages.RegisterChanges(FImagesLink);
    FImages.FreeNotification(Self);
  end;
  Invalidate;
end;

procedure THyeInfoCard.SetImageIndex(const AValue: TImageIndex);
begin
  if FImageIndex = AValue then
    Exit;
  FImageIndex := AValue;
  Invalidate;
end;

procedure THyeInfoCard.ImagesChanged(Sender: TObject);
begin
  Invalidate;
end;

procedure THyeInfoCard.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then
    Images := nil;
end;

procedure THyeInfoCard.TextChanged;
begin
  inherited TextChanged;
  Invalidate;
end;

procedure THyeInfoCard.FontChanged(Sender: TObject);
begin
  inherited FontChanged(Sender);
  Invalidate;
end;

procedure THyeInfoCard.EnabledChanged;
begin
  inherited EnabledChanged;
  Invalidate;
end;

procedure THyeInfoCard.CMColorChanged(var Message: TLMessage);
begin
  inherited;
  Invalidate;
end;

end.
