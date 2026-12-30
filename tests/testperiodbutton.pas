unit TestPeriodButton;

{ THyePeriodButton com os campos de data: ligação, menu, limpeza, limites e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Graphics, ExtCtrls, Menus, EditBtn, DateTimePicker, TypInfo, Translations,
  testregistry, HyeTestCase, HyePeriodButton;

type

  { TTestPeriodButton }

  TTestPeriodButton = class(THyeTestCase)
  private
    FButton: THyePeriodButton;
    FPicker1, FPicker2: TDateTimePicker;
    FEdit1, FEdit2: TDateEdit;
    FSelected, FCleared: Integer;
    FLastStart, FLastEnd: TDate;
    FChanges: string;
    procedure FieldChange(Sender: TObject);
    procedure FieldChecked(Sender: TObject);
    function MenuText: string;
    procedure AssignWrongPeriod;
    procedure AddWrongPeriod;
    procedure PeriodSelected(Sender: TObject; APeriod: TPeriodType; AStart, AEnd: TDate);
    procedure DatesCleared(Sender: TObject);
    procedure LinkPickers;
    procedure LinkEdits;
    procedure LinkPanel;
    function Menu: TPopupMenu;
    function MenuItem(const ACaption: string): TMenuItem;
    function CheckedItems: string;
    function VisibleItems: Integer;
    procedure CheckAllPeriods;
    procedure CheckClearing;
    procedure CheckLimits;
    procedure RecreateButton;
  protected
    procedure SetUp; override;
  published
    procedure Defaults;
    procedure PeriodsOnPickers;
    procedure PeriodsOnEdits;
    procedure PickerWithTime;
    procedure WithoutFields;
    procedure MenuFutureAndClear;
    procedure MenuChecksPeriod;
    procedure ClearPickers;
    procedure ClearEdits;
    procedure TypedDate;
    procedure ErasedFieldIsEmpty;
    procedure EditDefaultToday;
    procedure RefusesOtherControls;
    procedure FreedFieldIsReleased;
    procedure Streaming;
    procedure GlyphNotStored;
    procedure UserGlyphBeforeShowing;
    procedure UserGlyphAfterShowing;
    procedure UserGlyphEditedInPlace;
    procedure GlyphClearedReturnsCalendar;
    procedure IconColorRedraws;
    procedure ErasedFieldWithoutAllowClear;
    procedure ZeroClearsPicker;
    procedure ZeroClearsEdit;
    procedure ZeroWithoutFields;
    procedure PickerLimits;
    procedure EditLimits;
    procedure EditOneSidedLimit;
    procedure PeriodOutsideLimits;
    procedure GlyphFollowsDPI;
    procedure MenuPeriodsChosen;
    procedure MenuWithoutLooseLines;
    procedure MenuFutureInList;
    procedure MenuRefusesUnknown;
    procedure PickerCheckBox;
    procedure FieldsNotifyChange;
    procedure IconColorKeepsImages;
    procedure Translated;
  end;

implementation

type
  TFormAccess = class(TForm);

procedure TTestPeriodButton.SetUp;
begin
  inherited SetUp;
  FSelected := 0;
  FCleared := 0;
  FChanges := '';
  FButton := THyePeriodButton.Create(FForm);
  FButton.Name := 'Botao';
  FButton.Parent := FForm;
  FButton.OnPeriodSelected := @PeriodSelected;
  FButton.OnDatesCleared := @DatesCleared;

  FPicker1 := TDateTimePicker.Create(FForm);
  FPicker1.Name := 'Picker1';
  FPicker1.Parent := FForm;
  FPicker1.Top := 40;
  FPicker2 := TDateTimePicker.Create(FForm);
  FPicker2.Name := 'Picker2';
  FPicker2.Parent := FForm;
  FPicker2.Top := 70;
  FEdit1 := TDateEdit.Create(FForm);
  FEdit1.Name := 'Edit1';
  FEdit1.Parent := FForm;
  FEdit1.Top := 100;
  FEdit1.DateOrder := doDMY;     // com máscara, como nas aplicações
  FEdit2 := TDateEdit.Create(FForm);
  FEdit2.Name := 'Edit2';
  FEdit2.Parent := FForm;
  FEdit2.Top := 130;
  FForm.Show;
  Pump;
end;

procedure TTestPeriodButton.PeriodSelected(Sender: TObject; APeriod: TPeriodType; AStart, AEnd: TDate);
begin
  Inc(FSelected);
  FLastStart := AStart;
  FLastEnd := AEnd;
end;

procedure TTestPeriodButton.DatesCleared(Sender: TObject);
begin
  Inc(FCleared);
end;

procedure TTestPeriodButton.LinkPickers;
begin
  FButton.StartDatePicker := FPicker1;
  FButton.EndDatePicker := FPicker2;
end;

procedure TTestPeriodButton.LinkEdits;
begin
  FButton.StartDatePicker := FEdit1;
  FButton.EndDatePicker := FEdit2;
end;

procedure TTestPeriodButton.LinkPanel;
begin
  FButton.StartDatePicker := TPanel.Create(FForm);
end;

function TTestPeriodButton.Menu: TPopupMenu;
var
  I: Integer;
begin
  for I := 0 to FButton.ComponentCount - 1 do
    if FButton.Components[I] is TPopupMenu then
      Exit(TPopupMenu(FButton.Components[I]));
  Result := nil;
end;

function TTestPeriodButton.MenuItem(const ACaption: string): TMenuItem;
begin
  Menu.OnPopup(Menu);
  Result := Menu.Items.Find(ACaption);
  AssertNotNull('item de menu ' + ACaption, Result);
end;

// Prepara o menu como se ele fosse abrir.
function TTestPeriodButton.CheckedItems: string;
var
  I: Integer;
begin
  Menu.OnPopup(Menu);
  Result := '';
  for I := 0 to Menu.Items.Count - 1 do
    if Menu.Items[I].Checked then
      Result := Result + Menu.Items[I].Caption + ';';
end;

function TTestPeriodButton.VisibleItems: Integer;
var
  I: Integer;
begin
  Menu.OnPopup(Menu);
  Result := 0;
  for I := 0 to Menu.Items.Count - 1 do
    if Menu.Items[I].Visible and not Menu.Items[I].IsLine then
      Inc(Result);
end;

procedure TTestPeriodButton.Defaults;
begin
  AssertFalse('ShowFuturePeriods', FButton.ShowFuturePeriods);
  AssertFalse('AllowClear', FButton.AllowClear);
  AssertEquals('itens no menu', 24, VisibleItems);
  AssertEquals('sem legenda no botão', '', FButton.Caption);
end;

procedure TTestPeriodButton.CheckAllPeriods;
var
  Period: TPeriodType;
  R: TDateRange;
  Count: Integer;
begin
  Count := 0;
  for Period := Low(TPeriodType) to High(TPeriodType) do
  begin
    FButton.ApplyPeriod(Period);
    if Period in [ptSeparator1, ptSeparator2, ptSeparator4, ptSeparator5, ptSeparator6] then
      Continue;
    Inc(Count);
    R := THyePeriodButton.PeriodRange(Period, Date);
    AssertEquals('início do período ' + IntToStr(Ord(Period)), R.DataInicio, FButton.StartDate);
    AssertEquals('fim do período ' + IntToStr(Ord(Period)), R.DataFim, FButton.EndDate);
    AssertEquals('início no evento', R.DataInicio, FLastStart);
    AssertEquals('fim no evento', R.DataFim, FLastEnd);
  end;
  AssertEquals('um evento por período, nenhum em separador', Count, FSelected);
end;

procedure TTestPeriodButton.PeriodsOnPickers;
begin
  LinkPickers;
  CheckAllPeriods;
  AssertEquals('campo final', FButton.EndDate, FPicker2.Date);
end;

procedure TTestPeriodButton.PeriodsOnEdits;
begin
  LinkEdits;
  CheckAllPeriods;
  AssertEquals('campo final', FButton.EndDate, FEdit2.Date);
end;

procedure TTestPeriodButton.PickerWithTime;
begin
  FPicker1.Kind := dtkDateTime;
  FPicker2.Kind := dtkDateTime;
  LinkPickers;
  FButton.ApplyPeriod(ptMesAtual);
  AssertEquals('hora inicial', '00:00:00', FormatDateTime('hh:nn:ss', FPicker1.DateTime));
  AssertEquals('hora final', '23:59:59', FormatDateTime('hh:nn:ss', FPicker2.DateTime));
  AssertEquals('EndDate sem hora', 0, Frac(FButton.EndDate));
end;

procedure TTestPeriodButton.WithoutFields;
begin
  FButton.ApplyPeriod(ptOntem);
  AssertEquals('início', Date - 1, FButton.StartDate);
  FButton.ClearEndDate;
  AssertEquals('fim limpo', 0, FButton.EndDate);
  AssertEquals('início mantido', Date - 1, FButton.StartDate);
end;

procedure TTestPeriodButton.MenuFutureAndClear;
begin
  FButton.ShowFuturePeriods := True;
  AssertEquals('com futuros', 30, VisibleItems);
  FButton.AllowClear := True;
  AssertEquals('com limpar', 33, VisibleItems);
  FButton.ShowFuturePeriods := False;
  FButton.AllowClear := False;
  AssertEquals('de volta ao padrão', 24, VisibleItems);
end;

procedure TTestPeriodButton.MenuChecksPeriod;
begin
  LinkPickers;
  MenuItem('Mês atual').Click;
  AssertEquals('marcado', 'Mês atual;', CheckedItems);
  FButton.ApplyPeriod(ptAmanha);
  AssertEquals('futuro escondido não é marcado', '', CheckedItems);
  FButton.ShowFuturePeriods := True;
  AssertEquals('futuro visível', 'Amanhã;', CheckedItems);
end;

procedure TTestPeriodButton.CheckClearing;
begin
  FButton.AllowClear := True;
  FButton.ApplyPeriod(ptHoje);
  FSelected := 0;
  MenuItem('Limpar data inicial').Click;
  AssertEquals('início limpo', 0, FButton.StartDate);
  AssertEquals('fim mantido', Date, FButton.EndDate);
  AssertEquals('nada marcado', '', CheckedItems);
  AssertFalse('já está limpa', MenuItem('Limpar data inicial').Enabled);
  AssertTrue('ainda dá para limpar', MenuItem('Limpar as duas datas').Enabled);
  MenuItem('Limpar as duas datas').Click;
  AssertEquals('fim limpo', 0, FButton.EndDate);
  AssertEquals('OnDatesCleared', 2, FCleared);
  AssertEquals('OnPeriodSelected não dispara', 0, FSelected);
  FButton.ApplyPeriod(ptHoje);
  AssertEquals('aplica depois de limpar', Date, FButton.StartDate);
end;

procedure TTestPeriodButton.ClearPickers;
begin
  LinkPickers;
  CheckClearing;
  FButton.ClearDates;
  AssertTrue('campos vazios', FPicker1.DateIsNull and FPicker2.DateIsNull);
end;

procedure TTestPeriodButton.ClearEdits;
begin
  LinkEdits;
  CheckClearing;
  FButton.ClearDates;
  AssertEquals('campo vazio', '', FEdit2.Text);
end;

procedure TTestPeriodButton.TypedDate;
begin
  LinkEdits;
  FEdit1.Date := EncodeDate(2026, 3, 5);
  AssertEquals('data do TDateEdit', EncodeDate(2026, 3, 5), FButton.StartDate);
  FButton.StartDatePicker := FPicker1;
  FPicker1.Date := EncodeDate(2026, 4, 6);
  AssertEquals('data do TDateTimePicker', EncodeDate(2026, 4, 6), FButton.StartDate);
end;

procedure TTestPeriodButton.ErasedFieldIsEmpty;
begin
  FButton.AllowClear := True;
  LinkEdits;
  FButton.ApplyPeriod(ptHoje);
  FEdit1.Text := '  /  /    ';
  FEdit2.Text := '';
  AssertEquals('TDateEdit com máscara', 0, FButton.StartDate);
  AssertEquals('TDateEdit sem máscara', 0, FButton.EndDate);
  LinkPickers;
  FButton.ApplyPeriod(ptHoje);
  FPicker1.DateTime := NullDate;
  AssertEquals('TDateTimePicker', 0, FButton.StartDate);
end;

procedure TTestPeriodButton.EditDefaultToday;
begin
  LinkEdits;
  FEdit2.DefaultToday := True;
  FButton.ClearDates;
  AssertEquals('volta para hoje', Date, FButton.EndDate);
end;

procedure TTestPeriodButton.RefusesOtherControls;
begin
  LinkPickers;
  AssertException(EComponentError, @LinkPanel);
  AssertTrue('a ligação anterior continua', FButton.StartDatePicker = FPicker1);
end;

procedure TTestPeriodButton.FreedFieldIsReleased;
begin
  // O mesmo campo nas duas pontas, depois trocado em uma só.
  FButton.StartDatePicker := FPicker1;
  FButton.EndDatePicker := FPicker1;
  FButton.EndDatePicker := FEdit2;
  FreeAndNil(FPicker1);
  AssertNull('inicial', FButton.StartDatePicker);
  AssertTrue('final', FButton.EndDatePicker = FEdit2);
end;

// Grava o form inteiro e lê em outro, como no .lfm.
procedure TTestPeriodButton.Streaming;
var
  Stream: TMemoryStream;
  Copy: TForm;
  Button: THyePeriodButton;
begin
  FButton.StartDatePicker := FEdit1;
  FButton.EndDatePicker := FPicker2;
  FButton.AllowClear := True;
  FButton.ShowFuturePeriods := True;
  FButton.ApplyPeriod(ptOntem);
  FButton.MenuPeriods.CommaText := 'ptHoje,-,ptAnoAtual';
  // O destino não tem estes métodos.
  FButton.OnPeriodSelected := nil;
  FButton.OnDatesCleared := nil;
  Stream := TMemoryStream.Create;
  Copy := TForm.CreateNew(nil);
  try
    Stream.WriteComponent(FForm);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    Button := Copy.FindComponent('Botao') as THyePeriodButton;
    AssertTrue('início ligado ao novo form', Button.StartDatePicker = Copy.FindComponent('Edit1'));
    AssertTrue('fim ligado ao novo form', Button.EndDatePicker = Copy.FindComponent('Picker2'));
    AssertTrue('opções', Button.AllowClear and Button.ShowFuturePeriods);
    AssertEquals('menu', 'ptHoje,-,ptAnoAtual', Button.MenuPeriods.CommaText);
    // O TDateEdit não grava a própria data: só a do TDateTimePicker volta.
    AssertEquals('data', Date - 1, Button.EndDate);
    AssertFalse('a data do campo não é gravada no botão', IsStoredProp(FButton, 'StartDate'));
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestPeriodButton.GlyphNotStored;
begin
  AssertFalse('o botão tem o calendário', FButton.Glyph.Empty);
  AssertFalse('e não o grava', IsStoredProp(FButton, 'Glyph'));
end;

procedure SetGlyph(AButton: THyePeriodButton; ASize: Integer);
var
  Bitmap: TBitmap;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(ASize, ASize);
    AButton.Glyph := Bitmap;
  finally
    Bitmap.Free;
  end;
end;

procedure TTestPeriodButton.UserGlyphBeforeShowing;
var
  Button: THyePeriodButton;
begin
  Button := THyePeriodButton.Create(FForm);
  SetGlyph(Button, 20);
  Button.Parent := FForm;
  Pump;
  AssertEquals('mantém a imagem', 20, Button.Glyph.Width);
  AssertTrue('e a grava', IsStoredProp(Button, 'Glyph'));
end;

procedure TTestPeriodButton.UserGlyphAfterShowing;
begin
  SetGlyph(FButton, 20);
  AssertTrue('grava', IsStoredProp(FButton, 'Glyph'));
  RecreateButton;
  AssertEquals('mantém a imagem', 20, FButton.Glyph.Width);
end;

procedure TTestPeriodButton.RecreateButton;
begin
  FForm.BorderStyle := bsDialog;
  Pump;
end;

// É assim que o Object Inspector troca a imagem.
procedure TTestPeriodButton.UserGlyphEditedInPlace;
var
  Bitmap: TBitmap;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(20, 20);
    FButton.Glyph.Assign(Bitmap);
  finally
    Bitmap.Free;
  end;
  AssertTrue('grava', IsStoredProp(FButton, 'Glyph'));
  RecreateButton;
  AssertEquals('mantém a imagem', 20, FButton.Glyph.Width);
end;

procedure TTestPeriodButton.GlyphClearedReturnsCalendar;
begin
  SetGlyph(FButton, 20);
  FButton.Glyph.Clear;
  AssertFalse('vazio não é gravado', IsStoredProp(FButton, 'Glyph'));
  RecreateButton;
  AssertEquals('volta o calendário', 16, FButton.Glyph.Width);
  AssertFalse('que não é gravado', IsStoredProp(FButton, 'Glyph'));
end;

procedure TTestPeriodButton.IconColorRedraws;
begin
  FButton.IconColor := clRed;
  AssertEquals('cor nova', clRed, FButton.Glyph.Canvas.Pixels[1, 3]);
  FButton.IconColor := clBlue;
  AssertEquals('troca de cor', clBlue, FButton.Glyph.Canvas.Pixels[1, 3]);
  RecreateButton;
  AssertFalse('continua sendo o calendário', IsStoredProp(FButton, 'Glyph'));
end;

procedure TTestPeriodButton.ErasedFieldWithoutAllowClear;
begin
  LinkPickers;
  FButton.ApplyPeriod(ptHoje);
  FPicker1.DateTime := NullDate;
  AssertEquals('TDateTimePicker', 0, FButton.StartDate);
  AssertEquals('o outro campo continua', Date, FButton.EndDate);
  LinkEdits;
  FButton.ApplyPeriod(ptHoje);
  FEdit1.Text := '  /  /    ';
  AssertEquals('TDateEdit', 0, FButton.StartDate);
end;

procedure TTestPeriodButton.ZeroClearsPicker;
begin
  LinkPickers;
  FButton.ApplyPeriod(ptHoje);
  FButton.StartDate := 0;
  AssertTrue('esvazia o campo', FPicker1.DateIsNull);
  AssertEquals('OnDatesCleared é só para limpar', 0, FCleared);
end;

procedure TTestPeriodButton.ZeroClearsEdit;
begin
  LinkEdits;
  FButton.ApplyPeriod(ptHoje);
  FButton.EndDate := 0;
  AssertEquals('esvazia o campo', '', FEdit2.Text);
end;

procedure TTestPeriodButton.ZeroWithoutFields;
begin
  FButton.ApplyPeriod(ptHoje);
  FButton.StartDate := 0;
  AssertEquals('início', 0, FButton.StartDate);
  AssertEquals('fim', Date, FButton.EndDate);
end;

// Campos limitados de cinco dias atrás até hoje.
procedure TTestPeriodButton.CheckLimits;
begin
  FButton.ApplyPeriod(ptUltimos30Dias);
  AssertEquals('início no limite', Date - 5, FButton.StartDate);
  AssertEquals('fim dentro do limite', Date, FButton.EndDate);
  AssertEquals('início no evento', FButton.StartDate, FLastStart);
  AssertEquals('fim no evento', FButton.EndDate, FLastEnd);
  FButton.ApplyPeriod(ptProximos7Dias);
  AssertEquals('fim no limite', Date, FButton.EndDate);
  AssertEquals('fim no evento', FButton.EndDate, FLastEnd);
end;

procedure TTestPeriodButton.PickerLimits;
begin
  LinkPickers;
  FPicker1.MinDate := Date - 5;
  FPicker1.MaxDate := Date;
  FPicker2.MinDate := Date - 5;
  FPicker2.MaxDate := Date;
  CheckLimits;
end;

procedure TTestPeriodButton.EditLimits;
begin
  LinkEdits;
  FEdit1.MinDate := Date - 5;
  FEdit1.MaxDate := Date;
  FEdit2.MinDate := Date - 5;
  FEdit2.MaxDate := Date;
  CheckLimits;
end;

procedure TTestPeriodButton.EditOneSidedLimit;
begin
  LinkEdits;
  FEdit2.MaxDate := Date;
  FButton.ApplyPeriod(ptAmanha);
  AssertEquals('só com MaxDate', Date, FButton.EndDate);
  FEdit2.MaxDate := 0;
  FEdit2.MinDate := Date + 10;   // sem MaxDate, o TDateEdit não limita
  FButton.ApplyPeriod(ptOntem);
  AssertEquals('só com MinDate', Date - 1, FButton.EndDate);
end;

procedure TTestPeriodButton.PeriodOutsideLimits;
begin
  LinkPickers;
  FPicker1.MaxDate := Date - 10;
  FPicker2.MaxDate := Date - 10;
  FButton.ApplyPeriod(ptHoje);
  AssertEquals('início no limite', Date - 10, FButton.StartDate);
  AssertEquals('fim no limite', Date - 10, FButton.EndDate);
end;

procedure TTestPeriodButton.GlyphFollowsDPI;
var
  Before: Integer;
begin
  Before := FButton.Glyph.Width;
  FForm.AutoAdjustLayout(lapAutoAdjustForDPI, 96, 192, FForm.Width, FForm.Width * 2);
  TFormAccess(FForm).ScaleFontsPPI(192, 2);
  Pump;
  AssertEquals('cresce com a janela aberta', 2 * Before, FButton.Glyph.Width);
  AssertFalse('continua sendo o calendário', IsStoredProp(FButton, 'Glyph'));
  SetGlyph(FButton, 20);
  FForm.AutoAdjustLayout(lapAutoAdjustForDPI, 192, 96, FForm.Width, FForm.Width div 2);
  TFormAccess(FForm).ScaleFontsPPI(96, 0.5);
  AssertEquals('a imagem do usuário não muda', 20, FButton.Glyph.Width);
end;

procedure TTestPeriodButton.FieldChange(Sender: TObject);
begin
  FChanges := FChanges + TComponent(Sender).Name + '=' + DateToStr(FButton.StartDate) + ';';
end;

procedure TTestPeriodButton.FieldChecked(Sender: TObject);
begin
  FChanges := FChanges + 'caixa;';
end;

// O menu como aparece, com um traço no lugar das linhas.
function TTestPeriodButton.MenuText: string;
var
  I: Integer;
begin
  Menu.OnPopup(Menu);
  Result := '';
  for I := 0 to Menu.Items.Count - 1 do
    Result := Result + Menu.Items[I].Caption + ';';
end;

procedure TTestPeriodButton.MenuPeriodsChosen;
begin
  AssertFalse('o menu padrão não é gravado', IsStoredProp(FButton, 'MenuPeriods'));
  AssertEquals('mostra o padrão', 'ptHoje', FButton.MenuPeriods[0]);
  FButton.MenuPeriods.CommaText := 'ptMesAtual,-,PTHOJE,ptOntem';
  AssertTrue('a escolha é gravada', IsStoredProp(FButton, 'MenuPeriods'));
  AssertEquals('na ordem pedida', 'Mês atual;-;Hoje;Ontem;', MenuText);
  FButton.ApplyPeriod(ptAnoAtual);
  AssertEquals('fora do menu, ainda se aplica', 'Mês atual;-;Hoje;Ontem;', MenuText);
  FButton.MenuPeriods.Clear;
  AssertEquals('vazia volta ao padrão', 24, VisibleItems);
  AssertFalse('e não é gravada', IsStoredProp(FButton, 'MenuPeriods'));
end;

procedure TTestPeriodButton.MenuWithoutLooseLines;
begin
  FButton.MenuPeriods.CommaText := '-,ptHoje,-,-,ptHoje,-,ptOntem,-';
  AssertEquals('linhas só entre itens', 'Hoje;-;Ontem;', MenuText);
  FButton.AllowClear := True;
  AssertEquals('antes de limpar', 'Hoje;-;Ontem;-;Limpar data inicial;Limpar data final;Limpar as duas datas;', MenuText);
end;

procedure TTestPeriodButton.MenuFutureInList;
begin
  FButton.MenuPeriods.CommaText := 'ptHoje,ptAmanha';
  AssertEquals('futuro na lista não depende de ShowFuturePeriods', 'Hoje;Amanhã;', MenuText);
  FButton.ShowFuturePeriods := True;
  AssertEquals('sem repetir', 7, VisibleItems);
end;

procedure TTestPeriodButton.AssignWrongPeriod;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    List.Add('ptNaoExiste');
    FButton.MenuPeriods := List;
  finally
    List.Free;
  end;
end;

procedure TTestPeriodButton.AddWrongPeriod;
begin
  FButton.MenuPeriods.Add('ptNaoExiste');
end;

procedure TTestPeriodButton.MenuRefusesUnknown;
begin
  FButton.MenuPeriods.CommaText := 'ptHoje';
  AssertException(EComponentError, @AssignWrongPeriod);
  AssertEquals('fica a lista anterior', 'ptHoje', FButton.MenuPeriods.CommaText);
  AssertException(EComponentError, @AddWrongPeriod);
  AssertEquals('o menu continua', 'Hoje;', MenuText);
end;

procedure TTestPeriodButton.PickerCheckBox;
begin
  LinkPickers;
  FPicker1.ShowCheckBox := True;
  FButton.ApplyPeriod(ptHoje);
  FPicker1.Checked := False;
  AssertEquals('desmarcado é vazio', 0, FButton.StartDate);
  AssertEquals('nada marcado', '', CheckedItems);
  FButton.ApplyPeriod(ptOntem);
  AssertTrue('aplicar marca a caixa', FPicker1.Checked);
  AssertEquals('com a data', Date - 1, FButton.StartDate);
  FButton.ClearStartDate;
  AssertFalse('limpar desmarca', FPicker1.Checked);
end;

procedure TTestPeriodButton.FieldsNotifyChange;
begin
  FPicker1.OnChange := @FieldChange;
  FPicker1.OnCheckBoxChange := @FieldChecked;
  LinkPickers;
  FButton.ApplyPeriod(ptOntem);
  AssertEquals('TDateTimePicker', 'Picker1=' + DateToStr(Date - 1) + ';', FChanges);
  FButton.ApplyPeriod(ptOntem);
  AssertEquals('mesma data não avisa', 'Picker1=' + DateToStr(Date - 1) + ';', FChanges);
  AssertFalse('as opções do campo não mudam', dtpoDoChangeOnSetDateTime in FPicker1.Options);
  FChanges := '';
  FButton.ClearStartDate;
  AssertEquals('ao limpar', 'Picker1=' + DateToStr(0) + ';', FChanges);
  FChanges := '';
  FPicker1.ShowCheckBox := True;
  FPicker1.Checked := False;
  FChanges := '';
  FButton.ApplyPeriod(ptHoje);
  AssertEquals('a caixa vem antes', 'caixa;Picker1=' + DateToStr(Date) + ';', FChanges);
end;

procedure TTestPeriodButton.IconColorKeepsImages;
var
  Images: TImageList;
  Bitmap: TBitmap;
begin
  Images := TImageList.Create(nil);
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(4 * Images.Width, Images.Height);   // quatro imagens
    Images.AddSliced(Bitmap, 4, 1);
    FButton.Images := Images;
    FButton.ImageIndex := 2;
    FButton.HotImageIndex := 3;
    FButton.IconColor := clRed;
    AssertNull('mostra o calendário', FButton.Images);
    FButton.IconColor := clBlue;
    FButton.IconColor := clDefault;
    AssertTrue('volta a lista', FButton.Images = Images);
    AssertEquals('volta o índice', 2, FButton.ImageIndex);
    AssertEquals('e o do mouse', 3, FButton.HotImageIndex);
    FButton.IconColor := clRed;
  finally
    Bitmap.Free;
    Images.Free;
  end;
  FButton.IconColor := clDefault;
  AssertNull('lista destruída não volta', FButton.Images);
  AssertEquals('fica o calendário', 16, FButton.Glyph.Width);
  SetGlyph(FButton, 20);
  FButton.IconColor := clRed;
  AssertEquals('calendário no lugar do Glyph', 16, FButton.Glyph.Width);
  FButton.IconColor := clDefault;
  AssertEquals('o Glyph volta', 20, FButton.Glyph.Width);
  AssertTrue('e é gravado', IsStoredProp(FButton, 'Glyph'));
end;

// Do jeito que o README ensina, com um arquivo .po.
procedure TTestPeriodButton.Translated;
var
  Lines: TStringList;
  FileName: string;
begin
  FButton.MenuPeriods.CommaText := 'ptHoje';
  FileName := GetTempFileName;
  Lines := TStringList.Create;
  try
    Lines.Add('msgid ""');
    Lines.Add('msgstr "Content-Type: text/plain; charset=UTF-8"');
    Lines.Add('');
    Lines.Add('#: hyeperiodbutton.rshoje');
    Lines.Add('msgid "Hoje"');
    Lines.Add('msgstr "Today"');
    Lines.SaveToFile(FileName);
    AssertTrue('traduz', TranslateUnitResourceStrings('HyePeriodButton', FileName));
    AssertEquals('Today;', MenuText);
  finally
    ResetResourceTables;
    Lines.Free;
    SysUtils.DeleteFile(FileName);
  end;
  AssertEquals('Hoje;', MenuText);
end;

initialization
  RegisterClasses([THyePeriodButton, TDateTimePicker, TDateEdit]);
  RegisterTest(TTestPeriodButton);
end.
