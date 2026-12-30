unit TestSearchEdit;

{ THyeSearchEdit: espera, teclas, botão, mudança por código e gravação. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, Windows, testregistry, HyeTestCase, HyeSearchEdit, HyeUtils;

type

  { TTestSearchEdit }

  TTestSearchEdit = class(THyeTestCase)
  private
    FSearch: THyeSearchEdit;
    FOther: TEdit;
    FButton: TButton;
    FList: TListBox;
    FTerms: string;       // cada pesquisa, entre colchetes
    FClicks: Integer;
    FSlow: Boolean;
    FDepth, FMaxDepth: Integer;
    FRaise: Boolean;
    procedure Search(Sender: TObject; const ATerm: string);
    procedure ButtonClick(Sender: TObject);
    procedure TypeText(const AText: string);
    procedure Key(ACode: Word);
    // Trata mensagens por este tempo.
    procedure Wait(AMilliseconds: Integer);
    procedure SearchRaising;
  protected
    procedure SetUp; override;
  published
    procedure Defaults;
    procedure WaitsForPause;
    procedure EnterSearchesAtOnce;
    procedure EnterRepeats;
    procedure EnterSparesDefaultButton;
    procedure SameTermIsNotRepeated;
    procedure MinCharsWaitsForMore;
    procedure ClearedSearchesAgain;
    procedure DelayZeroOnlyEnter;
    procedure TrimsTerm;
    procedure Accents;
    procedure EscapeClears;
    procedure EscapeOnEmptyGoesOn;
    procedure ButtonSearchesOrClears;
    procedure DownGoesToResult;
    procedure ResultControlFreed;
    procedure CodeDoesNotSearch;
    procedure ClearByCodeCancels;
    procedure SameTermAfterClearByCode;
    procedure HyeUtilsClear;
    procedure ChangeDuringSearch;
    procedure ErrorDoesNotBlock;
    procedure HiddenDoesNotSearch;
    procedure FreedWhileWaiting;
    procedure Streaming;
    procedure DesignHint;
  end;

implementation

type
  TFormAccess = class(TForm);

procedure TTestSearchEdit.SetUp;
begin
  inherited SetUp;
  FTerms := '';
  FClicks := 0;
  FSlow := False;
  FDepth := 0;
  FMaxDepth := 0;
  FRaise := False;
  FSearch := THyeSearchEdit.Create(FForm);
  FSearch.Parent := FForm;
  FSearch.Delay := 120;
  FSearch.OnSearch := @Search;
  FOther := TEdit.Create(FForm);
  FOther.Parent := FForm;
  FOther.Top := 40;
  FButton := TButton.Create(FForm);
  FButton.Parent := FForm;
  FButton.Top := 80;
  FButton.OnClick := @ButtonClick;
  FList := TListBox.Create(FForm);
  FList.Parent := FForm;
  FList.Top := 120;
  FForm.Show;
  FSearch.SetFocus;
  Pump(2);
end;

procedure TTestSearchEdit.Search(Sender: TObject; const ATerm: string);
begin
  Inc(FDepth);
  try
    if FDepth > FMaxDepth then
      FMaxDepth := FDepth;
    FTerms := FTerms + '[' + ATerm + ']';
    if FRaise then
      raise Exception.Create('falha na consulta');
    if FSlow then
    begin
      FSlow := False;
      TypeText('b');
      Wait(300);
    end;
  finally
    Dec(FDepth);
  end;
end;

procedure TTestSearchEdit.ButtonClick(Sender: TObject);
begin
  Inc(FClicks);
end;

procedure TTestSearchEdit.TypeText(const AText: string);
var
  C: WideChar;
begin
  for C in UTF8Decode(AText) do
    SendMessageW(FSearch.Edit.Handle, WM_CHAR, Ord(C), 1);
end;

procedure TTestSearchEdit.Key(ACode: Word);
var
  Wnd: HWND;
begin
  Wnd := FSearch.Edit.Handle;
  // Pela fila, como o teclado: as teclas passam pelo form antes do campo.
  PostMessage(Wnd, WM_KEYDOWN, ACode, 1);
  PostMessage(Wnd, WM_KEYUP, ACode, LPARAM($C0000001));
  Pump(2);
end;

procedure TTestSearchEdit.Wait(AMilliseconds: Integer);
var
  Limit: QWord;
begin
  Limit := GetTickCount64 + QWord(AMilliseconds);
  while GetTickCount64 < Limit do
  begin
    Application.ProcessMessages;
    Sleep(5);
  end;
end;

procedure TTestSearchEdit.Defaults;
var
  Fresh: THyeSearchEdit;
begin
  Fresh := THyeSearchEdit.Create(nil);
  try
    AssertEquals(400, Fresh.Delay);
    AssertEquals(1, Fresh.MinChars);
    AssertEquals('', Fresh.Text);
    Fresh.Name := 'HyeSearchEdit1';
    AssertEquals('o nome não é termo', '', Fresh.Text);
  finally
    Fresh.Free;
  end;
  Wait(200);
  AssertEquals('abrir não pesquisa', '', FTerms);
end;

procedure TTestSearchEdit.WaitsForPause;
begin
  TypeText('a');
  Wait(40);
  TypeText('b');
  Wait(40);
  TypeText('c');
  AssertEquals('ainda não', '', FTerms);
  AssertTrue(FSearch.Pending);
  Wait(250);
  AssertEquals('uma vez, com tudo', '[abc]', FTerms);
  AssertFalse(FSearch.Pending);
end;

procedure TTestSearchEdit.EnterSearchesAtOnce;
begin
  TypeText('abc');
  Key(VK_RETURN);
  AssertEquals('[abc]', FTerms);
  Wait(250);
  AssertEquals('a espera foi cancelada', '[abc]', FTerms);
end;

procedure TTestSearchEdit.EnterRepeats;
begin
  TypeText('abc');
  Key(VK_RETURN);
  Key(VK_RETURN);
  AssertEquals('atualiza o resultado', '[abc][abc]', FTerms);
end;

procedure TTestSearchEdit.EnterSparesDefaultButton;
begin
  FButton.Default := True;
  TypeText('a');
  Key(VK_RETURN);
  AssertEquals('[a]', FTerms);
  AssertEquals('o botão não é acionado', 0, FClicks);
  FSearch.OnSearch := nil;
  Key(VK_RETURN);
  AssertEquals('sem OnSearch, o Enter segue', 1, FClicks);
end;

procedure TTestSearchEdit.SameTermIsNotRepeated;
begin
  TypeText('ab');
  Wait(250);
  TypeText('c'#8);
  Wait(250);
  AssertEquals('digitou e apagou', '[ab]', FTerms);
  TypeText(' ');
  Wait(250);
  AssertEquals('só espaço', '[ab]', FTerms);
end;

procedure TTestSearchEdit.MinCharsWaitsForMore;
begin
  FSearch.MinChars := 3;
  TypeText('ab');
  Wait(250);
  AssertEquals('poucas letras', '', FTerms);
  Key(VK_RETURN);
  AssertEquals('Enter pesquisa assim mesmo', '[ab]', FTerms);
  FSearch.SelStart := 2;
  FSearch.SelLength := 0;
  TypeText('c');
  Wait(250);
  AssertEquals('[ab][abc]', FTerms);
end;

procedure TTestSearchEdit.ClearedSearchesAgain;
begin
  FSearch.MinChars := 3;
  TypeText('abc');
  Wait(250);
  TypeText(#8#8#8);
  Wait(250);
  AssertEquals('apagar tudo volta à lista inteira', '[abc][]', FTerms);
end;

procedure TTestSearchEdit.DelayZeroOnlyEnter;
begin
  FSearch.Delay := 0;
  TypeText('abc');
  Wait(200);
  AssertEquals('', FTerms);
  Key(VK_RETURN);
  AssertEquals('[abc]', FTerms);
end;

procedure TTestSearchEdit.TrimsTerm;
begin
  TypeText('  casa azul ');
  Wait(250);
  AssertEquals('[casa azul]', FTerms);
  AssertEquals('o texto não muda', '  casa azul ', FSearch.Text);
end;

procedure TTestSearchEdit.Accents;
begin
  FSearch.MinChars := 4;
  TypeText('pão');
  Wait(250);
  AssertEquals('conta letras, não bytes', '', FTerms);
  TypeText('s');
  Wait(250);
  AssertEquals('[pãos]', FTerms);
end;

procedure TTestSearchEdit.EscapeClears;
begin
  TypeText('abc');
  Wait(250);
  Key(VK_ESCAPE);
  AssertEquals('', FSearch.Text);
  AssertEquals('[abc][]', FTerms);
end;

procedure TTestSearchEdit.EscapeOnEmptyGoesOn;
begin
  FButton.Cancel := True;
  TypeText('a');
  Key(VK_ESCAPE);
  AssertEquals('com texto, só limpa', 0, FClicks);
  Key(VK_ESCAPE);
  AssertEquals('vazio, chega ao form', 1, FClicks);
end;

procedure TTestSearchEdit.ButtonSearchesOrClears;
begin
  FOther.SetFocus;
  FSearch.Button.Click;
  AssertEquals('vazio: pesquisa', '[]', FTerms);
  AssertTrue('foco no campo', FSearch.Focused);
  TypeText('abc');
  Wait(250);
  FSearch.Button.Click;
  AssertEquals('com texto: limpa e pesquisa', '[][abc][]', FTerms);
  AssertEquals('', FSearch.Text);
end;

procedure TTestSearchEdit.DownGoesToResult;
begin
  Key(VK_DOWN);
  AssertTrue('sem ResultControl, fica', FSearch.Focused);
  FSearch.ResultControl := FList;
  Key(VK_DOWN);
  AssertTrue(FList.Focused);
end;

procedure TTestSearchEdit.ResultControlFreed;
begin
  FSearch.ResultControl := FList;
  FreeAndNil(FList);
  AssertNull(FSearch.ResultControl);
  Key(VK_DOWN);
end;

procedure TTestSearchEdit.CodeDoesNotSearch;
begin
  FSearch.Text := 'abc';
  Wait(250);
  AssertEquals('', FTerms);
  FSearch.SearchNow;
  AssertEquals('[abc]', FTerms);
end;

// Como a tela que fecha a consulta e depois limpa o campo.
procedure TTestSearchEdit.ClearByCodeCancels;
begin
  TypeText('abc');
  FSearch.Clear;
  Wait(250);
  AssertEquals('', FTerms);
end;

procedure TTestSearchEdit.SameTermAfterClearByCode;
begin
  TypeText('abc');
  Wait(250);
  FSearch.Clear;
  TypeText('abc');
  Wait(250);
  AssertEquals('a tela pode ter mudado', '[abc][abc]', FTerms);
end;

procedure TTestSearchEdit.HyeUtilsClear;
begin
  TypeText('abc');
  ClearAllEdits(FForm, []);
  Wait(250);
  AssertEquals('limpo', '', FSearch.Text);
  AssertEquals('sem pesquisar', '', FTerms);
end;

// A consulta trata mensagens, e o usuário continua digitando.
procedure TTestSearchEdit.ChangeDuringSearch;
begin
  FSlow := True;
  TypeText('a');
  Wait(900);
  AssertEquals('[a][ab]', FTerms);
  AssertEquals('uma de cada vez', 1, FMaxDepth);
end;

procedure TTestSearchEdit.SearchRaising;
begin
  FSearch.SearchNow;
end;

procedure TTestSearchEdit.ErrorDoesNotBlock;
begin
  FRaise := True;
  AssertException(Exception, @SearchRaising);
  FRaise := False;
  TypeText('a');
  Wait(250);
  AssertEquals('[][a]', FTerms);
end;

procedure TTestSearchEdit.HiddenDoesNotSearch;
begin
  TypeText('abc');
  FForm.Hide;
  Wait(250);
  AssertEquals('', FTerms);
end;

procedure TTestSearchEdit.FreedWhileWaiting;
begin
  TypeText('abc');
  FreeAndNil(FForm);
  Wait(250);
  AssertEquals('', FTerms);
end;

procedure TTestSearchEdit.Streaming;
var
  Stream: TMemoryStream;
  Copy: THyeSearchEdit;
begin
  FSearch.Delay := 700;
  FSearch.MinChars := 3;
  FSearch.TextHint := 'Produto';
  FSearch.Text := 'abc';
  Stream := TMemoryStream.Create;
  Copy := THyeSearchEdit.Create(nil);
  try
    Stream.WriteComponent(FSearch);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    AssertEquals(700, Copy.Delay);
    AssertEquals(3, Copy.MinChars);
    AssertEquals('Produto', Copy.TextHint);
    AssertEquals('abc', Copy.Text);
    AssertFalse('carregar não pesquisa', Copy.Pending);
  finally
    Copy.Free;
    Stream.Free;
  end;
end;

procedure TTestSearchEdit.DesignHint;
var
  Form: TForm;
  Edit: THyeSearchEdit;
begin
  Form := TForm.CreateNew(nil);
  try
    TFormAccess(Form).SetDesigning(True);
    Edit := THyeSearchEdit.Create(Form);
    Edit.Name := 'HyeSearchEdit1';
    AssertEquals('Pesquisar', Edit.TextHint);
  finally
    Form.Free;
  end;
end;

initialization
  RegisterTest(TTestSearchEdit);
end.
