unit TestInfoCard;

{ THyeInfoCard: clique, teclado, letra do valor, pintura e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Graphics, StdCtrls, Windows, testregistry, HyeTestCase, HyeInfoCard;

type

  { TTestInfoCard }

  TTestInfoCard = class(THyeTestCase)
  private
    FCard: THyeInfoCard;
    FFirst, FLast: TEdit;
    FButton: TButton;
    FClicks: Integer;
    FButtonClicks: Integer;
    procedure CardClick(Sender: TObject);
    procedure ButtonClick(Sender: TObject);
    procedure Key(ACode: Word);
    procedure Mouse;
    function Shot: Graphics.TBitmap;
    // Primeira linha com tinta, sem contar o contorno.
    function TitleTop: Integer;
    // Pontos de AColor entre as colunas ALeft e ARight.
    function Count(AColor: TColor; ALeft, ARight: Integer): Integer;
  protected
    procedure SetUp; override;
  published
    procedure Defaults;
    procedure MouseClicks;
    procedure MouseTakesFocus;
    procedure KeyboardClicks;
    procedure EnterSparesDefaultButton;
    procedure WithoutOnClickIsPlain;
    procedure TabOnlyIfClickable;
    procedure DisabledDoesNotClick;
    procedure HandCursorOnlyIfClickable;
    procedure OwnCursorWins;
    procedure LongValueShrinks;
    procedure HugeValueStaysInside;
    procedure TitlesLineUp;
    procedure FocusShows;
    procedure ValueColorPaints;
    procedure EmptyValueShowsDash;
    procedure AccentPaints;
    procedure AccentNone;
    procedure IconPaints;
    procedure IconIndexOutOfRange;
    procedure ImagesFreed;
    procedure SmallSizes;
    procedure Streaming;
    procedure StreamingDefaults;
  end;

implementation

type
  TCardAccess = class(THyeInfoCard);

const
  PURE_RED = TColor($0000FF);
  PURE_BLUE = TColor($FF0000);

procedure TTestInfoCard.SetUp;
begin
  inherited SetUp;
  FClicks := 0;
  FButtonClicks := 0;
  FFirst := TEdit.Create(FForm);
  FFirst.Parent := FForm;
  FFirst.TabOrder := 0;
  FCard := THyeInfoCard.Create(FForm);
  FCard.Parent := FForm;
  FCard.Top := 40;
  FCard.TabOrder := 1;
  FCard.Caption := 'Saldo';
  FCard.Value := '123';
  FLast := TEdit.Create(FForm);
  FLast.Parent := FForm;
  FLast.Top := 150;
  FLast.TabOrder := 2;
  FButton := TButton.Create(FForm);
  FButton.Parent := FForm;
  FButton.Top := 190;
  FButton.OnClick := @ButtonClick;
  FForm.Show;
  Pump(2);
end;

procedure TTestInfoCard.CardClick(Sender: TObject);
begin
  Inc(FClicks);
end;

procedure TTestInfoCard.ButtonClick(Sender: TObject);
begin
  Inc(FButtonClicks);
end;

procedure TTestInfoCard.Key(ACode: Word);
var
  Wnd: HWND;
begin
  Wnd := Windows.GetFocus;
  PostMessage(Wnd, WM_KEYDOWN, ACode, 1);
  PostMessage(Wnd, WM_KEYUP, ACode, LPARAM($C0000001));
  Pump(2);
end;

procedure TTestInfoCard.Mouse;
begin
  SendMessage(FCard.Handle, WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(50, 30));
  SendMessage(FCard.Handle, WM_LBUTTONUP, 0, MakeLParam(50, 30));
  Pump(2);
end;

function TTestInfoCard.Shot: Graphics.TBitmap;
begin
  Result := Graphics.TBitmap.Create;
  Result.PixelFormat := pf24bit;
  Result.SetSize(FCard.Width, FCard.Height);
  Result.Canvas.Brush.Color := clWhite;
  Result.Canvas.FillRect(0, 0, Result.Width, Result.Height);
  FCard.PaintTo(Result.Canvas, 0, 0);
end;

function TTestInfoCard.Count(AColor: TColor; ALeft, ARight: Integer): Integer;
var
  Bitmap: Graphics.TBitmap;
  X, Y: Integer;
begin
  Result := 0;
  Bitmap := Shot;
  try
    for Y := 0 to Bitmap.Height - 1 do
      for X := ALeft to ARight - 1 do
        if Bitmap.Canvas.Pixels[X, Y] = AColor then
          Inc(Result);
  finally
    Bitmap.Free;
  end;
end;

function TTestInfoCard.TitleTop: Integer;
var
  Bitmap: Graphics.TBitmap;
  X, Y: Integer;
begin
  Result := -1;
  Bitmap := Shot;
  try
    for Y := 3 to Bitmap.Height - 4 do
      for X := 10 to Bitmap.Width - 10 do
        if Bitmap.Canvas.Pixels[X, Y] <> ColorToRGB(clWindow) then
          Exit(Y);
  finally
    Bitmap.Free;
  end;
end;

procedure TTestInfoCard.Defaults;
var
  Fresh: THyeInfoCard;
begin
  Fresh := THyeInfoCard.Create(nil);
  try
    AssertEquals('', Fresh.Value);
    AssertEquals('', Fresh.Detail);
    AssertTrue(Fresh.AccentColor = clHighlight);
    AssertTrue(Fresh.ValueColor = clDefault);
    AssertTrue(Fresh.Color = clWindow);
    AssertEquals(-1, Fresh.ImageIndex);
    AssertTrue(Fresh.TabStop);
  finally
    Fresh.Free;
  end;
end;

procedure TTestInfoCard.MouseClicks;
begin
  FCard.OnClick := @CardClick;
  Mouse;
  AssertEquals(1, FClicks);
end;

procedure TTestInfoCard.MouseTakesFocus;
begin
  FFirst.SetFocus;
  Mouse;
  AssertTrue('sem OnClick, o foco fica onde está', FFirst.Focused);
  FCard.OnClick := @CardClick;
  Mouse;
  AssertTrue(FCard.Focused);
end;

procedure TTestInfoCard.KeyboardClicks;
begin
  FCard.OnClick := @CardClick;
  FCard.SetFocus;
  Key(VK_RETURN);
  AssertEquals('Enter', 1, FClicks);
  Key(VK_SPACE);
  AssertEquals('Espaço', 2, FClicks);
  Key(VK_F5);
  AssertEquals('outra tecla', 2, FClicks);
end;

procedure TTestInfoCard.EnterSparesDefaultButton;
begin
  FButton.Default := True;
  FCard.OnClick := @CardClick;
  FCard.SetFocus;
  Key(VK_RETURN);
  AssertEquals(1, FClicks);
  AssertEquals(0, FButtonClicks);
end;

procedure TTestInfoCard.WithoutOnClickIsPlain;
begin
  AssertFalse('não recebe o foco', FCard.CanSetFocus);
  FCard.OnClick := @CardClick;
  AssertTrue(FCard.CanSetFocus);
end;

procedure TTestInfoCard.TabOnlyIfClickable;
begin
  FFirst.SetFocus;
  Key(VK_TAB);
  AssertTrue('sem OnClick, o Tab passa direto', FLast.Focused);
  FCard.OnClick := @CardClick;
  FFirst.SetFocus;
  Key(VK_TAB);
  AssertTrue('com OnClick, para no cartão', FCard.Focused);
  Key(VK_TAB);
  AssertTrue('e sai dele', FLast.Focused);
  FCard.TabStop := False;
  FFirst.SetFocus;
  Key(VK_TAB);
  AssertTrue('TabStop desligado', FLast.Focused);
end;

procedure TTestInfoCard.DisabledDoesNotClick;
begin
  FCard.OnClick := @CardClick;
  FCard.Enabled := False;
  // Janela desabilitada: o Windows não entrega o mouse.
  AssertFalse(IsWindowEnabled(FCard.Handle));
  AssertFalse(FCard.CanSetFocus);
  AssertTrue('sem a mão', FCard.Cursor = crDefault);
end;

procedure TTestInfoCard.HandCursorOnlyIfClickable;
begin
  AssertTrue(FCard.Cursor = crDefault);
  FCard.OnClick := @CardClick;
  AssertTrue(FCard.Cursor = crHandPoint);
end;

procedure TTestInfoCard.OwnCursorWins;
begin
  FCard.OnClick := @CardClick;
  FCard.Cursor := crHelp;
  AssertTrue(FCard.Cursor = crHelp);
end;

procedure TTestInfoCard.LongValueShrinks;
var
  Full, Small: Integer;
begin
  FCard.Value := '1';
  TCardAccess(FCard).SelectValueFont(150);
  Full := Abs(FCard.Canvas.Font.Height);
  FCard.Value := 'R$ 1.234.567,89';
  TCardAccess(FCard).SelectValueFont(150);
  Small := Abs(FCard.Canvas.Font.Height);
  AssertTrue('diminui', Small < Full);
  AssertTrue('e cabe', FCard.Canvas.TextWidth(FCard.Value) <= 150);
  AssertTrue('sem passar do título', Small >= Full div 2);
end;

procedure TTestInfoCard.HugeValueStaysInside;
begin
  FCard.ValueColor := PURE_RED;
  FCard.Value := StringOfChar('8', 200);
  AssertTrue('aparece', Count(PURE_RED, 0, FCard.Width) > 0);
  AssertEquals('não invade a margem', 0, Count(PURE_RED, FCard.Width - FCard.Scale96ToFont(11), FCard.Width));
end;

// Cartões vizinhos: o título fica na mesma altura com qualquer conteúdo.
procedure TTestInfoCard.TitlesLineUp;
var
  Top: Integer;
begin
  FCard.Detail := 'detalhe';
  Top := TitleTop;
  AssertTrue(Top > 0);
  FCard.Detail := '';
  AssertEquals('sem detalhe', Top, TitleTop);
  FCard.Value := 'R$ 1.234.567.890,12';
  AssertEquals('valor que diminuiu', Top, TitleTop);
  FCard.Value := '';
  AssertEquals('sem valor', Top, TitleTop);
end;

procedure TTestInfoCard.FocusShows;
var
  Before: Integer;
begin
  FCard.AccentColor := clNone;
  FCard.OnClick := @CardClick;
  FFirst.SetFocus;
  Before := Count(ColorToRGB(clHighlight), 0, FCard.Width);
  FCard.SetFocus;
  AssertTrue(Count(ColorToRGB(clHighlight), 0, FCard.Width) > Before + FCard.Width);
end;

procedure TTestInfoCard.ValueColorPaints;
begin
  AssertEquals(0, Count(PURE_RED, 0, FCard.Width));
  FCard.ValueColor := PURE_RED;
  AssertTrue(Count(PURE_RED, 0, FCard.Width) > 0);
  FCard.Enabled := False;
  AssertEquals('desabilitado, sem cor', 0, Count(PURE_RED, 0, FCard.Width));
end;

procedure TTestInfoCard.EmptyValueShowsDash;
var
  Bitmap: Graphics.TBitmap;
  X, Y, Ink: Integer;
begin
  FCard.Value := '';
  FCard.Caption := '';
  FCard.AccentColor := clNone;
  Ink := 0;
  Bitmap := Shot;
  try
    for Y := 5 to Bitmap.Height - 6 do
      for X := 5 to Bitmap.Width - 6 do
        if Bitmap.Canvas.Pixels[X, Y] <> ColorToRGB(clWindow) then
          Inc(Ink);
  finally
    Bitmap.Free;
  end;
  AssertTrue(Ink > 0);
end;

procedure TTestInfoCard.AccentPaints;
begin
  FCard.AccentColor := PURE_BLUE;
  AssertEquals(FCard.Scale96ToFont(4) * FCard.Height, Count(PURE_BLUE, 0, FCard.Width));
end;

procedure TTestInfoCard.AccentNone;
begin
  FCard.AccentColor := clNone;
  AssertTrue('o fundo começa depois do contorno', Count(ColorToRGB(clWindow), 1, 2) = FCard.Height - 2);
end;

procedure TTestInfoCard.IconPaints;
var
  List: TImageList;
  Bitmap: Graphics.TBitmap;
begin
  List := TImageList.Create(FForm);
  Bitmap := Graphics.TBitmap.Create;
  try
    Bitmap.SetSize(16, 16);
    Bitmap.Canvas.Brush.Color := PURE_BLUE;
    Bitmap.Canvas.FillRect(0, 0, 16, 16);
    List.Add(Bitmap, nil);
  finally
    Bitmap.Free;
  end;
  FCard.AccentColor := clNone;
  FCard.Images := List;
  AssertEquals('sem ImageIndex', 0, Count(PURE_BLUE, 0, FCard.Width));
  FCard.ImageIndex := 0;
  AssertEquals('só na metade direita', 0, Count(PURE_BLUE, 0, FCard.Width div 2));
  AssertTrue(Count(PURE_BLUE, FCard.Width div 2, FCard.Width) >= 200);
end;

procedure TTestInfoCard.IconIndexOutOfRange;
begin
  FCard.Images := TImageList.Create(FForm);
  FCard.ImageIndex := 7;
  Shot.Free;
end;

procedure TTestInfoCard.ImagesFreed;
var
  List: TImageList;
begin
  List := TImageList.Create(nil);
  FCard.Images := List;
  FCard.ImageIndex := 0;
  List.Free;
  AssertNull(FCard.Images);
  Shot.Free;
end;

procedure TTestInfoCard.SmallSizes;
begin
  FCard.Detail := 'detalhe';
  FCard.SetBounds(0, 0, 1, 1);
  Shot.Free;
  FCard.SetBounds(0, 0, 20, 10);
  Shot.Free;
end;

procedure TTestInfoCard.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeInfoCard;
begin
  FCard.Detail := '3 contas';
  FCard.AccentColor := clNone;
  FCard.ValueColor := clGreen;
  FCard.TabStop := False;
  Stream := TMemoryStream.Create;
  Copy := THyeInfoCard.Create(nil);
  try
    Stream.WriteComponent(FCard);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertEquals('Saldo', Copy.Caption);
    AssertEquals('123', Copy.Value);
    AssertEquals('3 contas', Copy.Detail);
    AssertTrue(Copy.AccentColor = clNone);
    AssertTrue(Copy.ValueColor = clGreen);
    AssertFalse(Copy.TabStop);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestInfoCard.StreamingDefaults;
var
  Binary: TMemoryStream;
  Text: TStringStream;
  Fresh: THyeInfoCard;
  Prop: string;
begin
  Binary := TMemoryStream.Create;
  Text := TStringStream.Create('');
  Fresh := THyeInfoCard.Create(nil);
  try
    Binary.WriteComponent(Fresh);
    Binary.Position := 0;
    ObjectBinaryToText(Binary, Text);
    for Prop in ['AccentColor', 'ValueColor', 'ImageIndex', 'TabStop', 'Cursor', 'DoubleBuffered', '  Color'] do
      AssertEquals(Prop, 0, Pos(Prop, Text.DataString));
  finally
    Fresh.Free;
    Text.Free;
    Binary.Free;
  end;
end;

initialization
  RegisterTest(TTestInfoCard);
end.
