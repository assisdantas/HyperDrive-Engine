unit TestHyeUtils;

{ HyeUtils: grade, campos, texto e recursos. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, EditBtn, DB, BufDataset, DBGrids,
  LResources, InterfaceBase, Windows, testregistry, HyeTestCase, HyeUtils;

type
  TTestUtils = class(THyeTestCase)
  private
    FData: TBufDataset;
    FGrid: TDBGrid;
    function NewEdit(const AName: string; AParent: TWinControl): TEdit;
    function NewDateEdit(const AName: string): TDateEdit;
    procedure FailingTotal;
  protected
    procedure SetUp; override;
  published
    procedure SelectedCodes;
    procedure SelectedCodesByField;
    procedure NothingSelected;
    procedure GrandTotal;
    procedure GrandTotalEmpty;
    procedure GrandTotalError;
    procedure OrderArrow;
    procedure ClearRespectsList;
    procedure EmptyEdits;
    procedure Currency;
    procedure SeparatorsUntouched;
    procedure Resources;
  end;

implementation

var
  LastMessage: string;

function CatchDialog(const DialogCaption, DialogMessage: string; DialogType: LongInt; Buttons: PLongInt;
  ButtonCount, DefaultIndex, EscapeResult: LongInt; UseDefaultPos: Boolean; X, Y: LongInt): LongInt;
begin
  LastMessage := DialogMessage;
  Result := mrOk;
end;

procedure TTestUtils.SetUp;
var
  I: Integer;
  Source: TDataSource;
begin
  inherited SetUp;
  FData := TBufDataset.Create(FForm);
  FData.FieldDefs.Add('CODIGO', ftString, 10);
  FData.FieldDefs.Add('VALOR', ftFloat);
  FData.CreateDataset;
  for I := 1 to 5 do
    FData.AppendRecord(['C' + IntToStr(I), I * 1.5]);
  Source := TDataSource.Create(FForm);
  Source.DataSet := FData;
  FGrid := TDBGrid.Create(FForm);
  FGrid.Options := FGrid.Options + [dgMultiselect];
  FGrid.DataSource := Source;
  FGrid.Parent := FForm;
  LastMessage := '';
end;

function TTestUtils.NewEdit(const AName: string; AParent: TWinControl): TEdit;
begin
  Result := TEdit.Create(FForm);
  Result.Name := AName;
  Result.Text := 'x';
  Result.Parent := AParent;
end;

function TTestUtils.NewDateEdit(const AName: string): TDateEdit;
begin
  Result := TDateEdit.Create(FForm);
  Result.Name := AName;
  Result.Parent := FForm;
  Result.Date := EncodeDate(2026, 1, 15);
end;

procedure TTestUtils.SelectedCodes;
var
  Codes: TArrayCode;
begin
  FData.First;
  FGrid.SelectedRows.CurrentRowSelected := True;
  FData.Locate('CODIGO', 'C3', []);
  FGrid.SelectedRows.CurrentRowSelected := True;
  FData.Locate('CODIGO', 'C4', []);
  Codes := GetSelectedCodesFromDBGrid(FGrid);
  AssertEquals('quantidade', 2, Length(Codes));
  // A ordem é a da grade, que compara os marcadores do dataset.
  AssertTrue('códigos', (Codes[0] + Codes[1] = 'C1C3') or (Codes[0] + Codes[1] = 'C3C1'));
  AssertEquals('fica no registro', 'C4', FData.Fields[0].AsString);
  AssertFalse('grade liberada', FData.ControlsDisabled);
end;

procedure TTestUtils.SelectedCodesByField;
var
  Codes: TArrayCode;
begin
  FData.Locate('CODIGO', 'C2', []);
  FGrid.SelectedRows.CurrentRowSelected := True;
  Codes := GetSelectedCodesFromDBGrid(FGrid, 'VALOR');
  AssertEquals('valor', FloatToStr(3), Codes[0]);
end;

procedure TTestUtils.NothingSelected;
begin
  AssertEquals('vazio', 0, Length(GetSelectedCodesFromDBGrid(FGrid)));
end;

procedure TTestUtils.GrandTotal;
begin
  FData.Locate('CODIGO', 'C3', []);
  AssertEquals('total', 22.5, CalculateGrandTotal(FData, 'VALOR'), 0.001);
  AssertEquals('fica no registro', 'C3', FData.Fields[0].AsString);
  AssertFalse('grade liberada', FData.ControlsDisabled);
end;

procedure TTestUtils.GrandTotalEmpty;
begin
  while not FData.IsEmpty do
    FData.Delete;
  AssertEquals('zero', 0, CalculateGrandTotal(FData, 'VALOR'), 0);
end;

procedure TTestUtils.FailingTotal;
begin
  CalculateGrandTotal(FData, 'CODIGO');   // texto que não é número
end;

procedure TTestUtils.GrandTotalError;
var
  Failed: Boolean;
begin
  FData.Locate('CODIGO', 'C2', []);
  Failed := False;
  try
    FailingTotal;
  except
    Failed := True;
  end;
  AssertTrue('erro', Failed);
  AssertFalse('grade liberada mesmo com erro', FData.ControlsDisabled);
  AssertEquals('fica no registro', 'C2', FData.Fields[0].AsString);
end;

procedure TTestUtils.OrderArrow;
begin
  FGrid.Columns.Add.FieldName := 'CODIGO';
  FGrid.Columns.Add.FieldName := 'VALOR';
  FGrid.Columns[0].Title.Caption := 'Código';
  FGrid.Columns[1].Title.Caption := 'Valor';
  ReOrderField(FGrid, 'CODIGO', 'ASC');
  AssertEquals('sobe', 'Código↑', FGrid.Columns[0].Title.Caption);
  ReOrderField(FGrid, 'CODIGO', 'DESC');
  AssertEquals('desce', 'Código↓', FGrid.Columns[0].Title.Caption);
  ReOrderField(FGrid, 'VALOR', 'ASC');
  AssertEquals('sai da anterior', 'Código', FGrid.Columns[0].Title.Caption);
  AssertEquals('entra na nova', 'Valor↑', FGrid.Columns[1].Title.Caption);
end;

procedure TTestUtils.ClearRespectsList;
var
  Box: TPanel;
  A, B, C: TEdit;
  D, E: TDateEdit;
begin
  Box := TPanel.Create(FForm);
  Box.Name := 'pnl';
  Box.Parent := FForm;
  A := NewEdit('edtA', FForm);
  B := NewEdit('edtB', FForm);
  C := NewEdit('edtC', Box);
  D := NewDateEdit('dtD');
  E := NewDateEdit('dtE');
  ClearAllEdits(FForm, ['EDTB', 'dtE']);
  AssertEquals('limpa', '', A.Text);
  AssertEquals('protegido', 'x', B.Text);
  AssertEquals('limpa dentro do painel', '', C.Text);
  AssertEquals('limpa a data', '', D.Text);
  AssertTrue('data protegida', E.Text <> '');
  C.Text := 'x';
  ClearAllEdits(FForm, ['pnl']);
  AssertEquals('painel protegido', 'x', C.Text);
end;

procedure TTestUtils.EmptyEdits;
var
  Old: TPromptDialogFunction;
  D: TDateEdit;
begin
  NewEdit('edtA', FForm);
  D := NewDateEdit('dtD');
  Old := PromptDialogFunction;
  PromptDialogFunction := @CatchDialog;
  try
    AssertFalse('tudo preenchido, e o editor da grade não conta', HaveEmptyEdit(FForm, []));
    D.Text := '';
    AssertTrue('data vazia', HaveEmptyEdit(FForm, []));
    AssertTrue('diz o nome do campo: ' + LastMessage, Pos('dtD', LastMessage) > 0);
    D.Hint := 'Vencimento';
    HaveEmptyEdit(FForm, []);
    AssertTrue('ou a dica', Pos('Vencimento', LastMessage) > 0);
    AssertFalse('na lista, não conta', HaveEmptyEdit(FForm, ['dtD']));
  finally
    PromptDialogFunction := Old;
  end;
end;

procedure TTestUtils.Currency;
var
  Saved: TFormatSettings;
  V: Double;
  Sep: Char;
begin
  Saved := DefaultFormatSettings;
  try
    for Sep in ['.', ','] do
    begin
      DefaultFormatSettings.DecimalSeparator := Sep;
      AssertEquals('com R$', 1234.56, FormatCurrencyString('R$ 1.234,56'), 0.001);
      AssertEquals('negativo', -10.5, FormatCurrencyString('-10,50'), 0.001);
      AssertEquals('espaço que não quebra', 7, FormatCurrencyString('R$'#$C2#$A0'7,00'), 0.001);
      AssertEquals('inválido', 0, FormatCurrencyString('abc'), 0);
      AssertFalse('inválido avisa', TryParseCurrency('abc', V));
      AssertFalse('vazio avisa', TryParseCurrency('', V));
      AssertTrue('zero é válido', TryParseCurrency('0,00', V));
    end;
  finally
    DefaultFormatSettings := Saved;
  end;
end;

// A unit não pode mudar os separadores da aplicação.
procedure TTestUtils.SeparatorsUntouched;
var
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  GetLocaleFormatSettings(GetUserDefaultLCID, Settings);
  AssertEquals('decimal do Windows', Settings.DecimalSeparator, DefaultFormatSettings.DecimalSeparator);
end;

procedure TTestUtils.Resources;
var
  M: TStream;
  F: string;
  Failed: Boolean;
begin
  LazarusResources.Add('teste_recurso', 'TXT', ['conteúdo']);
  M := ExtractResourceToMemory('teste_recurso');
  try
    AssertEquals('na memória', Length('conteúdo'), M.Size);
    AssertEquals('no começo', 0, M.Position);
  finally
    M.Free;
  end;
  F := SysUtils.GetTempFileName;
  AssertEquals('no arquivo', '', ExtractResource('teste_recurso', F));
  SysUtils.DeleteFile(F);
  AssertTrue('não achou', ExtractResource('outro', F) <> '');
  AssertTrue('não gravou', ExtractResource('teste_recurso', 'Z:\pasta\que\nao\existe.txt') <> '');
  Failed := False;
  try
    ExtractResourceToMemory('outro').Free;
  except
    Failed := True;
  end;
  AssertTrue('na memória, dá exceção', Failed);
end;

initialization
  RegisterTest(TTestUtils);
end.
