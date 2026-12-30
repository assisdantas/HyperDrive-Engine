unit HyeNotification;

{ THyeNotification: avisos curtos no canto do form, que somem sozinhos.

    HyeNotification1.Show('Pedido gravado.', nkSuccess);

  Para o que o usuário só precisa saber. O que ele precisa decidir continua sendo MessageDlg: o
  aviso não para o código, não tira o foco do campo e pode sumir sem ser lido.

  O aviso é um controle dentro do form, embaixo e à direita, e não outra janela. Vários ao mesmo
  tempo ficam empilhados. O de erro não some sozinho.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, LazUTF8, LCLType, LCLIntf, Controls, Graphics, ExtCtrls, Forms;

type
  THyeNotificationKind = (nkInfo, nkSuccess, nkWarning, nkError);

  { THyeNotification }

  THyeNotification = class(TComponent)
  private
    FNotices: TFPList;      // TNotice, do mais antigo para o mais novo
    FDuration: Integer;
    procedure SetDuration(const AValue: Integer);
    function GetCount: Integer;
    function FindForm: TCustomForm;
    procedure CloseNotice(ANotice: TObject);
    procedure Arrange;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Mostra o aviso e volta na hora. O mesmo texto já na tela não se repete: o tempo dele recomeça.
      Só na thread principal. }
    procedure Show(const AText: string; AKind: THyeNotificationKind = nkInfo);
    // Fecha todos.
    procedure Clear;
    // Quantos estão na tela.
    property Count: Integer read GetCount;
  published
    { Tempo na tela, em milésimos de segundo. Texto comprido fica mais, para dar tempo de ler.
      0: só fecha no clique. O de erro nunca fecha sozinho. }
    property Duration: Integer read FDuration write SetDuration default 4000;
  end;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyenotification_icons.res}

resourcestring
  rsSemForm = '%s: não há form para mostrar o aviso.';

const
  // Medidas a 96 DPI.
  NOTICE_WIDTH = 320;
  MIN_HEIGHT = 44;
  MARGIN = 12;
  SPACING = 8;
  ACCENT_WIDTH = 4;
  ICON_SIZE = 18;
  CLOSE_SIZE = 8;

  READING_TIME = 60;    // milissegundos por letra
  HOVER_RETRY = 1000;   // com o mouse em cima, o aviso espera

  KIND_COLORS: array[THyeNotificationKind] of TColor = ($00C06A1E, $00428A2E, $000A8CD9, $002B2BC6);

type

  { TNotice: um aviso na tela. }

  TNotice = class(TCustomControl)
  private
    FNotifier: THyeNotification;
    FKind: THyeNotificationKind;
    FMessage: string;
    FTimer: TTimer;
    FHot: Boolean;
    procedure TimerTimer(Sender: TObject);
    procedure Restart(ADuration: Integer);
    function TextRectFor(AWidth, AHeight: Integer): TRect;
    procedure FitTo(AForm: TCustomForm);
  protected
    procedure Click; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    function CanFocus: Boolean; override;
    procedure EraseBackground(DC: HDC); override;
  end;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeNotification]);
end;

{ TNotice }

constructor TNotice.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FNotifier := AOwner as THyeNotification;
  ControlStyle := ControlStyle + [csOpaque] - [csAcceptsControls, csSetCaption];
  Color := clWindow;
  TabStop := False;
  DoubleBuffered := True;
  Cursor := crHandPoint;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.OnTimer := @TimerTimer;
end;

function TNotice.CanFocus: Boolean;
begin
  Result := False;
end;

procedure TNotice.EraseBackground(DC: HDC);
begin
end;

procedure TNotice.Restart(ADuration: Integer);
begin
  FTimer.Enabled := False;
  if (ADuration = 0) or (FKind = nkError) then
    Exit;
  FTimer.Interval := Max(ADuration, UTF8Length(FMessage) * READING_TIME);
  FTimer.Enabled := True;
end;

procedure TNotice.TimerTimer(Sender: TObject);
begin
  if FHot then
    FTimer.Interval := HOVER_RETRY
  else
    FNotifier.CloseNotice(Self);
end;

procedure TNotice.Click;
begin
  inherited Click;
  FNotifier.CloseNotice(Self);
end;

procedure TNotice.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TNotice.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  Invalidate;
end;

function TNotice.TextRectFor(AWidth, AHeight: Integer): TRect;
begin
  Result := Rect(Scale96ToFont(ACCENT_WIDTH + MARGIN + ICON_SIZE + MARGIN), Scale96ToFont(MARGIN),
    AWidth - Scale96ToFont(MARGIN + CLOSE_SIZE + MARGIN), AHeight - Scale96ToFont(MARGIN));
end;

// Largura e altura para o texto, sem passar de metade do form.
procedure TNotice.FitTo(AForm: TCustomForm);
var
  R: TRect;
  NewWidth, NewHeight, Edge: Integer;
begin
  Edge := 2 * Scale96ToFont(MARGIN);
  NewWidth := Max(Min(Scale96ToFont(NOTICE_WIDTH), AForm.ClientWidth - Edge), Scale96ToFont(MIN_HEIGHT));
  R := TextRectFor(NewWidth, 0);
  R := Rect(0, 0, Max(R.Width, 1), 0);
  Canvas.Font := Font;
  DrawText(Canvas.Handle, PChar(FMessage), Length(FMessage), R, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
  NewHeight := Max(R.Bottom + Edge, Scale96ToFont(MIN_HEIGHT));
  NewHeight := Min(NewHeight, Max(AForm.ClientHeight div 2, Scale96ToFont(MIN_HEIGHT)));
  SetBounds(Left, Top, NewWidth, NewHeight);
end;

procedure TNotice.Paint;
const
  SYMBOLS: array[THyeNotificationKind] of string = ('i', '', '!', '!');
var
  R, Measure: TRect;
  X, Y, Size: Integer;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := KIND_COLORS[FKind];
  Canvas.Rectangle(ClientRect);
  Canvas.Brush.Color := KIND_COLORS[FKind];
  Canvas.FillRect(0, 0, Scale96ToFont(ACCENT_WIDTH), ClientHeight);

  // O símbolo, além da cor: nem todos distinguem verde de vermelho.
  Size := Scale96ToFont(ICON_SIZE);
  X := Scale96ToFont(ACCENT_WIDTH + MARGIN);
  Y := (ClientHeight - Size) div 2;
  Canvas.Ellipse(X, Y, X + Size, Y + Size);
  if FKind = nkSuccess then
  begin
    Canvas.Pen.Color := clWhite;
    Canvas.Pen.Width := Max(2, Scale96ToFont(2));
    Canvas.Polyline([Point(X + Size * 5 div 18, Y + Size * 9 div 18), Point(X + Size * 8 div 18, Y + Size * 12 div 18),
      Point(X + Size * 13 div 18, Y + Size * 6 div 18)]);
  end
  else
  begin
    Canvas.Font := Font;
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := clWhite;
    Canvas.Brush.Style := bsClear;
    Canvas.TextOut(X + (Size - Canvas.TextWidth(SYMBOLS[FKind])) div 2,
      Y + (Size - Canvas.TextHeight(SYMBOLS[FKind])) div 2, SYMBOLS[FKind]);
  end;

  // Texto, no meio da altura.
  Canvas.Font := Font;
  Canvas.Font.Color := clWindowText;
  Canvas.Brush.Style := bsClear;
  R := TextRectFor(ClientWidth, ClientHeight);
  Measure := Rect(0, 0, Max(R.Width, 1), 0);
  DrawText(Canvas.Handle, PChar(FMessage), Length(FMessage), Measure, DT_CALCRECT or DT_WORDBREAK or DT_NOPREFIX);
  if Measure.Bottom < R.Height then
    Inc(R.Top, (R.Height - Measure.Bottom) div 2);
  DrawText(Canvas.Handle, PChar(FMessage), Length(FMessage), R,
    DT_WORDBREAK or DT_NOPREFIX or DT_EDITCONTROL or DT_END_ELLIPSIS);

  // O X.
  Size := Scale96ToFont(CLOSE_SIZE);
  X := ClientWidth - Scale96ToFont(MARGIN) - Size;
  Y := Scale96ToFont(MARGIN);
  Canvas.Pen.Width := 1;
  if FHot then
    Canvas.Pen.Color := clWindowText
  else
    Canvas.Pen.Color := clGrayText;
  Canvas.Line(X, Y, X + Size, Y + Size);
  Canvas.Line(X + Size - 1, Y, X - 1, Y + Size);
end;

{ THyeNotification }

constructor THyeNotification.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FNotices := TFPList.Create;
  FDuration := 4000;
end;

destructor THyeNotification.Destroy;
begin
  FreeAndNil(FNotices);   // os avisos são destruídos com o dono, em inherited
  inherited Destroy;
end;

procedure THyeNotification.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and Assigned(FNotices) then
    FNotices.Remove(AComponent);
end;

procedure THyeNotification.SetDuration(const AValue: Integer);
begin
  FDuration := Max(0, AValue);
end;

function THyeNotification.GetCount: Integer;
begin
  Result := FNotices.Count;
end;

{ O form em que o componente está; em form embutido numa aba, o de fora, para o aviso não sumir ao
  trocar de aba. Num TDataModule, o form ativo. }
function THyeNotification.FindForm: TCustomForm;
begin
  Result := nil;
  if Owner is TControl then
    Result := GetParentForm(TControl(Owner), True);
  if Result = nil then
    Result := Screen.ActiveCustomForm;
  if Result = nil then
    Result := Application.MainForm;
  if Result = nil then
    raise EInvalidOperation.CreateFmt(rsSemForm, [Name]);
end;

procedure THyeNotification.Show(const AText: string; AKind: THyeNotificationKind);
var
  Form: TCustomForm;
  Notice: TNotice;
  I: Integer;
begin
  if (Trim(AText) = '') or ([csDesigning, csDestroying] * ComponentState <> []) then
    Exit;
  Form := FindForm;
  for I := 0 to FNotices.Count - 1 do
  begin
    Notice := TNotice(FNotices[I]);
    if (Notice.Parent = Form) and (Notice.FKind = AKind) and (Notice.FMessage = AText) then
    begin
      Notice.Restart(FDuration);
      Exit;
    end;
  end;

  Notice := TNotice.Create(Self);
  Notice.Visible := False;
  Notice.FKind := AKind;
  Notice.FMessage := AText;
  Notice.Caption := AText;    // o que o leitor de tela encontra
  Notice.Anchors := [akRight, akBottom];
  Notice.Parent := Form;
  Notice.FitTo(Form);
  FNotices.Add(Notice);
  Arrange;
  Notice.Visible := True;
  Notice.BringToFront;
  Notice.Restart(FDuration);
end;

// O mais novo embaixo. Os que não cabem saem, do mais antigo para o mais novo.
procedure THyeNotification.Arrange;
var
  I, Bottom, Edge: Integer;
  Notice: TNotice;
  Form: TWinControl;
begin
  if FNotices.Count = 0 then
    Exit;
  Notice := TNotice(FNotices.Last);
  Form := Notice.Parent;
  if Form = nil then
    Exit;
  Edge := Notice.Scale96ToFont(MARGIN);
  Bottom := Form.ClientHeight - Edge;
  for I := FNotices.Count - 1 downto 0 do
  begin
    Notice := TNotice(FNotices[I]);
    if Notice.Parent <> Form then
      Continue;
    if (I < FNotices.Count - 1) and (Bottom - Notice.Height < Edge) then
    begin
      CloseNotice(Notice);
      Exit;   // ele já arrumou o resto
    end;
    Notice.SetBounds(Form.ClientWidth - Edge - Notice.Width, Bottom - Notice.Height, Notice.Width, Notice.Height);
    Dec(Bottom, Notice.Height + Notice.Scale96ToFont(SPACING));
  end;
end;

// Some já, mas só é destruído depois: pode estar no meio do próprio clique.
procedure THyeNotification.CloseNotice(ANotice: TObject);
var
  Notice: TNotice;
  Index: Integer;
begin
  Index := FNotices.IndexOf(ANotice);
  if Index < 0 then
    Exit;
  FNotices.Delete(Index);
  Notice := TNotice(ANotice);
  Notice.FTimer.Enabled := False;
  Notice.Visible := False;
  Application.ReleaseComponent(Notice);
  Arrange;
end;

procedure THyeNotification.Clear;
begin
  while FNotices.Count > 0 do
    CloseNotice(TObject(FNotices.First));
end;

end.
