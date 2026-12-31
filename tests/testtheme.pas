unit TestTheme;

{ O THyeTheme e os componentes que o seguem. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, Buttons, testregistry, HyeTestCase,
  HyeTheme, HyePanelTitle, HyePeriodButton, HyeDateRangeEdit, HyeLoadingPanel, HyeInfoCard, HyeNotification;

type

  { TTestTheme }

  TTestTheme = class(THyeTestCase)
  private
    FTheme: THyeTheme;
    FChanges: Integer;
    procedure ThemeChange(Sender: TObject);
    procedure ThemeOffOnChange(Sender: TObject);
    procedure SetWrongName;
    procedure ShowForm;
    function NewCard: THyeInfoCard;
    function Shot(AControl: TWinControl): TBitmap;
    function PixelAt(AControl: TWinControl; X, Y: Integer): TColor;
    function Sample: THyeThemeColors;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure NoThemeNothingChanges;
    procedure BlueByDefault;
    procedure SwitchesAndNotifies;
    procedure UnknownNameRaises;
    procedure RegisteredByCode;
    procedure RegisteredAfterName;
    procedure OwnThemesOverride;
    procedure EditingCurrentTheme;
    procedure TwoThemesInSync;
    procedure ActiveOff;
    procedure OffDuringOnChange;
    procedure ThemeFreedFirst;
    procedure Streamed;
    procedure StreamedWithControls;
    procedure TitleFollows;
    procedure TitleKeepsOwnColor;
    procedure TitleStreamedDefaults;
    procedure TitleLightBrand;
    procedure PeriodFollows;
    procedure PeriodImageComesBack;
    procedure RangeFollows;
    procedure LoadingFollows;
    procedure CreatedAfterSwitch;
    procedure ControlWithoutOwner;
    procedure ApplyToForm;
    procedure ApplyToKeepsOwnColors;
    procedure ApplyToOnlyThatForm;
    procedure ApplyToFormFreed;
    procedure CardLooks;
    procedure CardWithIcon;
    procedure CardWithoutTheme;
    procedure CardRole;
    procedure CardOwnAccent;
    procedure CardValueColorFollows;
    procedure CardScaled;
    procedure CardTiny;
    procedure CardWithoutDetail;
    procedure CardValueScale;
    procedure NoticeFollows;
    procedure NoticeIconSmooth;
  end;

implementation

procedure TTestTheme.SetUp;
begin
  inherited SetUp;
  FChanges := 0;
end;

procedure TTestTheme.TearDown;
begin
  FreeAndNil(FTheme);
  inherited TearDown;
end;

procedure TTestTheme.ThemeChange(Sender: TObject);
begin
  Inc(FChanges);
end;

procedure TTestTheme.ThemeOffOnChange(Sender: TObject);
begin
  Inc(FChanges);
  FTheme.Active := False;
end;

procedure TTestTheme.SetWrongName;
begin
  FTheme.ThemeName := 'Não existe';
end;

procedure TTestTheme.ShowForm;
begin
  FForm.Show;
  Pump(3);
end;

function TTestTheme.NewCard: THyeInfoCard;
begin
  Result := THyeInfoCard.Create(FForm);
  Result.SetBounds(10, 10, 220, 96);
  Result.Parent := FForm;
end;

function TTestTheme.Shot(AControl: TWinControl): TBitmap;
begin
  Result := TBitmap.Create;
  Result.SetSize(AControl.Width, AControl.Height);
  AControl.PaintTo(Result.Canvas.Handle, 0, 0);
end;

function TTestTheme.PixelAt(AControl: TWinControl; X, Y: Integer): TColor;
begin
  with Shot(AControl) do
  try
    Result := Canvas.Pixels[X, Y];
  finally
    Free;
  end;
end;

// Cada cor diferente das outras e de todos os temas prontos.
function TTestTheme.Sample: THyeThemeColors;
var
  C: THyeThemeColor;
begin
  for C := Low(C) to High(C) do
    Result[C] := RGBToColor(100 + Ord(C), 10 * Ord(C), 77);
end;

procedure TTestTheme.NoThemeNothingChanges;
var
  Title: THyePanelTitle;
  Panel: THyeLoadingPanel;
begin
  Title := THyePanelTitle.Create(FForm);
  Panel := THyeLoadingPanel.Create(FForm);
  AssertEquals($001509B9, Title.Color);
  AssertEquals(clHighlight, Panel.RingColor);
  AssertEquals(clWindow, Panel.Color);
  AssertEquals('a cor do Azul serve de padrão', $004D3217, HyeThemeColor(tcBrand));
  AssertNull(Application.FindComponent('HyeThemeHub'));
end;

procedure TTestTheme.BlueByDefault;
begin
  FTheme := THyeTheme.Create(nil);
  AssertEquals('Azul', FTheme.ThemeName);
  AssertEquals($004D3217, HyeThemeColor(tcBrand));
  AssertNotNull(Application.FindComponent('HyeThemeHub'));
end;

procedure TTestTheme.SwitchesAndNotifies;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.OnChange := @ThemeChange;
  FTheme.ThemeName := 'Verde';
  AssertEquals(1, FChanges);
  AssertEquals(RGBToColor($14, $53, $2D), HyeThemeColor(tcBrand));
  FTheme.ThemeName := 'Verde';
  AssertEquals('o mesmo não avisa', 1, FChanges);
end;

procedure TTestTheme.UnknownNameRaises;
begin
  FTheme := THyeTheme.Create(nil);
  AssertException(EHyeTheme, @SetWrongName);
  AssertEquals('Azul', FTheme.ThemeName);
  AssertFalse(FTheme.HasTheme('Não existe'));
  AssertTrue(FTheme.HasTheme('grafite'));
end;

procedure TTestTheme.RegisteredByCode;
var
  Names: TStringList;
begin
  RegisterHyeTheme('Teste A', Sample);
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Teste A';
  AssertEquals(Sample[tcZebra], HyeThemeColor(tcZebra));
  Names := TStringList.Create;
  try
    FTheme.GetThemeNames(Names);
    AssertEquals('Azul', Names[0]);
    AssertTrue(Names.IndexOf('Teste A') > 2);
  finally
    Names.Free;
  end;
end;

// O nome vem do .lfm antes de o FormCreate registrar as cores.
procedure TTestTheme.RegisteredAfterName;
var
  Stream: TMemoryStream;
  Source: THyeTheme;
begin
  Stream := TMemoryStream.Create;
  Source := THyeTheme.Create(nil);
  try
    Source.Themes.Add.Name := 'Tardio';
    Source.ThemeName := 'Tardio';
    Source.Themes.Clear;
    Stream.WriteComponent(Source);
    FreeAndNil(Source);
    Stream.Position := 0;
    FTheme := THyeTheme(Stream.ReadComponent(nil));
    AssertEquals('Tardio', FTheme.ThemeName);
    AssertEquals('enquanto isso, o Azul', $004D3217, HyeThemeColor(tcBrand));
    RegisterHyeTheme('Tardio', Sample);
    AssertEquals(Sample[tcBrand], HyeThemeColor(tcBrand));
  finally
    Source.Free;
    Stream.Free;
  end;
end;

procedure TTestTheme.OwnThemesOverride;
begin
  FTheme := THyeTheme.Create(nil);
  with FTheme.Themes.Add do
  begin
    Name := 'Azul';
    Brand := $00123456;
  end;
  AssertEquals($00123456, HyeThemeColor(tcBrand));
  FTheme.Themes.Clear;
  AssertEquals('volta o pronto', $004D3217, HyeThemeColor(tcBrand));
end;

procedure TTestTheme.EditingCurrentTheme;
var
  Panel: THyeLoadingPanel;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.Themes.Add.Name := 'Meu';
  FTheme.ThemeName := 'Meu';
  Panel := THyeLoadingPanel.Create(FForm);
  FTheme.Themes[0].Brand := $00123456;
  AssertEquals($00123456, Panel.RingColor);
end;

procedure TTestTheme.TwoThemesInSync;
var
  Second: THyeTheme;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Verde';
  Second := THyeTheme.Create(nil);
  try
    AssertEquals('o segundo entra no que está em uso', 'Verde', Second.ThemeName);
    Second.OnChange := @ThemeChange;
    FTheme.ThemeName := 'Grafite';
    AssertEquals('Grafite', Second.ThemeName);
    AssertEquals(1, FChanges);
  finally
    Second.Free;
  end;
  AssertEquals('o tema fica com o primeiro', RGBToColor($2B, $2F, $36), HyeThemeColor(tcBrand));
end;

procedure TTestTheme.ActiveOff;
var
  Panel: THyeLoadingPanel;
begin
  FTheme := THyeTheme.Create(nil);
  Panel := THyeLoadingPanel.Create(FForm);
  FTheme.ThemeName := 'Verde';
  FTheme.Active := False;
  AssertEquals(clHighlight, Panel.RingColor);
  AssertEquals(clWindow, Panel.Color);
  AssertEquals('Verde', FTheme.ThemeName);
  FTheme.ThemeName := 'Grafite';
  AssertEquals(clHighlight, Panel.RingColor);
  FTheme.Active := True;
  AssertEquals(RGBToColor($2B, $2F, $36), Panel.RingColor);
end;

procedure TTestTheme.OffDuringOnChange;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.OnChange := @ThemeOffOnChange;
  FTheme.ThemeName := 'Verde';
  AssertEquals(1, FChanges);
  AssertNull(Application.FindComponent('HyeThemeHub'));
end;

procedure TTestTheme.ThemeFreedFirst;
var
  Title: THyePanelTitle;
  Card: THyeInfoCard;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Verde';
  Title := THyePanelTitle.Create(FForm);
  Title.Parent := FForm;
  Card := NewCard;
  ShowForm;
  FreeAndNil(FTheme);
  Pump;
  AssertEquals($001509B9, Title.Color);
  AssertEquals('cartão de cantos retos', ColorToRGB(clHighlight), PixelAt(Card, 1, 1));
end;

procedure TTestTheme.Streamed;
var
  Stream: TMemoryStream;
  Copy: THyeTheme;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.Themes.Add.Name := 'Meu';
  FTheme.Themes[0].Negative := $00010203;
  FTheme.ThemeName := 'Meu';
  Stream := TMemoryStream.Create;
  Copy := nil;
  try
    Stream.WriteComponent(FTheme);
    FreeAndNil(FTheme);
    Stream.Position := 0;
    Copy := THyeTheme(Stream.ReadComponent(nil));
    AssertEquals('Meu', Copy.ThemeName);
    AssertEquals($00010203, HyeThemeColor(tcNegative));
    AssertEquals('o resto é do Azul', $004D3217, HyeThemeColor(tcBrand));
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

// Tema e barra no mesmo form: a ordem de criação não importa.
procedure TTestTheme.StreamedWithControls;
var
  Stream: TMemoryStream;
  Source, Copy: TForm;
  Title: THyePanelTitle;
  Theme: THyeTheme;
begin
  Stream := TMemoryStream.Create;
  Source := TForm.CreateNew(nil);
  Copy := TForm.CreateNew(nil);
  try
    Title := THyePanelTitle.Create(Source);
    Title.Name := 'Titulo';
    Title.Parent := Source;
    Theme := THyeTheme.Create(Source);
    Theme.Name := 'Tema';
    Theme.Active := False;   // a barra vai para o fluxo com as cores padrão
    Theme.ThemeName := 'Verde';
    Stream.WriteComponent(Source);
    FreeAndNil(Source);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    THyeTheme(Copy.FindComponent('Tema')).Active := True;
    AssertEquals(RGBToColor($14, $53, $2D), THyePanelTitle(Copy.FindComponent('Titulo')).Color);
  finally
    Copy.Free;
    Source.Free;
    Stream.Free;
  end;
end;

procedure TTestTheme.TitleFollows;
var
  Title: THyePanelTitle;
begin
  Title := THyePanelTitle.Create(FForm);
  Title.Parent := FForm;
  FTheme := THyeTheme.Create(nil);
  AssertEquals($004D3217, Title.Color);
  AssertEquals(clWhite, Title.TitleFont.Color);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcBrand), Title.Color);
end;

procedure TTestTheme.TitleKeepsOwnColor;
var
  Title: THyePanelTitle;
begin
  Title := THyePanelTitle.Create(FForm);
  Title.Color := $00112233;
  Title.SubTitleFont.Color := clYellow;
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Verde';
  AssertEquals($00112233, Title.Color);
  AssertEquals(clYellow, Title.SubTitleFont.Color);
  Title.Color := $001509B9;   // de volta ao padrão, de volta ao tema
  FTheme.ThemeName := 'Grafite';
  AssertEquals(HyeThemeColor(tcBrand), Title.Color);
end;

// O .lfm traz Color com o valor padrão, porque o padrão do TPanel é outro.
procedure TTestTheme.TitleStreamedDefaults;
var
  Stream: TMemoryStream;
  Title: THyePanelTitle;
begin
  Stream := TMemoryStream.Create;
  Title := THyePanelTitle.Create(nil);
  try
    Stream.WriteComponent(Title);
    FreeAndNil(Title);
    FTheme := THyeTheme.Create(nil);
    Stream.Position := 0;
    Title := THyePanelTitle(Stream.ReadComponent(nil));
    AssertEquals($004D3217, Title.Color);
  finally
    Title.Free;
    Stream.Free;
  end;
end;

procedure TTestTheme.TitleLightBrand;
var
  Title: THyePanelTitle;
begin
  Title := THyePanelTitle.Create(FForm);
  FTheme := THyeTheme.Create(nil);
  FTheme.Themes.Add.Name := 'Claro';
  FTheme.Themes[0].Brand := $00E0F0F0;
  FTheme.ThemeName := 'Claro';
  AssertEquals(HyeThemeColor(tcText), Title.TitleFont.Color);
  FTheme.ThemeName := 'Azul';
  AssertEquals(clWhite, Title.TitleFont.Color);
end;

procedure TTestTheme.PeriodFollows;
var
  Button, Own: THyePeriodButton;
begin
  Button := THyePeriodButton.Create(FForm);
  Own := THyePeriodButton.Create(FForm);
  Own.IconColor := clRed;
  FTheme := THyeTheme.Create(nil);
  AssertEquals($004D3217, Button.IconColor);
  AssertEquals(clRed, Own.IconColor);
  FreeAndNil(FTheme);
  AssertEquals(clDefault, Button.IconColor);
end;

procedure TTestTheme.PeriodImageComesBack;
var
  Button: THyePeriodButton;
  Images: TImageList;
  Bmp: TBitmap;
begin
  Images := TImageList.Create(FForm);
  Bmp := TBitmap.Create;
  Bmp.SetSize(16, 16);
  Images.Add(Bmp, nil);
  Bmp.Free;
  Button := THyePeriodButton.Create(FForm);
  Button.Images := Images;
  Button.ImageIndex := 0;
  Button.Parent := FForm;
  ShowForm;
  FTheme := THyeTheme.Create(nil);
  AssertNull('calendário do tema', Button.Images);
  FreeAndNil(FTheme);
  AssertTrue('a imagem volta', Button.Images = Images);
  AssertEquals(0, Button.ImageIndex);
end;

procedure TTestTheme.RangeFollows;
var
  Range: THyeDateRangeEdit;
begin
  FTheme := THyeTheme.Create(nil);
  Range := THyeDateRangeEdit.Create(FForm);
  AssertEquals(HyeThemeColor(tcBrand), Range.IconColor);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcBrand), Range.IconColor);
end;

procedure TTestTheme.LoadingFollows;
var
  Panel: THyeLoadingPanel;
begin
  Panel := THyeLoadingPanel.Create(FForm);
  Panel.Parent := FForm;
  ShowForm;
  FTheme := THyeTheme.Create(nil);
  Panel.BeginWait('Aguarde');
  try
    FTheme.ThemeName := 'Verde';   // com o anel girando
    AssertEquals(HyeThemeColor(tcBrand), Panel.RingColor);
    AssertEquals(HyeThemeColor(tcSurface), Panel.Color);
  finally
    Panel.EndWait;
  end;
end;

procedure TTestTheme.CreatedAfterSwitch;
var
  Title: THyePanelTitle;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Verde';
  Title := THyePanelTitle.Create(FForm);
  AssertEquals(HyeThemeColor(tcBrand), Title.Color);
end;

procedure TTestTheme.ControlWithoutOwner;
var
  Panel: THyeLoadingPanel;
begin
  FTheme := THyeTheme.Create(nil);
  Panel := THyeLoadingPanel.Create(nil);
  try
    Panel.Parent := FForm;
    FTheme.ThemeName := 'Verde';
    AssertEquals(HyeThemeColor(tcBrand), Panel.RingColor);
  finally
    Panel.Free;
  end;
end;

procedure TTestTheme.ApplyToForm;
var
  Lbl: TLabel;
begin
  FTheme := THyeTheme.Create(nil);
  FTheme.ApplyTo(FForm);
  FTheme.ApplyTo(FForm);
  AssertEquals(HyeThemeColor(tcBackground), FForm.Color);
  Lbl := TLabel.Create(FForm);
  Lbl.Parent := FForm;
  Lbl.Font.Color := HyeThemeColor(tcNegative);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcBackground), FForm.Color);
  Lbl.Font.Color := HyeThemeColor(tcCredit);
  FTheme.ThemeName := 'Grafite';
  AssertEquals(HyeThemeColor(tcCredit), Lbl.Font.Color);
  FTheme.Active := False;
  AssertEquals('a cor de antes', clBtnFace, FForm.Color);
  FTheme.Active := True;
  AssertEquals(HyeThemeColor(tcBackground), FForm.Color);
end;

procedure TTestTheme.ApplyToKeepsOwnColors;
var
  Panel: TPanel;
begin
  Panel := TPanel.Create(FForm);
  Panel.Parent := FForm;
  Panel.Color := clYellow;
  FTheme := THyeTheme.Create(nil);
  FTheme.ApplyTo(FForm);
  FTheme.ThemeName := 'Verde';
  AssertEquals(clYellow, Panel.Color);
end;

procedure TTestTheme.ApplyToOnlyThatForm;
var
  Panel: TPanel;
begin
  FTheme := THyeTheme.Create(nil);
  Panel := TPanel.Create(FForm);
  Panel.Parent := FForm;
  Panel.Color := HyeThemeColor(tcBrand);
  FTheme.ThemeName := 'Verde';
  AssertEquals('tela fora do tema não muda', $004D3217, Panel.Color);
end;

procedure TTestTheme.ApplyToFormFreed;
var
  Other: TForm;
begin
  FTheme := THyeTheme.Create(nil);
  Other := NewForm;
  FTheme.ApplyTo(FForm);
  FTheme.ApplyTo(Other);
  FTheme.ApplyTo(FForm);
  FreeAndNil(FForm);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcBackground), Other.Color);
  Other.Free;
  FTheme.ThemeName := 'Azul';
end;

procedure TTestTheme.CardLooks;
var
  Card: THyeInfoCard;
begin
  FForm.Color := clYellow;
  Card := NewCard;
  RegisterHyeTheme('Teste A', Sample);
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Teste A';
  ShowForm;
  AssertEquals('fora do canto, o que está atrás', clYellow, PixelAt(Card, 0, 0));
  AssertEquals('superfície', Sample[tcSurface], PixelAt(Card, 100, 5));
  AssertEquals('contorno', Sample[tcBorder], PixelAt(Card, 100, 0));
  AssertEquals('filete', Sample[tcBrand], PixelAt(Card, 2, 48));
  AssertEquals('o filete não chega ao topo', Sample[tcSurface], PixelAt(Card, 2, 8));
end;

procedure TTestTheme.CardWithIcon;
var
  Card: THyeInfoCard;
  Box: TColor;
begin
  Card := NewCard;
  Card.IconCode := $E716;
  RegisterHyeTheme('Teste A', Sample);
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Teste A';
  ShowForm;
  Box := PixelAt(Card, 220 - 14 - 19, 14 + 3);
  AssertTrue('quadrado no tom claro', (Box <> Sample[tcSurface]) and (Red(Box) > 220));
  AssertEquals('acima do quadrado', Sample[tcSurface], PixelAt(Card, 220 - 14 - 19, 11));
  AssertEquals('sem filete', Sample[tcSurface], PixelAt(Card, 3, 48));
end;

procedure TTestTheme.CardWithoutTheme;
var
  Card: THyeInfoCard;
begin
  Card := NewCard;
  Card.ThemeRole := crlNegative;
  ShowForm;
  AssertEquals('faixa de cima a baixo', ColorToRGB(clHighlight), PixelAt(Card, 1, 1));
  Card.IconCode := $E716;
  Pump;
  AssertEquals('com o ícone também', ColorToRGB(clHighlight), PixelAt(Card, 1, 1));
end;

procedure TTestTheme.CardRole;
var
  Card: THyeInfoCard;
begin
  Card := NewCard;
  RegisterHyeTheme('Teste A', Sample);
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Teste A';
  ShowForm;
  Card.ThemeRole := crlHighlight;
  AssertEquals(Sample[tcHighlight], PixelAt(Card, 2, 48));
  Card.ThemeRole := crlSoftText;
  AssertEquals(Sample[tcSoftText], PixelAt(Card, 2, 48));
  Card.ThemeRole := crlCredit;
  AssertEquals(Sample[tcCredit], PixelAt(Card, 2, 48));
  Card.ThemeRole := crlDebit;
  AssertEquals(Sample[tcDebit], PixelAt(Card, 2, 48));
  Card.ThemeRole := crlNegative;
  AssertEquals(Sample[tcNegative], PixelAt(Card, 2, 48));
  FTheme.ThemeName := 'Verde';
  AssertEquals('acompanha a troca', HyeThemeColor(tcNegative), PixelAt(Card, 2, 48));
end;

procedure TTestTheme.CardOwnAccent;
var
  Card: THyeInfoCard;
begin
  Card := NewCard;
  Card.AccentColor := clRed;
  FTheme := THyeTheme.Create(nil);
  ShowForm;
  AssertEquals('a cor do programador fica', clRed, PixelAt(Card, 2, 48));
  Card.ThemeRole := crlCredit;
  AssertEquals('o papel vence', HyeThemeColor(tcCredit), PixelAt(Card, 2, 48));
  AssertEquals('sem mexer na propriedade', clRed, Card.AccentColor);
end;

procedure TTestTheme.CardValueColorFollows;
var
  Card: THyeInfoCard;
begin
  FTheme := THyeTheme.Create(nil);
  Card := NewCard;
  Card.ValueColor := HyeThemeColor(tcCredit);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcCredit), Card.ValueColor);
  Card.ValueColor := clFuchsia;
  FTheme.ThemeName := 'Grafite';
  AssertEquals(clFuchsia, Card.ValueColor);
end;

procedure TTestTheme.CardScaled;
var
  Card: THyeInfoCard;
  Side: Integer;
begin
  RegisterHyeTheme('Teste A', Sample);
  FTheme := THyeTheme.Create(nil);
  FTheme.ThemeName := 'Teste A';
  Card := NewCard;
  Card.IconCode := $E716;
  FForm.AutoAdjustLayout(lapAutoAdjustForDPI, FForm.PixelsPerInch, 2 * FForm.PixelsPerInch, FForm.Width, 2 * FForm.Width);
  ShowForm;
  AssertEquals('o cartão dobrou', 440, Card.Width);
  Side := 440 - 28 - 38;   // meio do quadrado de 76 px, a 28 px da borda
  AssertEquals('margem em dobro', Sample[tcSurface], PixelAt(Card, Side, 24));
  AssertTrue('quadrado em dobro', PixelAt(Card, Side, 28 + 70) <> Sample[tcSurface]);
end;

procedure TTestTheme.CardTiny;
var
  Card: THyeInfoCard;
begin
  FTheme := THyeTheme.Create(nil);
  Card := NewCard;
  Card.IconCode := $E716;
  Card.Caption := 'Título';
  Card.Value := '1.234,56';
  Card.Detail := 'Detalhe';
  ShowForm;
  Card.SetBounds(0, 0, 3, 3);
  Pump(2);
  Shot(Card).Free;
  Card.SetBounds(0, 0, 60, 20);
  Shot(Card).Free;
end;

// Título e valor no meio da altura: as folgas de cima e de baixo ficam parecidas.
procedure TTestTheme.CardWithoutDetail;
var
  Card: THyeInfoCard;

  // Primeira e última linha com texto, entre as bordas e à direita da faixa.
  procedure TextRows(out ATop, ABottom: Integer);
  var
    Bmp: TBitmap;
    X, Y: Integer;
  begin
    ATop := -1;
    ABottom := -1;
    Bmp := Shot(Card);
    try
      for Y := 2 to Bmp.Height - 3 do
        for X := 12 to 150 do
          if Bmp.Canvas.Pixels[X, Y] <> Bmp.Canvas.Pixels[160, Y] then
          begin
            if ATop < 0 then
              ATop := Y;
            ABottom := Y;
            Break;
          end;
    finally
      Bmp.Free;
    end;
  end;

  procedure Check(const AWhere: string);
  var
    FullTop, Top, Bottom, Tail: Integer;
  begin
    Card.ShowDetail := True;
    TextRows(FullTop, Bottom);
    Card.ShowDetail := False;
    TextRows(Top, Bottom);
    AssertTrue(AWhere + ': o título desce', Top > FullTop);
    Tail := Card.Height - 1 - Bottom;
    AssertTrue(Format('%s: centrado (%d em cima, %d embaixo)', [AWhere, Top, Tail]), Abs(Top - Tail) <= 5);
    // O texto do detalhe não aparece.
    Card.Detail := 'Detalhe';
    TextRows(FullTop, Tail);
    AssertEquals(AWhere + ': sem detalhe', Bottom, Tail);
    Card.Detail := '';
  end;

begin
  Card := NewCard;
  AssertTrue('padrão', Card.ShowDetail);
  Card.Height := 64;
  Card.Font.Height := -12;
  Card.Caption := 'Total';
  Card.Value := '1.234';
  ShowForm;
  Check('sem tema');
  FTheme := THyeTheme.Create(nil);
  Check('com tema');
  Card.IconCode := $E716;
  Check('com ícone');
end;

procedure TTestTheme.CardValueScale;
var
  Card: THyeInfoCard;
  Double, Smaller: Integer;

  // Altura do valor: as linhas com texto, no meio de um cartão só com ele.
  function ValueRows: Integer;
  var
    Bmp: TBitmap;
    X, Y: Integer;
  begin
    Result := 0;
    Bmp := Shot(Card);
    try
      for Y := 2 to Bmp.Height - 3 do
        for X := 12 to 100 do
          if Bmp.Canvas.Pixels[X, Y] <> Bmp.Canvas.Pixels[Bmp.Width - 20, Y] then
          begin
            Inc(Result);
            Break;
          end;
    finally
      Bmp.Free;
    end;
  end;

begin
  Card := NewCard;
  AssertEquals('padrão', 200, Card.ValueScale);
  Card.Font.Height := -12;
  Card.Caption := '';
  Card.ShowDetail := False;
  Card.Value := '888';
  ShowForm;
  Double := ValueRows;
  Card.ValueScale := 140;
  Smaller := ValueRows;
  AssertTrue(Format('menor (%d e %d)', [Double, Smaller]), (Smaller > 0) and (Smaller < Double));
  Card.ValueScale := 5;
  AssertEquals('mínimo', 100, Card.ValueScale);
  Card.ValueScale := 900;
  AssertEquals('máximo', 400, Card.ValueScale);
end;

procedure TTestTheme.NoticeFollows;
var
  Notifier: THyeNotification;
  Box: TWinControl;
  I: Integer;
begin
  ShowForm;
  Notifier := THyeNotification.Create(FForm);
  Notifier.Show('Aviso');
  Box := nil;
  for I := 0 to FForm.ControlCount - 1 do
    if FForm.Controls[I].Owner = Notifier then
      Box := TWinControl(FForm.Controls[I]);
  AssertNotNull(Box);
  FTheme := THyeTheme.Create(nil);
  AssertEquals('informativo na cor da marca', HyeThemeColor(tcBrand), PixelAt(Box, 1, 10));
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcBrand), PixelAt(Box, 1, 10));
end;

// Entre a cor do círculo e o fundo há tons intermediários.
procedure TTestTheme.NoticeIconSmooth;
var
  Notifier: THyeNotification;
  Box: TWinControl;
  Kind: THyeNotificationKind;
  I, X, Y, Middle: Integer;
  Accent, C: TColor;
begin
  ShowForm;
  Notifier := THyeNotification.Create(FForm);
  for Kind := Low(Kind) to High(Kind) do
  begin
    Notifier.Clear;
    Pump(2);
    Notifier.Show('Aviso', Kind);
    Box := nil;
    for I := 0 to FForm.ControlCount - 1 do
      if (FForm.Controls[I].Owner = Notifier) and FForm.Controls[I].Visible then
        Box := TWinControl(FForm.Controls[I]);
    AssertNotNull(Box);
    Accent := PixelAt(Box, 1, 10);
    Middle := 0;
    with Shot(Box) do
    try
      for Y := (Height - 18) div 2 to (Height - 18) div 2 + 3 do
        for X := 16 to 33 do
        begin
          C := Canvas.Pixels[X, Y];
          if (C <> Accent) and (C <> ColorToRGB(clWindow)) then
            Inc(Middle);
        end;
    finally
      Free;
    end;
    AssertTrue('bordas suaves, tipo ' + IntToStr(Ord(Kind)), Middle >= 6);
  end;
end;

initialization
  RegisterClasses([THyePanelTitle, THyeTheme]);
  RegisterTest(TTestTheme);
end.
