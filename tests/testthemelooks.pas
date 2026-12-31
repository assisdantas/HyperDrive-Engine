unit TestThemeLooks;

{ A segunda parte do tema: seção com título, abas, grade e ícones. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Windows, Types, Math, Forms, Controls, Graphics, StdCtrls, ComCtrls, ExtCtrls, Grids, DBGrids, DB, BufDataset, LCLType,
  testregistry, HyeTestCase, HyeTheme, HyeSectionPanel, HyeTabBar;

type

  { TTestThemeLooks }

  TTestThemeLooks = class(THyeTestCase)
  private
    FLayoutError: string;
    FSplitter: TSplitter;
    FFrameForm: TForm;
    FTheme: THyeTheme;
    FPages: TPageControl;
    FBar: THyeTabBar;
    FChanges, FPrepared: Integer;
    FAllow: Boolean;
    FInk: TColor;
    procedure PagesChange(Sender: TObject);
    procedure PagesChanging(Sender: TObject; var AllowChange: Boolean);
    procedure PagesFreeBar(Sender: TObject);
    procedure GridPrepare(Sender: TObject; ACol, ARow: Integer; AState: TGridDrawState);
    procedure GridPrepareDB(Sender: TObject; DataCol: Integer; Column: TColumn; AState: TGridDrawState);
    procedure AppException(Sender: TObject; E: Exception);
    procedure RowResize(Sender: TObject);
    procedure NewCrowdedForm;
    procedure CheckLayout(const AWhere: string);
    procedure SetState(AState: TWindowState);
    procedure ShowForm;
    procedure NewTabs;
    procedure ClickTab(AIndex: Integer);
    procedure Press(AKey: Word);
    function FocusShown: Boolean;
    function PixelAt(AControl: TWinControl; X, Y: Integer): TColor;
    function HasColor(AControl: TWinControl; AColor: TColor): Boolean;
    function NewGrid: TStringGrid;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure SectionInset;
    procedure SectionWithoutTitle;
    procedure SectionWithoutTheme;
    procedure SectionWithTheme;
    procedure SectionKeepsOwnColor;
    procedure SectionStreamed;
    procedure SectionScaled;
    procedure SectionTiny;
    procedure SectionAccent;
    procedure TabsHidden;
    procedure TabsPageFillsControl;
    procedure TabsPageColor;
    procedure TabsHandleRecreated;
    procedure TabsBackWhenUnlinked;
    procedure TabsBackWhenBarFreed;
    procedure TabsClick;
    procedure TabsChangingVeto;
    procedure TabsChangeOnSetIndexOnce;
    procedure TabsByCode;
    procedure TabsHiddenPageSkipped;
    procedure TabsKeyboard;
    procedure TabsFocusOnlyByKeyboard;
    procedure TabsShrink;
    procedure TabsBarFreedInOnChange;
    procedure TabsPagesFreedFirst;
    procedure TabsEmpty;
    procedure TabsStreamed;
    procedure TabsFollowTheme;
    procedure TabsMaximizedMinimized;
    procedure TabsMinimized;
    procedure TabsShrunkSlowly;
    procedure TabsSplitterThenMinimized;
    procedure GridDressed;
    procedure GridFollows;
    procedure GridKeepsOwnColor;
    procedure GridSelectedText;
    procedure GridPrepareStillRuns;
    procedure GridBeforeTheme;
    procedure GridFreed;
    procedure DBGridDressed;
    procedure IconsFollow;
    procedure IconsRefilled;
    procedure IconsScaled;
    procedure IconsListFreed;
  end;

implementation

type
  TOpenBar = class(THyeTabBar);
  TOpenGrid = class(TCustomGrid);

procedure TTestThemeLooks.SetUp;
begin
  inherited SetUp;
  FTheme := THyeTheme.Create(nil);
  FChanges := 0;
  FPrepared := 0;
  FAllow := True;
end;

procedure TTestThemeLooks.TearDown;
begin
  Application.OnException := nil;
  FreeAndNil(FTheme);
  inherited TearDown;
end;

procedure TTestThemeLooks.PagesChange(Sender: TObject);
begin
  Inc(FChanges);
end;

procedure TTestThemeLooks.PagesChanging(Sender: TObject; var AllowChange: Boolean);
begin
  AllowChange := FAllow;
end;

procedure TTestThemeLooks.PagesFreeBar(Sender: TObject);
begin
  Inc(FChanges);
  Application.ReleaseComponent(FBar);
end;

procedure TTestThemeLooks.GridPrepare(Sender: TObject; ACol, ARow: Integer; AState: TGridDrawState);
begin
  Inc(FPrepared);
  if gdSelected in AState then
    FInk := TOpenGrid(Sender).Canvas.Font.Color;
end;

procedure TTestThemeLooks.GridPrepareDB(Sender: TObject; DataCol: Integer; Column: TColumn; AState: TGridDrawState);
begin
  Inc(FPrepared);
  if gdSelected in AState then
    FInk := TOpenGrid(Sender).Canvas.Font.Color;
end;

procedure TTestThemeLooks.ShowForm;
begin
  FForm.Show;
  Pump(3);
end;

procedure TTestThemeLooks.NewTabs;
var
  I: Integer;
begin
  FPages := TPageControl.Create(FForm);
  FPages.Name := 'Paginas';
  FPages.Parent := FForm;
  FPages.Align := alClient;
  FPages.OnChange := @PagesChange;
  FPages.OnChanging := @PagesChanging;
  for I := 1 to 4 do
    with TTabSheet.Create(FForm) do
    begin
      Name := 'Pagina' + IntToStr(I);
      Caption := 'Página ' + IntToStr(I);
      PageControl := FPages;
    end;
  FPages.ActivePageIndex := 0;
  FBar := THyeTabBar.Create(FForm);
  FBar.Name := 'Barra';
  FBar.Align := alTop;
  FBar.Parent := FForm;
  FBar.PageControl := FPages;
  ShowForm;
  FChanges := 0;
end;

procedure TTestThemeLooks.ClickTab(AIndex: Integer);
var
  R: TRect;
begin
  R := FBar.TabRect(AIndex);
  TOpenBar(FBar).MouseDown(mbLeft, [], (R.Left + R.Right) div 2, 10);
  Pump(2);
end;

procedure TTestThemeLooks.Press(AKey: Word);
begin
  TOpenBar(FBar).KeyDown(AKey, []);
end;

// Se há um contorno em volta da aba escolhida: olha a coluna da borda esquerda, no meio da altura.
function TTestThemeLooks.FocusShown: Boolean;
begin
  Pump(2);
  Result := PixelAt(FBar, FBar.TabRect(FPages.ActivePageIndex).Left + 4, FBar.Height div 2) <> PixelAt(FBar, FBar.Width - 3, 10);
  if not Result then
    Result := PixelAt(FBar, FBar.TabRect(FPages.ActivePageIndex).Left + 4, FBar.Height div 2 + 1) <> PixelAt(FBar, FBar.Width - 3, 10);
end;

function TTestThemeLooks.PixelAt(AControl: TWinControl; X, Y: Integer): TColor;
var
  Shot: TBitmap;
begin
  Shot := TBitmap.Create;
  try
    Shot.SetSize(AControl.Width, AControl.Height);
    AControl.PaintTo(Shot.Canvas.Handle, 0, 0);
    Result := Shot.Canvas.Pixels[X, Y];
  finally
    Shot.Free;
  end;
end;

function TTestThemeLooks.HasColor(AControl: TWinControl; AColor: TColor): Boolean;
var
  Shot: TBitmap;
  X, Y: Integer;
begin
  Result := False;
  Shot := TBitmap.Create;
  try
    Shot.SetSize(AControl.Width, AControl.Height);
    AControl.PaintTo(Shot.Canvas.Handle, 0, 0);
    for Y := 0 to Shot.Height - 1 do
      for X := 0 to Shot.Width - 1 do
        if Shot.Canvas.Pixels[X, Y] = AColor then
          Exit(True);
  finally
    Shot.Free;
  end;
end;

function TTestThemeLooks.NewGrid: TStringGrid;
begin
  Result := TStringGrid.Create(FForm);
  Result.Parent := FForm;
  Result.SetBounds(0, 0, 300, 200);
  Result.FixedCols := 0;
  Result.RowCount := 5;
  Result.Cells[0, 1] := 'Texto';
end;

{ ---------------------------------------------------------------- Seção }

procedure TTestThemeLooks.SectionInset;
var
  Section: THyeSectionPanel;
  Child: TPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  Section.SetBounds(0, 0, 200, 100);
  Section.Caption := 'Filtros';
  Section.Parent := FForm;
  Child := TPanel.Create(FForm);
  Child.Align := alClient;
  Child.Parent := Section;
  ShowForm;
  AssertEquals(8, Child.Left);
  AssertEquals(34, Child.Top);
  AssertEquals(184, Child.Width);
  AssertEquals(58, Child.Height);
end;

procedure TTestThemeLooks.SectionWithoutTitle;
var
  Section: THyeSectionPanel;
  Child: TPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  Section.SetBounds(0, 0, 200, 100);
  Section.Parent := FForm;
  Child := TPanel.Create(FForm);
  Child.Align := alClient;
  Child.Parent := Section;
  ShowForm;
  AssertEquals(8, Child.Top);
  Section.Caption := 'Agora tem';
  Pump(2);
  AssertEquals('o título abre espaço', 34, Child.Top);
  Section.Caption := '';
  Pump(2);
  AssertEquals('e o devolve', 8, Child.Top);
end;

procedure TTestThemeLooks.SectionWithoutTheme;
var
  Section: THyeSectionPanel;
begin
  FreeAndNil(FTheme);
  Section := THyeSectionPanel.Create(FForm);
  Section.SetBounds(10, 10, 200, 100);
  Section.Parent := FForm;
  ShowForm;
  AssertEquals(clWindow, Section.Color);
  AssertEquals(ColorToRGB(clWindow), PixelAt(Section, 100, 50));
  AssertTrue('contorno reto', PixelAt(Section, 0, 0) <> ColorToRGB(clBtnFace));
end;

procedure TTestThemeLooks.SectionWithTheme;
var
  Section: THyeSectionPanel;
begin
  FForm.Color := clYellow;
  Section := THyeSectionPanel.Create(FForm);
  Section.SetBounds(10, 10, 200, 100);
  Section.Caption := 'IIIIII';
  Section.Font.Size := 14;
  Section.Parent := FForm;
  ShowForm;
  AssertEquals('fora do canto', clYellow, PixelAt(Section, 0, 0));
  AssertEquals(HyeThemeColor(tcBorder), PixelAt(Section, 100, 0));
  AssertTrue('título na marca', HasColor(Section, HyeThemeColor(tcBrand)));
  FTheme.ThemeName := 'Verde';
  AssertTrue('acompanha', HasColor(Section, HyeThemeColor(tcBrand)));
  FTheme.Active := False;
  AssertEquals(clWindow, Section.Color);
end;

procedure TTestThemeLooks.SectionKeepsOwnColor;
var
  Section: THyeSectionPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  AssertEquals(HyeThemeColor(tcSurface), Section.Color);
  Section.Color := clYellow;
  FTheme.ThemeName := 'Verde';
  AssertEquals(clYellow, Section.Color);
end;

procedure TTestThemeLooks.SectionStreamed;
var
  Stream: TMemoryStream;
  Source, Copy: THyeSectionPanel;
begin
  FreeAndNil(FTheme);
  Stream := TMemoryStream.Create;
  Source := THyeSectionPanel.Create(nil);
  Copy := nil;
  try
    Source.Caption := 'Filtros';
    Stream.WriteComponent(Source);
    Stream.Position := 0;
    FTheme := THyeTheme.Create(nil);
    Copy := THyeSectionPanel(Stream.ReadComponent(nil));
    AssertEquals('Filtros', Copy.Caption);
    AssertEquals(HyeThemeColor(tcSurface), Copy.Color);
  finally
    Copy.Free;
    Source.Free;
    Stream.Free;
  end;
end;

procedure TTestThemeLooks.SectionScaled;
var
  Section: THyeSectionPanel;
  Child: TPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  Section.SetBounds(0, 0, 200, 100);
  Section.Caption := 'Filtros';
  Section.Parent := FForm;
  Child := TPanel.Create(FForm);
  Child.Align := alClient;
  Child.Parent := Section;
  FForm.AutoAdjustLayout(lapAutoAdjustForDPI, FForm.PixelsPerInch, 2 * FForm.PixelsPerInch, FForm.Width, 2 * FForm.Width);
  ShowForm;
  AssertEquals(68, Child.Top);
  AssertEquals(16, Child.Left);
end;

procedure TTestThemeLooks.SectionTiny;
var
  Section: THyeSectionPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  Section.Caption := 'Filtros';
  Section.Parent := FForm;
  Section.SetBounds(0, 0, 3, 3);
  ShowForm;
  PixelAt(Section, 1, 1);
  Section.Enabled := False;
  Section.SetBounds(0, 0, 30, 20);
  PixelAt(Section, 1, 1);
end;

procedure TTestThemeLooks.SectionAccent;
var
  Section: THyeSectionPanel;
begin
  Section := THyeSectionPanel.Create(FForm);
  Section.Parent := FForm;
  Section.SetBounds(10, 10, 200, 100);
  ShowForm;
  AssertEquals('padrão', clNone, Section.AccentColor);
  Section.AccentColor := HyeThemeColor(tcNegative);
  AssertEquals('no tema', ColorToRGB(HyeThemeColor(tcNegative)), PixelAt(Section, 1, 50));
  AssertTrue('longe do canto', PixelAt(Section, 1, 4) <> ColorToRGB(HyeThemeColor(tcNegative)));
  FTheme.ThemeName := 'Grafite';
  AssertEquals('acompanha', HyeThemeColor(tcNegative), Section.AccentColor);
  Section.AccentColor := clFuchsia;
  FTheme.ThemeName := 'Azul';
  AssertEquals('a do programador fica', clFuchsia, Section.AccentColor);
  FreeAndNil(FTheme);
  Pump(2);
  AssertEquals('sem tema', ColorToRGB(clFuchsia), PixelAt(Section, 1, 50));
  Section.SetBounds(10, 10, 3, 3);   // sem lugar para ele
  Pump(2);
end;

{ ---------------------------------------------------------------- Abas }

procedure TTestThemeLooks.TabsHidden;
begin
  NewTabs;
  AssertFalse(FPages.ShowTabs);
  AssertEquals(0, FPages.ActivePageIndex);
  AssertTrue('a página continua visível', FPages.ActivePage.IsVisible);
  AssertEquals(0, FBar.TabRect(0).Left);
  AssertEquals('lado a lado', FBar.TabRect(0).Right, FBar.TabRect(1).Left);
  AssertEquals(1, FBar.PageAt(FBar.TabRect(1).Left, 5));
  AssertEquals(-1, FBar.PageAt(FBar.Width - 1, 5));
end;

// Sem a moldura do Windows.
procedure TTestThemeLooks.TabsPageFillsControl;
begin
  NewTabs;
  Application.Idle(False);
  Pump(2);
  AssertEquals(FPages.Width, FPages.Pages[0].Width);
  AssertEquals(FPages.Height, FPages.Pages[0].Height);
  FBar.PageControl := nil;
  Pump(2);
  AssertTrue('a moldura volta', FPages.Pages[0].Width < FPages.Width);
  AssertEquals(clDefault, FPages.Pages[0].Color);
end;

procedure TTestThemeLooks.TabsPageColor;
begin
  NewTabs;
  FPages.Pages[1].Color := clYellow;
  FTheme.ApplyTo(FForm);
  Application.Idle(False);
  AssertEquals(HyeThemeColor(tcBackground), FPages.Pages[0].Color);
  AssertEquals('e é a que aparece', HyeThemeColor(tcBackground), PixelAt(FPages.Pages[0], 20, 20));
  FTheme.ThemeName := 'Verde';
  Application.Idle(False);
  AssertEquals(HyeThemeColor(tcBackground), FPages.Pages[0].Color);
  AssertEquals('a escolhida fica', clYellow, FPages.Pages[1].Color);
  FTheme.Active := False;
  Application.Idle(False);
  AssertEquals(ColorToRGB(clBtnFace), FPages.Pages[0].Color);
  FTheme.Active := True;
  Application.Idle(False);
  AssertEquals(HyeThemeColor(tcBackground), FPages.Pages[0].Color);
end;

procedure TTestThemeLooks.TabsHandleRecreated;
begin
  NewTabs;
  RecreateWnd(FPages);
  Application.Idle(False);
  Pump(2);
  AssertFalse(FPages.ShowTabs);
  AssertEquals(FPages.Width, FPages.Pages[0].Width);
  ClickTab(1);
  AssertEquals(1, FPages.ActivePageIndex);
end;

procedure TTestThemeLooks.TabsBackWhenUnlinked;
begin
  NewTabs;
  FBar.PageControl := nil;
  AssertTrue(FPages.ShowTabs);
  AssertEquals(-1, FBar.PageAt(5, 5));
  Pump;
end;

procedure TTestThemeLooks.TabsBackWhenBarFreed;
begin
  NewTabs;
  FreeAndNil(FBar);
  AssertTrue(FPages.ShowTabs);
  Pump;
end;

procedure TTestThemeLooks.TabsClick;
begin
  NewTabs;
  ClickTab(2);
  AssertEquals(2, FPages.ActivePageIndex);
  AssertEquals(1, FChanges);
  AssertTrue(FPages.Pages[2].IsVisible);
  ClickTab(2);
  AssertEquals('a mesma não avisa', 1, FChanges);
end;

procedure TTestThemeLooks.TabsChangingVeto;
begin
  NewTabs;
  FAllow := False;
  ClickTab(1);
  AssertEquals(0, FPages.ActivePageIndex);
  AssertEquals(0, FChanges);
end;

procedure TTestThemeLooks.TabsChangeOnSetIndexOnce;
begin
  NewTabs;
  FPages.Options := FPages.Options + [nboDoChangeOnSetIndex];
  ClickTab(1);
  AssertEquals(1, FPages.ActivePageIndex);
  AssertEquals('um aviso só', 1, FChanges);
end;

procedure TTestThemeLooks.TabsByCode;
var
  R: TRect;
begin
  NewTabs;
  R := FBar.TabRect(3);
  FPages.ActivePageIndex := 3;
  AssertEquals('por código não avisa', 0, FChanges);
  Application.Idle(False);
  Pump(2);
  AssertEquals(HyeThemeColor(tcHighlight), PixelAt(FBar, (R.Left + R.Right) div 2, FBar.Height - 2));
  FPages.Pages[0].Caption := 'Um nome bem mais comprido';
  AssertTrue(FBar.TabRect(3).Left > R.Left);
end;

procedure TTestThemeLooks.TabsHiddenPageSkipped;
begin
  NewTabs;
  FPages.Pages[1].TabVisible := False;
  AssertTrue(FBar.TabRect(1).IsEmpty);
  AssertEquals(2, FBar.PageAt(FBar.TabRect(0).Right + 1, 5));
  Press(VK_RIGHT);
  AssertEquals('pula a escondida', 2, FPages.ActivePageIndex);
  AssertFalse('as originais não voltam', FPages.ShowTabs);
end;

procedure TTestThemeLooks.TabsKeyboard;
begin
  NewTabs;
  Press(VK_LEFT);
  AssertEquals(0, FPages.ActivePageIndex);
  Press(VK_END);
  AssertEquals(3, FPages.ActivePageIndex);
  Press(VK_RIGHT);
  AssertEquals(3, FPages.ActivePageIndex);
  Press(VK_HOME);
  AssertEquals(0, FPages.ActivePageIndex);
  Press(VK_RIGHT);
  AssertEquals(1, FPages.ActivePageIndex);
  AssertEquals(3, FChanges);
  AssertTrue('entra no Tab', FBar.TabStop);
end;

procedure TTestThemeLooks.TabsFocusOnlyByKeyboard;
var
  Edit: TEdit;
  Keys, NoKeys: TKeyboardState;
begin
  Edit := TEdit.Create(FForm);
  Edit.Align := alBottom;
  Edit.Parent := FForm;
  NewTabs;
  FBar.SetFocus;
  AssertTrue('a barra tem o foco', FBar.Focused);
  AssertFalse('ao abrir a tela ou por código', FocusShown);
  ClickTab(2);
  AssertFalse('depois do clique', FocusShown);
  Press(VK_LEFT);
  AssertTrue('seta', FocusShown);
  ClickTab(3);
  AssertFalse('clique depois da seta', FocusShown);
  Edit.SetFocus;
  NoKeys := Default(TKeyboardState);
  GetKeyboardState(NoKeys);
  Keys := NoKeys;
  Keys[VK_TAB] := $80;
  SetKeyboardState(Keys);
  try
    FBar.SetFocus;
  finally
    SetKeyboardState(NoKeys);
  end;
  AssertTrue('Tab', FocusShown);
  FTheme.ThemeName := 'Verde';
  AssertTrue('com tema', FocusShown);
  Edit.SetFocus;
  AssertFalse('sem o foco', FocusShown);
end;

procedure TTestThemeLooks.TabsShrink;
begin
  NewTabs;
  FForm.Width := 180;
  Pump(2);
  AssertTrue(FBar.TabRect(3).Right <= FBar.ClientWidth);
  AssertFalse(FBar.TabRect(3).IsEmpty);
end;

procedure TTestThemeLooks.TabsBarFreedInOnChange;
begin
  NewTabs;
  FPages.OnChange := @PagesFreeBar;
  ClickTab(1);
  Pump;
  AssertEquals(1, FChanges);
  AssertNull(FForm.FindComponent('Barra'));
  AssertTrue(FPages.ShowTabs);
end;

procedure TTestThemeLooks.TabsPagesFreedFirst;
begin
  NewTabs;
  FreeAndNil(FPages);
  AssertNull(FBar.PageControl);
  Pump;
  Press(VK_RIGHT);
end;

procedure TTestThemeLooks.TabsEmpty;
begin
  NewTabs;
  while FPages.PageCount > 0 do
    FPages.Pages[0].Free;
  Application.Idle(False);
  Pump(2);
  Press(VK_RIGHT);
  Press(VK_END);
  AssertEquals(-1, FBar.PageAt(5, 5));
end;

procedure TTestThemeLooks.TabsStreamed;
var
  Stream: TMemoryStream;
  Other: TForm;
begin
  NewTabs;
  FBar.PageControl := nil;
  FPages.OnChange := nil;
  FPages.OnChanging := nil;
  FBar.PageControl := FPages;
  FPages.ShowTabs := True;   // como o designer grava
  Stream := TMemoryStream.Create;
  Other := TForm.CreateNew(nil);
  try
    Stream.WriteComponent(FForm);
    Stream.Position := 0;
    Stream.ReadComponent(Other);
    AssertFalse(TPageControl(Other.FindComponent('Paginas')).ShowTabs);
    AssertEquals(4, TPageControl(Other.FindComponent('Paginas')).PageCount);
  finally
    Other.Free;
    Stream.Free;
  end;
end;

procedure TTestThemeLooks.TabsFollowTheme;
var
  X: Integer;
begin
  NewTabs;
  X := FBar.TabRect(0).Right div 2;
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcHighlight), PixelAt(FBar, X, FBar.Height - 2));
  FTheme.Active := False;
  AssertEquals(ColorToRGB(clHighlight), PixelAt(FBar, X, FBar.Height - 2));
end;

{ Uma tela cheia de controles presos às bordas, com abas dentro de abas. Com as páginas quase sem altura,
  eles trocam de lugar sem parar, e a LCL desiste com "loop detected". }

procedure TTestThemeLooks.AppException(Sender: TObject; E: Exception);
begin
  if FLayoutError = '' then
    FLayoutError := E.ClassName + ': ' + E.Message;
end;

// Reparte a largura entre os quatro cartões, como fazem as telas.
procedure TTestThemeLooks.RowResize(Sender: TObject);
var
  Row: TPanel;
  I, Room: Integer;
begin
  Row := TPanel(Sender);
  Room := Row.ClientWidth - 30;
  for I := 0 to Row.ControlCount - 1 do
  begin
    Row.Controls[I].BorderSpacing.Right := 10 * Ord(I < Row.ControlCount - 1);
    Row.Controls[I].Width := Max(60, Room div 4);
    Row.Controls[I].Invalidate;
  end;
end;

procedure TTestThemeLooks.NewCrowdedForm;

  function Add(AClass: TControlClass; AParent: TWinControl; AAlign: TAlign; ASize, ALeft, ATop: Integer): TControl;
  begin
    Result := AClass.Create(FForm);
    Result.Align := AAlign;
    if AAlign in [alTop, alBottom] then
      Result.SetBounds(ALeft, ATop, 1100, ASize)
    else
      Result.SetBounds(ALeft, ATop, ASize, 300);
    Result.Parent := AParent;
  end;

  function AddTabs(AParent: TWinControl; const ACaptions: array of string): TPageControl;
  var
    Bar: THyeTabBar;
    Page: TTabSheet;
    I: Integer;
  begin
    Result := TPageControl.Create(FForm);
    Result.Parent := AParent;
    Result.Align := alClient;
    Result.BorderSpacing.Around := 4;
    for I := 0 to High(ACaptions) do
    begin
      Page := Result.AddTabSheet;
      Page.Caption := ACaptions[I];
    end;
    Bar := THyeTabBar(Add(THyeTabBar, AParent, alTop, 36, 0, 0));
    Bar.BorderSpacing.Left := 8;
    Bar.BorderSpacing.Right := 8;
    Bar.PageControl := Result;
  end;

var
  Outer, Inner: TPageControl;
  Page: TTabSheet;
  Row: TPanel;
  Section: THyeSectionPanel;
  I: Integer;
begin
  Application.OnException := @AppException;
  FLayoutError := '';
  FForm.SetBounds(40, 40, 1166, 760);
  Add(TPanel, FForm, alTop, 64, 0, 0);
  Outer := AddTabs(FForm, ['Um', 'Dois']);
  // As telas ficam em forms embutidos nas páginas.
  FFrameForm := TForm.CreateNew(FForm);
  FFrameForm.BorderStyle := bsNone;
  FFrameForm.SetBounds(0, 0, 1150, 600);
  Inner := AddTabs(FFrameForm, ['Três', 'Quatro']);
  Page := Inner.Pages[0];

  Row := TPanel(Add(TPanel, Page, alTop, 64, 4, 4));
  Row.BevelOuter := bvNone;
  Row.BorderSpacing.Around := 4;
  for I := 0 to 3 do
    Add(TPanel, Row, alLeft, 220, I * 221, 0);
  Section := THyeSectionPanel(Add(THyeSectionPanel, Page, alRight, 540, 590, 66));
  Section.BorderSpacing.Right := 4;
  Section.Caption := 'Direita';
  Add(TDBGrid, Section, alClient, 500, 0, 0);
  TSplitter(Add(TSplitter, Page, alRight, 6, 584, 66)).ResizeAnchor := akRight;
  Add(TDBGrid, Page, alClient, 580, 4, 66).BorderSpacing.Left := 4;
  with TLabel(Add(TLabel, Page, alBottom, 34, 8, 530)) do
  begin
    AutoSize := False;
    BorderSpacing.Left := 8;
    BorderSpacing.Right := 8;
  end;
  Section := THyeSectionPanel(Add(THyeSectionPanel, Page, alBottom, 170, 4, 360));
  Section.BorderSpacing.Left := 4;
  Section.BorderSpacing.Right := 4;
  Section.Caption := 'Embaixo';
  Add(TDBGrid, Section, alClient, 1100, 0, 0);
  FSplitter := TSplitter(Add(TSplitter, Page, alBottom, 6, 0, 354));
  FSplitter.ResizeAnchor := akBottom;
  Row.OnResize := @RowResize;

  FFrameForm.Parent := Outer.Pages[0];
  FFrameForm.Align := alClient;
  FFrameForm.Visible := True;
  FForm.Show;
  Pump(5);
  Application.Idle(False);
  Pump(3);
  CheckLayout('ao abrir');
end;

procedure TTestThemeLooks.CheckLayout(const AWhere: string);
begin
  AssertEquals(AWhere, '', FLayoutError);
end;

procedure TTestThemeLooks.SetState(AState: TWindowState);
begin
  FForm.WindowState := AState;
  Pump(5);
  Application.Idle(False);
end;

procedure TTestThemeLooks.TabsMaximizedMinimized;
var
  I: Integer;
begin
  NewCrowdedForm;
  for I := 1 to 3 do
  begin
    SetState(wsMaximized);
    CheckLayout('maximizar');
    SetState(wsMinimized);
    CheckLayout('minimizar');
    SetState(wsMaximized);
    CheckLayout('restaurar');
  end;
end;

procedure TTestThemeLooks.TabsMinimized;
var
  I, Before: Integer;
begin
  NewCrowdedForm;
  Before := FSplitter.Top;
  for I := 1 to 3 do
  begin
    SetState(wsMinimized);
    CheckLayout('minimizar');
    SetState(wsNormal);
    CheckLayout('restaurar');
  end;
  AssertEquals('nada saiu do lugar', Before, FSplitter.Top);
end;

procedure TTestThemeLooks.TabsShrunkSlowly;
begin
  NewCrowdedForm;
  while FForm.Height > 200 do
  begin
    FForm.Height := FForm.Height - 7;
    Pump(1);
    CheckLayout('altura ' + IntToStr(FForm.Height));
  end;
  FForm.Height := 760;
  Pump(2);
  while FForm.Width > 260 do
  begin
    FForm.Width := FForm.Width - 23;
    Pump(1);
    CheckLayout('largura ' + IntToStr(FForm.Width));
  end;
  FForm.Width := 1166;
  Pump(2);
  CheckLayout('de volta');
end;

procedure TTestThemeLooks.TabsSplitterThenMinimized;
begin
  NewCrowdedForm;
  FSplitter.MoveSplitter(-240);
  Pump(3);
  CheckLayout('separador');
  SetState(wsMinimized);
  CheckLayout('minimizar');
  SetState(wsNormal);
  CheckLayout('restaurar');
  SetState(wsMaximized);
  SetState(wsMinimized);
  SetState(wsMaximized);
  CheckLayout('maximizado');
end;

{ ---------------------------------------------------------------- Grade }

procedure TTestThemeLooks.GridDressed;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  FTheme.StyleGrid(Grid);
  AssertEquals(HyeThemeColor(tcHeader), Grid.FixedColor);
  AssertEquals(HyeThemeColor(tcZebra), Grid.AlternateColor);
  AssertEquals(HyeThemeColor(tcSelection), Grid.SelectedColor);
  AssertEquals(25, Grid.RowHeights[1]);
  AssertFalse(goVertLine in Grid.Options);
  FTheme.StyleGrid(Grid);
  AssertEquals('uma vez por grade', 1, Grid.ComponentCount);
end;

procedure TTestThemeLooks.GridFollows;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  FTheme.StyleGrid(Grid);
  FTheme.ApplyTo(FForm);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcHeader), Grid.FixedColor);
  AssertEquals(HyeThemeColor(tcZebra), Grid.AlternateColor);
  AssertEquals(HyeThemeColor(tcSelection), Grid.SelectedColor);
  AssertEquals(HyeThemeColor(tcText), Grid.Font.Color);
  FTheme.Active := False;
  FTheme.ThemeName := 'Grafite';
  FTheme.Active := True;
  AssertEquals('desligado e ligado de novo', HyeThemeColor(tcHeader), Grid.FixedColor);
end;

procedure TTestThemeLooks.GridKeepsOwnColor;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  FTheme.StyleGrid(Grid);
  Grid.SelectedColor := clYellow;
  FTheme.ThemeName := 'Verde';
  AssertEquals(clYellow, Grid.SelectedColor);
end;

procedure TTestThemeLooks.GridSelectedText;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  Grid.OnPrepareCanvas := @GridPrepare;
  FTheme.StyleGrid(Grid);
  Grid.Options := Grid.Options + [goRowSelect];
  ShowForm;
  Grid.Repaint;
  AssertEquals('legível sobre a seleção clara', HyeThemeColor(tcText), FInk);
end;

procedure TTestThemeLooks.GridPrepareStillRuns;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  Grid.OnPrepareCanvas := @GridPrepare;
  FTheme.StyleGrid(Grid);
  ShowForm;
  Grid.Repaint;
  AssertTrue(FPrepared > 0);
end;

// Vestida com o tema desligado, a grade fica no Azul e entra no tema quando ele liga.
procedure TTestThemeLooks.GridBeforeTheme;
var
  Grid: TStringGrid;
begin
  FreeAndNil(FTheme);
  FTheme := THyeTheme.Create(nil);
  FTheme.Active := False;
  Grid := NewGrid;
  FTheme.StyleGrid(Grid);
  FTheme.ThemeName := 'Verde';
  FTheme.Active := True;
  AssertEquals(HyeThemeColor(tcHeader), Grid.FixedColor);
end;

procedure TTestThemeLooks.GridFreed;
var
  Grid: TStringGrid;
begin
  Grid := NewGrid;
  FTheme.StyleGrid(Grid);
  ShowForm;
  Grid.Free;
  FTheme.ThemeName := 'Verde';
end;

procedure TTestThemeLooks.DBGridDressed;
var
  Data: TBufDataset;
  Source: TDataSource;
  Grid: TDBGrid;
begin
  Data := TBufDataset.Create(FForm);
  Data.FieldDefs.Add('NOME', ftString, 30);
  Data.CreateDataset;
  Data.AppendRecord(['Um']);
  Data.AppendRecord(['Dois']);
  Source := TDataSource.Create(FForm);
  Source.DataSet := Data;
  Grid := TDBGrid.Create(FForm);
  Grid.Parent := FForm;
  Grid.SetBounds(0, 0, 300, 200);
  Grid.DataSource := Source;
  Grid.Options := Grid.Options + [dgRowSelect];
  Grid.OnPrepareCanvas := @GridPrepareDB;
  FTheme.StyleGrid(Grid);
  AssertFalse(dgIndicator in Grid.Options);
  AssertFalse(dgColLines in Grid.Options);
  AssertTrue(dgRowSelect in Grid.Options);
  ShowForm;
  Grid.Repaint;
  AssertTrue('o evento da tela continua', FPrepared > 0);
  AssertEquals(HyeThemeColor(tcText), FInk);
  FTheme.ThemeName := 'Verde';
  AssertEquals(HyeThemeColor(tcHeader), Grid.FixedColor);
  Data.Close;
  AssertTrue('barras só quando precisa', Grid.ScrollBars = ssAutoBoth);
end;

{ ---------------------------------------------------------------- Ícones }

// A maior opacidade e a cor nesse ponto.
function IconColor(AImages: TImageList; AIndex: Integer): TColor;
var
  Bmp: TBitmap;
  X, Y: Integer;
  P: PByte;
  Best: Byte;
begin
  Result := clNone;
  Best := 0;
  Bmp := TBitmap.Create;
  try
    AImages.GetBitmap(AIndex, Bmp);
    for Y := 0 to Bmp.Height - 1 do
    begin
      P := Bmp.ScanLine[Y];
      for X := 0 to Bmp.Width - 1 do
        if P[X * 4 + 3] > Best then
        begin
          Best := P[X * 4 + 3];
          Result := RGBToColor(P[X * 4 + 2], P[X * 4 + 1], P[X * 4]);
        end;
    end;
  finally
    Bmp.Free;
  end;
end;

function Near(A, B: TColor): Boolean;
begin
  Result := (Abs(Red(A) - Red(B)) < 40) and (Abs(Green(A) - Green(B)) < 40) and (Abs(Blue(A) - Blue(B)) < 40);
end;

procedure TTestThemeLooks.IconsFollow;
var
  Images: TImageList;
begin
  Images := TImageList.Create(FForm);
  FTheme.FillIcons(Images, [$E72C, $E749], tcNegative);
  AssertEquals(2, Images.Count);
  AssertTrue('cor do papel', Near(HyeThemeColor(tcNegative), IconColor(Images, 0)));
  FTheme.FillIcons(Images, [$E72C, $E749, $E716], tcCredit);
  FTheme.ThemeName := 'Verde';
  AssertEquals('a troca mantém os ícones', 3, Images.Count);
  AssertTrue('e muda a cor', Near(HyeThemeColor(tcCredit), IconColor(Images, 2)));
end;

procedure TTestThemeLooks.IconsRefilled;
var
  Images: TImageList;
begin
  Images := TImageList.Create(FForm);
  FTheme.FillIcons(Images, [$E72C, $E749]);
  FTheme.FillIcons(Images, [$E72C]);
  AssertEquals(1, Images.Count);
  AssertEquals(1, Images.ComponentCount);
  FTheme.FillIcons(Images, []);
  AssertEquals(0, Images.Count);
end;

procedure TTestThemeLooks.IconsScaled;
var
  Images: TImageList;
begin
  Images := TImageList.Create(FForm);
  Images.Scaled := True;
  FTheme.FillIcons(Images, [$E72C, $E749]);
  AssertEquals(2, Images.Count);
  AssertEquals(3, Images.ResolutionCount);
  FTheme.ThemeName := 'Verde';
  AssertEquals(2, Images.Count);
  AssertEquals(3, Images.ResolutionCount);
end;

procedure TTestThemeLooks.IconsListFreed;
var
  Images: TImageList;
begin
  Images := TImageList.Create(nil);
  FTheme.FillIcons(Images, [$E72C]);
  Images.Free;
  FTheme.ThemeName := 'Verde';
end;

initialization
  RegisterClasses([THyeSectionPanel, THyeTabBar, TPageControl, TTabSheet]);
  RegisterTest(TTestThemeLooks);
end.
