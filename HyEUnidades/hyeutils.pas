unit HyeUtils;

{ Utilitários de tela, grade, texto e recursos. Não depende de banco, de ERP nem da aplicação.

  Erros saem como exceção; só HaveEmptyEdit mostra mensagem. Usar esta unit não muda os
  separadores numéricos da aplicação.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math, Types, Forms, Controls, StdCtrls, Dialogs, DB, DBGrids,
  Grids, LResources, Translations, LCLTranslator;

type
  TArrayCode = specialize TArray<String>;

// Seta de ordenação no título da coluna OrderField; tira a das outras.
procedure ReOrderField(DBGrid: TDBGrid; OrderField, DirectionField: String);
// Valores das linhas selecionadas. Sem FieldName, vale o primeiro campo.
function GetSelectedCodesFromDBGrid(DBGrid: TDBGrid; const FieldName: string = ''): TArrayCode;
function CalculateGrandTotal(Query: TDataSet; AField: String): Double;

{ IgnoreList: nomes dos controles que ficam de fora. Um painel na lista tira tudo o que está
  dentro dele. Grades ficam sempre de fora: o campo que há nelas é o editor de célula. }
procedure ClearAllEdits(AParent: TWinControl; const IgnoreList: array of String);
function HaveEmptyEdit(AParent: TWinControl; const IgnoreList: array of String): Boolean;

{ Reparte a largura de ARow entre os controles visíveis, na proporção dos pesos, com AGap entre eles. Os
  controles devem ter Align = alLeft. Chame no OnResize de ARow e ao mostrar ou esconder um deles. }
procedure DistributeWidths(ARow: TWinControl; const AControls: array of TControl; const AWeights: array of Integer;
  AGap: Integer = 10);

// Aceita 'R$ 1.234,56'. O ponto é sempre separador de milhar, e a vírgula, decimal.
function TryParseCurrency(const AText: String; out AValue: Double): Boolean;
// Texto vazio ou inválido vale 0. Para saber se era válido, use TryParseCurrency.
function FormatCurrencyString(aValue: String): Double;

// Grava o recurso no arquivo. Devolve a mensagem de erro, ou '' se deu certo.
function ExtractResource(ResourceName, AFileName: String): String;
// Quem chama libera o stream.
function ExtractResourceToMemory(ResourceName: String): TStream;
function TranslateFromResource(const ResourceName: String = 'lclstrconsts'; const Language: String = 'pt_BR';
  ForceTranslate: Boolean = True): Boolean;

implementation

{ ---------------------------------------------------------------- Grade }

procedure ReOrderField(DBGrid: TDBGrid; OrderField, DirectionField: String);
var
  I: Integer;
  FieldTitle: String;
begin
  for I := 0 to DBGrid.Columns.Count - 1 do
  begin
    FieldTitle := StringReplace(DBGrid.Columns[I].Title.Caption, '↑', '', [rfReplaceAll]);
    FieldTitle := StringReplace(FieldTitle, '↓', '', [rfReplaceAll]);
    if DBGrid.Columns[I].FieldName = OrderField then
      if DirectionField = 'ASC' then
        FieldTitle := FieldTitle + '↑'
      else
        FieldTitle := FieldTitle + '↓';
    DBGrid.Columns[I].Title.Caption := FieldTitle;
  end;
end;

function GetSelectedCodesFromDBGrid(DBGrid: TDBGrid; const FieldName: string): TArrayCode;
var
  Data: TDataSet;
  Current: TBookmark;
  Field: TField;
  I: Integer;
begin
  Result := nil;
  if DBGrid.SelectedRows.Count = 0 then
    Exit;

  Data := DBGrid.DataSource.DataSet;
  if FieldName <> '' then
    Field := Data.FieldByName(FieldName)
  else
    Field := Data.Fields[0];

  SetLength(Result, DBGrid.SelectedRows.Count);
  Data.DisableControls;
  try
    Current := Data.GetBookmark;
    try
      for I := 0 to DBGrid.SelectedRows.Count - 1 do
      begin
        Data.GotoBookmark(DBGrid.SelectedRows.Items[I]);
        Result[I] := Field.AsString;
      end;
    finally
      Data.GotoBookmark(Current);
      Data.FreeBookmark(Current);
    end;
  finally
    Data.EnableControls;
  end;
end;

function CalculateGrandTotal(Query: TDataSet; AField: String): Double;
var
  Current: TBookmark;
  Field: TField;
begin
  Result := 0;
  Field := Query.FieldByName(AField);
  if Query.IsEmpty then
    Exit;

  Query.DisableControls;
  try
    Current := Query.GetBookmark;
    try
      Query.First;
      while not Query.EOF do
      begin
        Result := Result + Field.AsFloat;
        Query.Next;
      end;
    finally
      Query.GotoBookmark(Current);
      Query.FreeBookmark(Current);
    end;
  finally
    Query.EnableControls;
  end;
end;

{ ---------------------------------------------------------------- Campos }

function InList(const AName: String; const AList: array of String): Boolean;
var
  I: Integer;
begin
  for I := Low(AList) to High(AList) do
    if (AName <> '') and SameText(AName, AList[I]) then
      Exit(True);
  Result := False;
end;

{ A lista vale para qualquer controle, e não só para TCustomEdit: TDateEdit e parecidos têm o
  campo de texto dentro deles, sem nome. }
procedure ClearAllEdits(AParent: TWinControl; const IgnoreList: array of String);
var
  I: Integer;
  C: TControl;
begin
  for I := 0 to AParent.ControlCount - 1 do
  begin
    C := AParent.Controls[I];
    if (C is TCustomGrid) or InList(C.Name, IgnoreList) then
      Continue;
    if C is TCustomEdit then
      TCustomEdit(C).Clear
    else if C is TWinControl then
      ClearAllEdits(TWinControl(C), IgnoreList);
  end;
end;

function HaveEmptyEdit(AParent: TWinControl; const IgnoreList: array of String): Boolean;
var
  I: Integer;
  C, Shown: TControl;
  Msg: String;
begin
  for I := 0 to AParent.ControlCount - 1 do
  begin
    C := AParent.Controls[I];
    if (C is TCustomGrid) or InList(C.Name, IgnoreList) then
      Continue;
    if C is TCustomEdit then
    begin
      if Trim(TCustomEdit(C).Text) <> '' then
        Continue;
      Shown := C;
      if C.Name = '' then
        Shown := AParent;   // o texto de um TDateEdit: o nome e a dica são os do TDateEdit
      if Shown.Hint <> '' then
        Msg := 'O campo "' + Shown.Hint + '" não pode ficar vazio.'
      else
        Msg := 'Existem campos que não podem ficar vazios. "' + Shown.Name + '"';
      MessageDlg('Campo vazio', Msg, mtWarning, [mbOK], 0, mbOK);
      Exit(True);
    end
    else if (C is TWinControl) and HaveEmptyEdit(TWinControl(C), IgnoreList) then
      Exit(True);
  end;
  Result := False;
end;

procedure DistributeWidths(ARow: TWinControl; const AControls: array of TControl; const AWeights: array of Integer;
  AGap: Integer);
var
  I, Total, Count, Room, Left, Share: Integer;
begin
  if Length(AControls) <> Length(AWeights) then
    raise EArgumentException.Create('DistributeWidths: um peso para cada controle');
  Total := 0;
  Count := 0;
  for I := 0 to High(AControls) do
    if AControls[I].Visible then
    begin
      Inc(Total, AWeights[I]);
      Inc(Count);
    end;
  if Total <= 0 then
    Exit;
  AGap := ARow.Scale96ToFont(AGap);
  Room := Max(0, ARow.ClientWidth - AGap * (Count - 1));
  Left := Room;
  ARow.DisableAlign;
  try
    for I := 0 to High(AControls) do
      if AControls[I].Visible then
      begin
        Dec(Count);
        Share := Int64(Room) * AWeights[I] div Total;
        if Count = 0 then
          Share := Left;   // com os pixels que sobraram do arredondamento
        Dec(Left, Share);
        AControls[I].BorderSpacing.Right := IfThen(Count > 0, AGap, 0);
        AControls[I].Width := Share;
      end;
  finally
    ARow.EnableAlign;
  end;
end;

{ ---------------------------------------------------------------- Texto }

function TryParseCurrency(const AText: String; out AValue: Double): Boolean;
var
  Settings: TFormatSettings;
  S: String;
begin
  S := StringReplace(AText, 'R$', '', [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '.', '', [rfReplaceAll]);
  S := StringReplace(S, ' ', '', [rfReplaceAll]);
  S := StringReplace(S, #$C2#$A0, '', [rfReplaceAll]);   // espaço que não quebra linha
  Settings := DefaultFormatSettings;
  Settings.ThousandSeparator := '.';
  Settings.DecimalSeparator := ',';
  Result := TryStrToFloat(S, AValue, Settings);
end;

function FormatCurrencyString(aValue: String): Double;
begin
  if not TryParseCurrency(aValue, Result) then
    Result := 0;
end;

{ ---------------------------------------------------------------- Recursos }

function OpenResource(const AName: String): TLazarusResourceStream;
begin
  if LazarusResources.Find(AName) = nil then
    raise Exception.Create('Recurso com nome "' + AName + '" não foi encontrado.');
  Result := TLazarusResourceStream.Create(AName, nil);
end;

function ExtractResource(ResourceName, AFileName: String): String;
var
  Stream: TLazarusResourceStream;
begin
  Result := '';
  try
    Stream := OpenResource(ResourceName);
    try
      Stream.SaveToFile(AFileName);
    finally
      Stream.Free;
    end;
  except
    on E: Exception do
      Result := E.Message;
  end;
end;

function ExtractResourceToMemory(ResourceName: String): TStream;
var
  Stream: TLazarusResourceStream;
begin
  Stream := OpenResource(ResourceName);
  try
    Result := TMemoryStream.Create;
    try
      Result.CopyFrom(Stream, Stream.Size);
      Result.Position := 0;
    except
      Result.Free;
      raise;
    end;
  finally
    Stream.Free;
  end;
end;

function TranslateFromResource(const ResourceName: String; const Language: String; ForceTranslate: Boolean): Boolean;
var
  Stream: TLazarusResourceStream;
  PoFile: TPOFile;
  LocalTranslator: TUpdateTranslator;
  I: Integer;
begin
  Stream := OpenResource(ResourceName + '.' + Language);
  try
    PoFile := TPOFile.Create(Stream);
    Result := TranslateResourceStrings(PoFile);
    LocalTranslator := TPOTranslator.Create(PoFile);   // passa a ser o dono do PoFile
    if Assigned(LRSTranslator) then
      LRSTranslator.Free;
    LRSTranslator := LocalTranslator;
    if ForceTranslate then
    begin
      for I := 0 to Screen.CustomFormCount - 1 do
        LocalTranslator.UpdateTranslation(Screen.CustomForms[I]);
      for I := 0 to Screen.DataModuleCount - 1 do
        LocalTranslator.UpdateTranslation(Screen.DataModules[I]);
    end;
  finally
    Stream.Free;
  end;
end;

end.
