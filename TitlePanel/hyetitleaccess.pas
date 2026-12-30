unit HyeTitleAccess;

{ O THyePanelTitle para leitores de tela. Os botões são desenhados, e não janelas: sem isto, o
  Windows só enxerga um painel sem nome. Aqui eles aparecem com nome, estado, lugar e ação, pela
  interface IAccessible, que o NVDA, o JAWS e o Narrador entendem.

  Uso interno do THyePanelTitle.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Windows, SysUtils, Types;

type
  { O elemento filho é o número do botão, a partir de 1, da esquerda para a direita. 0 é a própria
    barra. Depois dos botões vêm as janelas postas dentro dela, como um TEdit. }
  THyeTitleInfo = class
  public
    function Handle: HWND; virtual; abstract;
    function Title: string; virtual; abstract;
    function ButtonCount: Integer; virtual; abstract;
    function ButtonName(AIndex: Integer): string; virtual; abstract;
    function ButtonBounds(AIndex: Integer): TRect; virtual; abstract;   // na tela
    function ButtonEnabled(AIndex: Integer): Boolean; virtual; abstract;
    function FocusedButton: Integer; virtual; abstract;   // 0: nenhum
    function Focusable: Boolean; virtual; abstract;
    procedure Press(AIndex: Integer); virtual; abstract;
  end;

  // VARIANT passado por valor: o OleVariant do compilador cuidaria da memória de quem chamou.
  IAccessible = interface(IDispatch)
    ['{618736E0-3C3D-11CF-810C-00AA00389B71}']
    function get_accParent(out AParent: IDispatch): HRESULT; stdcall;
    function get_accChildCount(out ACount: LongInt): HRESULT; stdcall;
    function get_accChild(AChild: TVarData; out ADispatch: IDispatch): HRESULT; stdcall;
    function get_accName(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accValue(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accDescription(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accRole(AChild: TVarData; out ARole: TVarData): HRESULT; stdcall;
    function get_accState(AChild: TVarData; out AState: TVarData): HRESULT; stdcall;
    function get_accHelp(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accHelpTopic(out AFile: PWideChar; AChild: TVarData; out ATopic: LongInt): HRESULT; stdcall;
    function get_accKeyboardShortcut(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accFocus(out AChild: TVarData): HRESULT; stdcall;
    function get_accSelection(out AChildren: TVarData): HRESULT; stdcall;
    function get_accDefaultAction(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function accSelect(AFlags: LongInt; AChild: TVarData): HRESULT; stdcall;
    function accLocation(out ALeft, ATop, AWidth, AHeight: LongInt; AChild: TVarData): HRESULT; stdcall;
    function accNavigate(ADirection: LongInt; AStart: TVarData; out AEnd: TVarData): HRESULT; stdcall;
    function accHitTest(ALeft, ATop: LongInt; out AChild: TVarData): HRESULT; stdcall;
    function accDoDefaultAction(AChild: TVarData): HRESULT; stdcall;
    function put_accName(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
    function put_accValue(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
  end;

  { THyeTitleAccess }

  THyeTitleAccess = class(TInterfacedObject, IDispatch, IAccessible)
  private
    FInfo: THyeTitleInfo;   // nil depois que a barra foi destruída
    function IsBar(const AChild: TVarData): Boolean;
    function ButtonOf(const AChild: TVarData): Integer;
    function ChildWindow(AIndex: Integer): HWND;
    function Text(AFound: Boolean; const AValue: string; out AText: PWideChar): HRESULT;
  public
    constructor Create(AInfo: THyeTitleInfo);
    destructor Destroy; override;
    // O leitor de tela pode guardar o objeto depois de a barra deixar de existir.
    procedure Disconnect;

    function GetTypeInfoCount(out ACount: LongInt): HRESULT; stdcall;
    function GetTypeInfo(AIndex, ALocale: LongInt; out AInfo): HRESULT; stdcall;
    function GetIDsOfNames(const AGuid: TGUID; ANames: Pointer; ACount, ALocale: LongInt; AIds: Pointer): HRESULT; stdcall;
    function Invoke(AId: LongInt; const AGuid: TGUID; ALocale: LongInt; AFlags: Word; var AParams;
      AResult, AExcept, AArg: Pointer): HRESULT; stdcall;

    function get_accParent(out AParent: IDispatch): HRESULT; stdcall;
    function get_accChildCount(out ACount: LongInt): HRESULT; stdcall;
    function get_accChild(AChild: TVarData; out ADispatch: IDispatch): HRESULT; stdcall;
    function get_accName(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accValue(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accDescription(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accRole(AChild: TVarData; out ARole: TVarData): HRESULT; stdcall;
    function get_accState(AChild: TVarData; out AState: TVarData): HRESULT; stdcall;
    function get_accHelp(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accHelpTopic(out AFile: PWideChar; AChild: TVarData; out ATopic: LongInt): HRESULT; stdcall;
    function get_accKeyboardShortcut(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function get_accFocus(out AChild: TVarData): HRESULT; stdcall;
    function get_accSelection(out AChildren: TVarData): HRESULT; stdcall;
    function get_accDefaultAction(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
    function accSelect(AFlags: LongInt; AChild: TVarData): HRESULT; stdcall;
    function accLocation(out ALeft, ATop, AWidth, AHeight: LongInt; AChild: TVarData): HRESULT; stdcall;
    function accNavigate(ADirection: LongInt; AStart: TVarData; out AEnd: TVarData): HRESULT; stdcall;
    function accHitTest(ALeft, ATop: LongInt; out AChild: TVarData): HRESULT; stdcall;
    function accDoDefaultAction(AChild: TVarData): HRESULT; stdcall;
    function put_accName(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
    function put_accValue(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
  end;

const
  OBJID_CLIENT = DWORD($FFFFFFFC);
  EVENT_OBJECT_FOCUS = $8005;
  EVENT_OBJECT_NAMECHANGE = $800C;

procedure NotifyWinEvent(AEvent: DWORD; AWnd: HWND; AObject, AChild: LongInt); stdcall;
  external 'user32.dll';
function LresultFromObject(const AGuid: TGUID; AWParam: WPARAM; AObject: IUnknown): LRESULT; stdcall;
  external 'oleacc.dll';
function AccessibleObjectFromWindow(AWnd: HWND; AObject: DWORD; const AGuid: TGUID; out AResult): HRESULT; stdcall;
  external 'oleacc.dll';

implementation

const
  OBJID_WINDOW = 0;
  DISP_E_MEMBERNOTFOUND = HRESULT($80020003);
  CO_E_OBJNOTCONNECTED = HRESULT($800401FD);

  ROLE_SYSTEM_GROUPING = $14;
  ROLE_SYSTEM_PUSHBUTTON = $2B;
  STATE_SYSTEM_UNAVAILABLE = $1;
  STATE_SYSTEM_FOCUSED = $4;
  STATE_SYSTEM_FOCUSABLE = $100000;

resourcestring
  rsPressionar = 'Pressionar';

function SysAllocString(AText: PWideChar): PWideChar; stdcall; external 'oleaut32.dll';

procedure SetInteger(out AResult: TVarData; AValue: LongInt);
begin
  AResult := Default(TVarData);
  AResult.vtype := varInteger;
  AResult.vinteger := AValue;
end;

{ THyeTitleAccess }

constructor THyeTitleAccess.Create(AInfo: THyeTitleInfo);
begin
  inherited Create;
  FInfo := AInfo;
end;

destructor THyeTitleAccess.Destroy;
begin
  FInfo.Free;
  inherited Destroy;
end;

procedure THyeTitleAccess.Disconnect;
begin
  FreeAndNil(FInfo);
end;

function THyeTitleAccess.IsBar(const AChild: TVarData): Boolean;
begin
  Result := (AChild.vtype = varInteger) and (AChild.vinteger = 0);
end;

// 0 se não é um botão.
function THyeTitleAccess.ButtonOf(const AChild: TVarData): Integer;
begin
  Result := 0;
  if (AChild.vtype = varInteger) and (AChild.vinteger > 0) and (AChild.vinteger <= FInfo.ButtonCount) then
    Result := AChild.vinteger;
end;

function THyeTitleAccess.ChildWindow(AIndex: Integer): HWND;
begin
  Result := GetWindow(FInfo.Handle, GW_CHILD);
  while (Result <> 0) and (AIndex > 1) do
  begin
    Result := GetWindow(Result, GW_HWNDNEXT);
    Dec(AIndex);
  end;
end;

function THyeTitleAccess.Text(AFound: Boolean; const AValue: string; out AText: PWideChar): HRESULT;
begin
  AText := nil;
  if not AFound then
    Exit(E_INVALIDARG);
  if AValue = '' then
    Exit(S_FALSE);
  AText := SysAllocString(PWideChar(UTF8Decode(AValue)));
  Result := S_OK;
end;

function THyeTitleAccess.GetTypeInfoCount(out ACount: LongInt): HRESULT; stdcall;
begin
  ACount := 0;
  Result := S_OK;
end;

function THyeTitleAccess.GetTypeInfo(AIndex, ALocale: LongInt; out AInfo): HRESULT; stdcall;
begin
  Pointer(AInfo) := nil;
  Result := E_NOTIMPL;
end;

function THyeTitleAccess.GetIDsOfNames(const AGuid: TGUID; ANames: Pointer; ACount, ALocale: LongInt;
  AIds: Pointer): HRESULT; stdcall;
begin
  Result := E_NOTIMPL;
end;

function THyeTitleAccess.Invoke(AId: LongInt; const AGuid: TGUID; ALocale: LongInt; AFlags: Word; var AParams;
  AResult, AExcept, AArg: Pointer): HRESULT; stdcall;
begin
  Result := E_NOTIMPL;
end;

function THyeTitleAccess.get_accParent(out AParent: IDispatch): HRESULT; stdcall;
begin
  AParent := nil;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  Result := AccessibleObjectFromWindow(FInfo.Handle, OBJID_WINDOW, IDispatch, AParent);
end;

function THyeTitleAccess.get_accChildCount(out ACount: LongInt): HRESULT; stdcall;
var
  Wnd: HWND;
begin
  ACount := 0;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  ACount := FInfo.ButtonCount;
  Wnd := GetWindow(FInfo.Handle, GW_CHILD);
  while Wnd <> 0 do
  begin
    Inc(ACount);
    Wnd := GetWindow(Wnd, GW_HWNDNEXT);
  end;
  Result := S_OK;
end;

// Botão não é objeto: a resposta S_FALSE manda perguntar dele aqui mesmo, pelo número.
function THyeTitleAccess.get_accChild(AChild: TVarData; out ADispatch: IDispatch): HRESULT; stdcall;
var
  Wnd: HWND;
begin
  ADispatch := nil;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if ButtonOf(AChild) > 0 then
    Exit(S_FALSE);
  if (AChild.vtype <> varInteger) or (AChild.vinteger <= 0) then
    Exit(E_INVALIDARG);
  Wnd := ChildWindow(AChild.vinteger - FInfo.ButtonCount);
  if Wnd = 0 then
    Exit(E_INVALIDARG);
  Result := AccessibleObjectFromWindow(Wnd, OBJID_WINDOW, IDispatch, ADispatch);
end;

function THyeTitleAccess.get_accName(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if IsBar(AChild) then
    Result := Text(True, FInfo.Title, AText)
  else if ButtonOf(AChild) > 0 then
    Result := Text(True, FInfo.ButtonName(ButtonOf(AChild)), AText)
  else
    Result := E_INVALIDARG;
end;

function THyeTitleAccess.get_accValue(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accDescription(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accRole(AChild: TVarData; out ARole: TVarData): HRESULT; stdcall;
begin
  ARole := Default(TVarData);
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  Result := S_OK;
  if IsBar(AChild) then
    SetInteger(ARole, ROLE_SYSTEM_GROUPING)
  else if ButtonOf(AChild) > 0 then
    SetInteger(ARole, ROLE_SYSTEM_PUSHBUTTON)
  else
    Result := E_INVALIDARG;
end;

function THyeTitleAccess.get_accState(AChild: TVarData; out AState: TVarData): HRESULT; stdcall;
var
  State, Index: LongInt;
begin
  AState := Default(TVarData);
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  Index := ButtonOf(AChild);
  if (Index = 0) and not IsBar(AChild) then
    Exit(E_INVALIDARG);
  State := 0;
  if FInfo.Focusable then
    State := STATE_SYSTEM_FOCUSABLE;
  if (Index > 0) and not FInfo.ButtonEnabled(Index) then
    State := STATE_SYSTEM_UNAVAILABLE
  else if (Index > 0) and (FInfo.FocusedButton = Index) then
    State := State or STATE_SYSTEM_FOCUSED;
  SetInteger(AState, State);
  Result := S_OK;
end;

function THyeTitleAccess.get_accHelp(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accHelpTopic(out AFile: PWideChar; AChild: TVarData; out ATopic: LongInt): HRESULT; stdcall;
begin
  AFile := nil;
  ATopic := 0;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accKeyboardShortcut(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accFocus(out AChild: TVarData): HRESULT; stdcall;
begin
  AChild := Default(TVarData);
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if FInfo.FocusedButton = 0 then
    Exit(S_FALSE);
  SetInteger(AChild, FInfo.FocusedButton);
  Result := S_OK;
end;

function THyeTitleAccess.get_accSelection(out AChildren: TVarData): HRESULT; stdcall;
begin
  AChildren := Default(TVarData);
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.get_accDefaultAction(AChild: TVarData; out AText: PWideChar): HRESULT; stdcall;
begin
  AText := nil;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if IsBar(AChild) then
    Exit(DISP_E_MEMBERNOTFOUND);
  Result := Text(ButtonOf(AChild) > 0, rsPressionar, AText);
end;

function THyeTitleAccess.accSelect(AFlags: LongInt; AChild: TVarData): HRESULT; stdcall;
begin
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.accLocation(out ALeft, ATop, AWidth, AHeight: LongInt; AChild: TVarData): HRESULT; stdcall;
var
  R: Windows.TRect;
begin
  ALeft := 0;
  ATop := 0;
  AWidth := 0;
  AHeight := 0;
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if IsBar(AChild) then
    Windows.GetWindowRect(FInfo.Handle, R)
  else if ButtonOf(AChild) > 0 then
    R := FInfo.ButtonBounds(ButtonOf(AChild))
  else
    Exit(E_INVALIDARG);
  ALeft := R.Left;
  ATop := R.Top;
  AWidth := R.Right - R.Left;
  AHeight := R.Bottom - R.Top;
  Result := S_OK;
end;

function THyeTitleAccess.accNavigate(ADirection: LongInt; AStart: TVarData; out AEnd: TVarData): HRESULT; stdcall;
begin
  AEnd := Default(TVarData);
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.accHitTest(ALeft, ATop: LongInt; out AChild: TVarData): HRESULT; stdcall;
var
  P: Windows.TPoint;
  R: Windows.TRect;
  I: Integer;
  Wnd: HWND;
  Child: IDispatch;
begin
  AChild := Default(TVarData);
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  P := Types.Point(ALeft, ATop);
  Windows.GetWindowRect(FInfo.Handle, R);
  if not Windows.PtInRect(R, P) then
    Exit(S_FALSE);
  for I := 1 to FInfo.ButtonCount do
  begin
    R := FInfo.ButtonBounds(I);
    if Windows.PtInRect(R, P) then
    begin
      SetInteger(AChild, I);
      Exit(S_OK);
    end;
  end;
  Windows.ScreenToClient(FInfo.Handle, P);
  Wnd := ChildWindowFromPointEx(FInfo.Handle, P, CWP_SKIPINVISIBLE);
  if (Wnd <> 0) and (Wnd <> FInfo.Handle)
    and (AccessibleObjectFromWindow(Wnd, OBJID_WINDOW, IDispatch, Child) = S_OK) then
  begin
    AChild.vtype := varDispatch;
    AChild.vdispatch := Pointer(Child);
    Child._AddRef;   // a referência passa a ser de quem chamou
  end
  else
    SetInteger(AChild, 0);
  Result := S_OK;
end;

function THyeTitleAccess.accDoDefaultAction(AChild: TVarData): HRESULT; stdcall;
begin
  if FInfo = nil then
    Exit(CO_E_OBJNOTCONNECTED);
  if ButtonOf(AChild) = 0 then
    Exit(DISP_E_MEMBERNOTFOUND);
  FInfo.Press(ButtonOf(AChild));
  Result := S_OK;
end;

function THyeTitleAccess.put_accName(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
begin
  Result := DISP_E_MEMBERNOTFOUND;
end;

function THyeTitleAccess.put_accValue(AChild: TVarData; AText: PWideChar): HRESULT; stdcall;
begin
  Result := DISP_E_MEMBERNOTFOUND;
end;

end.
