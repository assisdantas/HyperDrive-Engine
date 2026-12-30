unit HyeSearchEdit;

{ THyeSearchEdit: campo de pesquisa que espera o usuário parar de digitar para pesquisar.

    procedure TForm1.HyeSearchEdit1Search(Sender: TObject; const ATerm: string);
    begin
      Query.Close;
      Query.ParamByName('TERMO').AsString := '%' + ATerm + '%';
      Query.Open;
    end;

  Enter e a lupa pesquisam na hora. Com texto, a lupa vira um X, que limpa o campo, como o Esc.

  Só o que o usuário faz dispara a pesquisa. Mudar ou limpar o texto por código não dispara, e
  cancela a que estiver esperando.

  O campo com botão é o da LCL (TCustomEditButton). Daqui são a espera e as teclas.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math, LCLType, LazUTF8, Controls, ExtCtrls, EditBtn;

type
  // ATerm vem sem espaços nas pontas. Vazio: o campo foi limpo.
  THyeSearchEvent = procedure(Sender: TObject; const ATerm: string) of object;

  { THyeSearchEdit }

  THyeSearchEdit = class(TCustomEditButton)
  private
    FTimer: TTimer;
    FDelay: Integer;
    FMinChars: Integer;
    FSearching: Boolean;
    FKnown: Boolean;          // FLastTerm é o que está no resultado
    FLastTerm: string;
    FShowsClear: Boolean;     // o botão é o X
    FResultControl: TWinControl;
    FOnSearch: THyeSearchEvent;
    procedure SetDelay(const AValue: Integer);
    procedure SetMinChars(const AValue: Integer);
    procedure SetResultControl(const AValue: TWinControl);
    function GetTerm: string;
    function GetPending: Boolean;
    procedure TimerTimer(Sender: TObject);
    procedure UpdateButton(AForce: Boolean = False);
    procedure ClearByUser;
  protected
    procedure ButtonClick; override;
    procedure EditChange; override;
    procedure EditKeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure SetName(const AValue: TComponentName); override;
    // O campo e o botão internos não vão para o .lfm.
    procedure GetChildren(AProc: TGetChildProc; ARoot: TComponent); override;
  public
    constructor Create(AOwner: TComponent); override;
    // Pesquisa já, com qualquer texto, mesmo repetido.
    procedure SearchNow;
    // Desiste da pesquisa que está esperando.
    procedure CancelSearch;
    // O texto sem espaços nas pontas.
    property Term: string read GetTerm;
    // Há uma pesquisa esperando o usuário parar de digitar.
    property Pending: Boolean read GetPending;
    property Edit;
    property Button;
  published
    // Espera depois da última tecla, em milésimos de segundo. 0: só com Enter ou a lupa.
    property Delay: Integer read FDelay write SetDelay default 400;
    // Com menos letras que isto, só pesquisa com Enter ou a lupa. Campo limpo sempre pesquisa.
    property MinChars: Integer read FMinChars write SetMinChars default 1;
    // A grade ou lista do resultado: a seta para baixo leva o foco a ela.
    property ResultControl: TWinControl read FResultControl write SetResultControl;
    property OnSearch: THyeSearchEvent read FOnSearch write FOnSearch;

    property Align;
    property Anchors;
    property AutoSelect;
    property AutoSize default True;
    property BorderSpacing;
    property CharCase;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property MaxLength;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Text;
    property TextHint;
    property Visible;
    property OnChange;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
  end;

procedure Register;

implementation

// Ícones da paleta e do botão; as imagens estão em icons\.
{$R hyesearchedit_icons.res}

resourcestring
  rsPesquisar = 'Pesquisar';
  rsLimpar = 'Limpar (Esc)';

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeSearchEdit]);
end;

constructor THyeSearchEdit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csSetCaption];   // o nome do componente não é um termo
  FDelay := 400;
  FMinChars := 1;
  FKnown := True;   // campo vazio, sem filtro
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.OnTimer := @TimerTimer;
  Flat := True;
  Button.ShowHint := True;
  UpdateButton(True);
end;

procedure THyeSearchEdit.Loaded;
begin
  inherited Loaded;
  FKnown := Term = '';
  UpdateButton;
end;

// Só ao soltar no designer: apagado, o texto não volta.
procedure THyeSearchEdit.SetName(const AValue: TComponentName);
var
  Dropped: Boolean;
begin
  Dropped := (Name = '') and (csDesigning in ComponentState) and not (csLoading in ComponentState);
  inherited SetName(AValue);
  if Dropped and (TextHint = '') then
    TextHint := rsPesquisar;
end;

procedure THyeSearchEdit.GetChildren(AProc: TGetChildProc; ARoot: TComponent);
begin
end;

procedure THyeSearchEdit.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FResultControl) then
    FResultControl := nil;
end;

procedure THyeSearchEdit.UpdateButton(AForce: Boolean);
const
  GLYPHS: array[Boolean] of string = ('HYE_SEARCH', 'HYE_SEARCH_CLEAR');
begin
  if not AForce and (FShowsClear = (Text <> '')) then
    Exit;
  FShowsClear := Text <> '';
  Button.LoadGlyphFromResourceName(HInstance, GLYPHS[FShowsClear]);
  if FShowsClear then
    Button.Hint := rsLimpar
  else
    Button.Hint := rsPesquisar;
end;

{ ---------------------------------------------------------------- Pesquisa }

function THyeSearchEdit.GetTerm: string;
begin
  Result := UTF8Trim(Text);
end;

function THyeSearchEdit.GetPending: Boolean;
begin
  Result := FTimer.Enabled;
end;

procedure THyeSearchEdit.CancelSearch;
begin
  FTimer.Enabled := False;
end;

procedure THyeSearchEdit.SearchNow;
begin
  CancelSearch;
  { Uma pesquisa que trata mensagens pode chegar aqui de novo. A segunda espera a primeira acabar,
    e não roda dentro dela. }
  if FSearching then
  begin
    FTimer.Interval := Max(FDelay, 50);
    FKnown := False;
    FTimer.Enabled := True;
    Exit;
  end;
  FLastTerm := Term;
  FKnown := True;
  if not Assigned(FOnSearch) then
    Exit;
  FSearching := True;
  try
    FOnSearch(Self, FLastTerm);
  finally
    FSearching := False;
  end;
end;

procedure THyeSearchEdit.TimerTimer(Sender: TObject);
begin
  if FSearching then
    Exit;   // tenta de novo no próximo intervalo
  CancelSearch;
  // Tela fechada durante a espera: a consulta dela já pode nem existir.
  if not IsVisible then
    Exit;
  // Digitou e apagou: o resultado na tela já é este.
  if FKnown and (Term = FLastTerm) then
    Exit;
  SearchNow;
end;

procedure THyeSearchEdit.EditChange;
var
  Count: Integer;
begin
  UpdateButton;
  CancelSearch;
  // A LCL só marca Modified quando a mudança é do usuário.
  if not Edit.Modified then
    FKnown := False
  else if FDelay > 0 then
  begin
    Count := UTF8Length(Term);
    if (Count = 0) or (Count >= FMinChars) then
    begin
      FTimer.Interval := FDelay;
      FTimer.Enabled := True;
    end;
  end;
  inherited EditChange;
end;

procedure THyeSearchEdit.ClearByUser;
begin
  Text := '';
  SearchNow;
end;

procedure THyeSearchEdit.ButtonClick;
begin
  inherited ButtonClick;
  if Edit.CanSetFocus then
    Edit.SetFocus;
  if Text <> '' then
    ClearByUser
  else
    SearchNow;
end;

procedure THyeSearchEdit.EditKeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited EditKeyDown(Key, Shift);
  if Shift <> [] then
    Exit;
  case Key of
    VK_RETURN:
      if Assigned(FOnSearch) then
      begin
        Key := 0;   // não aciona o botão Default do form
        SearchNow;
      end;
    VK_ESCAPE:
      // Já vazio, o Esc segue para o form, que pode fechar com ele.
      if Text <> '' then
      begin
        Key := 0;
        ClearByUser;
      end;
    VK_DOWN:
      if Assigned(FResultControl) and FResultControl.CanSetFocus then
      begin
        Key := 0;
        FResultControl.SetFocus;
      end;
  end;
end;

{ ---------------------------------------------------------------- Propriedades }

procedure THyeSearchEdit.SetDelay(const AValue: Integer);
begin
  FDelay := Max(0, AValue);
  if FDelay = 0 then
    CancelSearch;
end;

procedure THyeSearchEdit.SetMinChars(const AValue: Integer);
begin
  FMinChars := Max(1, AValue);
end;

procedure THyeSearchEdit.SetResultControl(const AValue: TWinControl);
begin
  if FResultControl = AValue then
    Exit;
  if Assigned(FResultControl) then
    FResultControl.RemoveFreeNotification(Self);
  FResultControl := AValue;
  if Assigned(FResultControl) then
    FResultControl.FreeNotification(Self);
end;

end.
