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

const
  DEFAULT_VALUE_SCALE = 200;

type

  { O papel do cartão no tema. O nome é o de THyeThemeColor, da unit HyeTheme. }
  THyeCardRole = (crlAuto, crlBrand, crlHighlight, crlSoftText, crlCredit, crlDebit, crlNegative);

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
    FIconCode: Word;
    FThemeRole: THyeCardRole;
    FShowDetail: Boolean;
    FValueScale: Integer;
    procedure SetValueScale(const AValue: Integer);
    procedure SetShowDetail(const AValue: Boolean);
    procedure SetIconCode(const AValue: Word);
    procedure SetThemeRole(const AValue: THyeCardRole);
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
    procedure DrawGlyph(const ARect: TRect; AHeight: Integer; AColor: TColor);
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
    { False: o cartão fica só com título e valor, no meio da altura. Com True, a linha do detalhe ocupa
      espaço mesmo vazia, para alinhar cartões vizinhos. }
    property ShowDetail: Boolean read FShowDetail write SetShowDetail default True;
    { O tamanho da letra do valor, em porcentagem da letra do título. De 100 a 400. Se o valor não cabe na
      largura, diminui até a do título. }
    property ValueScale: Integer read FValueScale write SetValueScale default DEFAULT_VALUE_SCALE;
    // A faixa da esquerda. clNone: sem faixa.
    property AccentColor: TColor read FAccentColor write SetAccentColor default clHighlight;
    // A cor do valor. clDefault: a mesma do Font.
    property ValueColor: TColor read FValueColor write SetValueColor default clDefault;
    // O ícone, no canto direito.
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    { O ícone pelo código na fonte Segoe MDL2 Assets, do Windows 10 em diante ($E716 = pessoas). Sai na
      cor do cartão. 0: usa Images. }
    property IconCode: Word read FIconCode write SetIconCode default 0;
    { De qual cor do tema é o cartão; acompanha a troca. Só vale com um THyeTheme na aplicação.
      crlAuto: a da marca, ou AccentColor, se ela não estiver no padrão. }
    property ThemeRole: THyeCardRole read FThemeRole write SetThemeRole default crlAuto;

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

  // No tema.
  CARD_RADIUS = 6;
  BAR_INSET = 10;
  ICON_BOX = 38;
  ICON_MARGIN = 14;
  ICON_RADIUS = 8;
  GLYPH_SIZE = 18;
  ICON_FONT = 'Segoe MDL2 Assets';
  // Posições em THyeThemeColor.
  THEME_SURFACE = 2;
  THEME_BORDER = 3;
  THEME_TEXT = 4;
  THEME_SOFT_TEXT = 5;
  THEME_HIGHLIGHT = 13;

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
  FShowDetail := True;
  FValueScale := DEFAULT_VALUE_SCALE;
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
  Size := MulDiv(Base, FValueScale, 100);
  Canvas.Font.Height := -Size;
  while (Size > Base) and (Canvas.TextWidth(Shown) > AWidth) do
  begin
    Dec(Size);
    Canvas.Font.Height := -Size;
  end;
end;

// Glifo no meio de ARect. Sem ClearType, que põe franjas coloridas em ícone.
procedure THyeInfoCard.DrawGlyph(const ARect: TRect; AHeight: Integer; AColor: TColor);
var
  Glyph: string;
  Size: TSize;
begin
  Glyph := UTF8Encode(UnicodeString(WideChar(FIconCode)));
  Canvas.Font.Name := ICON_FONT;
  Canvas.Font.Height := -AHeight;
  Canvas.Font.Style := [];
  Canvas.Font.Quality := fqAntialiased;
  Canvas.Font.Color := AColor;
  Canvas.Brush.Style := bsClear;
  Size := Canvas.TextExtent(Glyph);
  Canvas.TextOut((ARect.Left + ARect.Right - Size.cx) div 2, (ARect.Top + ARect.Bottom - Size.cy) div 2, Glyph);
  Canvas.Font := Font;
end;

procedure THyeInfoCard.Paint;
const
  ROLE_INDEX: array[THyeCardRole] of Integer = (0, 0, 13, 5, 10, 11, 12);   // posições em THyeThemeColor
var
  Content, IconBox: TRect;
  Style: TTextStyle;
  Back, Ink, Soft, Line, Accent, Hot: TColor;
  TitleHeight, ValueHeight, Gap, Y, TitleRight, ValueRight, Size: Integer;
  Icon: TScaledImageListResolution;
  HasGlyph, HasIcon, Themed: Boolean;
  Theme: THyeThemeMessage;
  Hub: TComponent;

  procedure DrawLine(const AText: string; AHeight, ARight: Integer; AColor: TColor);
  begin
    Canvas.Font.Color := AColor;
    Canvas.TextRect(Rect(Content.Left, Y, ARight, Y + AHeight), Content.Left, Y, AText, Style);
  end;

  procedure DrawCard(const ARect: TRect; ARadius: Integer; AFill, ABorder: TColor);
  var
    Msg: THyeThemeCardMessage;
  begin
    Msg.Name := 'HyeThemeCard';
    Msg.Canvas := Canvas;
    Msg.Bounds := ARect;
    Msg.Radius := ARadius;
    Msg.Fill := AFill;
    Msg.Border := ABorder;
    Hub.DispatchStr(Msg);
  end;

begin
  Theme := Default(THyeThemeMessage);
  Theme.Name := 'HyeThemeColors';
  Hub := Application.FindComponent('HyeThemeHub');
  if Assigned(Hub) then
    Hub.DispatchStr(Theme);
  Themed := Assigned(Theme.Colors);

  Back := Color;
  Ink := Font.Color;
  Accent := FAccentColor;
  Hot := clHighlight;
  if Themed then
  begin
    if Back = clWindow then
      Back := Theme.Colors[THEME_SURFACE];
    if Ink = clDefault then
      Ink := Theme.Colors[THEME_TEXT];
    if (FThemeRole <> crlAuto) or (Accent = clHighlight) then
      Accent := Theme.Colors[ROLE_INDEX[FThemeRole]];
    Hot := Theme.Colors[THEME_HIGHLIGHT];
    Soft := Theme.Colors[THEME_SOFT_TEXT];
    Line := Theme.Colors[THEME_BORDER];
  end
  else
  begin
    if Ink = clDefault then
      Ink := clWindowText;
    Soft := MixColor(Back, Ink, 65);
    Line := MixColor(Back, clWindowText, 20);
  end;
  if not IsEnabled then
  begin
    Ink := MixColor(Back, Ink, 45);
    Soft := Ink;
    if Accent <> clNone then
      Accent := MixColor(Back, Accent, 45);
  end;
  if Clickable and (FHot or Focused) then
    Line := Hot;

  HasGlyph := FIconCode <> 0;
  HasIcon := not HasGlyph and Assigned(FImages) and (FImageIndex >= 0) and (FImageIndex < FImages.Count);
  Gap := Scale96ToFont(LINE_GAP);
  Content := ClientRect;
  InflateRect(Content, -Scale96ToFont(MARGIN), -1);
  if FAccentColor <> clNone then
    Inc(Content.Left, Scale96ToFont(ACCENT_WIDTH));

  // Fundo, contorno e faixa.
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := Line;
  IconBox := Rect(0, 0, 0, 0);
  if Themed then
  begin
    // Fora dos cantos, o que está atrás.
    Canvas.Brush.Color := clBtnFace;
    if Assigned(Parent) then
      Canvas.Brush.Color := Parent.GetRGBColorResolvingParent;
    Canvas.FillRect(ClientRect);
    DrawCard(ClientRect, Scale96ToFont(CARD_RADIUS), Back, Line);
    if Focused and Clickable then   // com o foco, contorno duplo
      DrawCard(Rect(1, 1, ClientWidth - 1, ClientHeight - 1), Scale96ToFont(CARD_RADIUS) - 1, Back, Line);
    if HasGlyph then
    begin
      Size := Min(Scale96ToFont(ICON_BOX), Max(0, ClientHeight - 2 * Gap));
      Y := Min(Scale96ToFont(ICON_MARGIN), (ClientHeight - Size) div 2);
      IconBox := Bounds(ClientWidth - Scale96ToFont(ICON_MARGIN) - Size, Y, Size, Size);
      if Accent = clNone then
        Accent := Soft;
      DrawCard(IconBox, Scale96ToFont(ICON_RADIUS), MixColor(clWhite, Accent, 12), clNone);
    end
    else if Accent <> clNone then
    begin
      Size := Min(Scale96ToFont(BAR_INSET), ClientHeight div 4);
      DrawCard(Rect(0, Size, Scale96ToFont(ACCENT_WIDTH) + 1, ClientHeight - Size + 1), Scale96ToFont(ACCENT_WIDTH) div 2,
        Accent, clNone);
    end;
  end
  else
  begin
    Canvas.Brush.Color := Back;
    Canvas.Rectangle(ClientRect);
    if Accent <> clNone then
    begin
      Canvas.Brush.Color := Accent;
      Canvas.FillRect(0, 0, Scale96ToFont(ACCENT_WIDTH), ClientHeight);
    end;
  end;

  { As alturas não dependem do conteúdo, nem do detalhe vazio: assim, os títulos de cartões vizinhos
    ficam alinhados. }
  Canvas.Font := Font;
  TitleHeight := Canvas.TextHeight('Áj');
  SelectValueFont(MaxInt);
  ValueHeight := Canvas.TextHeight('Áj');
  Y := TitleHeight + Gap + ValueHeight;
  if FShowDetail then
    Inc(Y, Gap + TitleHeight);
  Y := Max(1, (ClientHeight - Y) div 2);

  Style := Default(TTextStyle);
  Style.SingleLine := True;
  Style.EndEllipsis := True;
  Style.Clipping := True;
  Style.Layout := tlCenter;   // o valor que diminuiu fica no meio da linha
  Canvas.Brush.Style := bsClear;

  // O ícone fica na altura do título, que termina antes dele. No quadrado do tema, o valor também.
  Canvas.Font := Font;
  TitleRight := Content.Right;
  ValueRight := Content.Right;
  if HasIcon then
  begin
    Icon := FImages.ResolutionForPPI[0, Font.PixelsPerInch, GetCanvasScaleFactor];
    Icon.Draw(Canvas, Content.Right - Icon.Width, Y, FImageIndex, IsEnabled);
    TitleRight := Content.Right - Icon.Width - Gap;
  end
  else if HasGlyph and Themed then
  begin
    DrawGlyph(IconBox, Min(Scale96ToFont(GLYPH_SIZE), IconBox.Width), Accent);
    TitleRight := IconBox.Left - Gap;
    ValueRight := TitleRight;
  end
  else if HasGlyph then
  begin
    Size := Scale96ToFont(GLYPH_SIZE);
    if Accent = clNone then
      Accent := Soft;
    DrawGlyph(Bounds(Content.Right - Size, Y, Size, TitleHeight), Size, Accent);
    TitleRight := Content.Right - Size - Gap;
  end;
  DrawLine(Caption, TitleHeight, TitleRight, Soft);
  Inc(Y, TitleHeight + Gap);

  SelectValueFont(ValueRight - Content.Left);
  if FValue = '' then
    DrawLine(NO_VALUE, ValueHeight, ValueRight, Soft)
  else if (FValueColor = clDefault) or not IsEnabled then
    DrawLine(FValue, ValueHeight, ValueRight, Ink)
  else
    DrawLine(FValue, ValueHeight, ValueRight, FValueColor);
  Inc(Y, ValueHeight + Gap);

  Canvas.Font := Font;
  if FShowDetail and (FDetail <> '') then
  begin
    if HasGlyph and Themed and (Y < IconBox.Bottom) then
      DrawLine(FDetail, TitleHeight, ValueRight, Soft)
    else
      DrawLine(FDetail, TitleHeight, Content.Right, Soft);
  end;

  // Com o foco, contorno duplo.
  if Focused and Clickable and not Themed then
  begin
    Content := ClientRect;
    InflateRect(Content, -1, -1);
    Canvas.Rectangle(Content);
  end;
end;

{ As cores do tema são lidas ao pintar. ValueColor e AccentColor com uma cor do tema anterior passam
  para a equivalente do novo. }
procedure THyeInfoCard.ThemeChanged(var Message: THyeThemeMessage);

  function NewColor(AColor: TColor): TColor;
  var
    I: Integer;
  begin
    for I := 0 to Message.Count - 1 do
      if Message.OldColors[I] = AColor then
        Exit(Message.Colors[I]);
    Result := AColor;
  end;

begin
  Message.Handled := True;
  if Assigned(Message.Colors) and Assigned(Message.OldColors) then
  begin
    FValueColor := NewColor(FValueColor);
    FAccentColor := NewColor(FAccentColor);
  end;
  Invalidate;
end;

{ ---------------------------------------------------------------- Propriedades }

procedure THyeInfoCard.SetShowDetail(const AValue: Boolean);
begin
  if FShowDetail = AValue then
    Exit;
  FShowDetail := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetValueScale(const AValue: Integer);
begin
  if FValueScale = EnsureRange(AValue, 100, 400) then
    Exit;
  FValueScale := EnsureRange(AValue, 100, 400);
  Invalidate;
end;

procedure THyeInfoCard.SetIconCode(const AValue: Word);
begin
  if FIconCode = AValue then
    Exit;
  FIconCode := AValue;
  Invalidate;
end;

procedure THyeInfoCard.SetThemeRole(const AValue: THyeCardRole);
begin
  if FThemeRole = AValue then
    Exit;
  FThemeRole := AValue;
  Invalidate;
end;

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
