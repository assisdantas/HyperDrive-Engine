unit HyeTheme;

{ THyeTheme: as cores da aplicação num lugar só, com troca de tema nas telas abertas.

    HyeTheme1.ThemeName := 'Verde';
    pnlTotal.Color := HyeThemeColor(tcTotal);

  Solte um na tela principal: o tema vale para a aplicação inteira, e os outros componentes
  Hyperdrive Engine o seguem sozinhos. ApplyTo(Self), no fim do FormCreate, inclui o resto da tela.

  O tema fica no THyeThemeHub, um componente do Application que só tem nome enquanto houver
  THyeTheme ligado. Os outros pacotes não dependem deste: acham o hub pelo nome e falam com ele por
  mensagens de texto (DispatchStr), com os registros THyeThemeMessage e THyeThemeCardMessage. Cada
  componente repete a declaração do registro que usa: mudar um campo exige mudar em todos.

  Só na thread principal. Só Windows (GDI+).

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Windows, Classes, SysUtils, Types, Math, Controls, Graphics, Forms, ImgList, Grids, DBGrids, StdCtrls;

type
  { As cores, pelo papel. Cor nova entra no fim: a ordem faz parte das mensagens. }
  THyeThemeColor = (tcBrand, tcBackground, tcSurface, tcBorder, tcText, tcSoftText, tcHeader, tcSelection, tcTotal,
    tcZebra, tcCredit, tcDebit, tcNegative, tcHighlight);
  THyeThemeColors = array[THyeThemeColor] of TColor;

  EHyeTheme = class(Exception);

  { THyeThemeItem: um tema da aplicação. Começa com as cores do Azul. }

  THyeThemeItem = class(TCollectionItem)
  private
    FName: string;
    FColors: THyeThemeColors;
    function GetColor(AIndex: THyeThemeColor): TColor;
    procedure SetColor(AIndex: THyeThemeColor; AValue: TColor);
    procedure SetName(const AValue: string);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(ASource: TPersistent); override;
    property Colors: THyeThemeColors read FColors;
  published
    property Name: string read FName write SetName;
    property Brand: TColor index tcBrand read GetColor write SetColor default $004D3217;
    property Background: TColor index tcBackground read GetColor write SetColor default $00F8F5F3;
    property Surface: TColor index tcSurface read GetColor write SetColor default $00FFFFFF;
    property Border: TColor index tcBorder read GetColor write SetColor default $00EAE2DC;
    property Text: TColor index tcText read GetColor write SetColor default $0036281B;
    property SoftText: TColor index tcSoftText read GetColor write SetColor default $007D6B5B;
    property Header: TColor index tcHeader read GetColor write SetColor default $00F7F2EE;
    property Selection: TColor index tcSelection read GetColor write SetColor default $00FAE8D9;
    property Total: TColor index tcTotal read GetColor write SetColor default $00F4ECE6;
    property Zebra: TColor index tcZebra read GetColor write SetColor default $00FCFAF8;
    property Credit: TColor index tcCredit read GetColor write SetColor default $00AD5C0B;
    property Debit: TColor index tcDebit read GetColor write SetColor default $002B82D9;
    property Negative: TColor index tcNegative read GetColor write SetColor default $001823B4;
    property Highlight: TColor index tcHighlight read GetColor write SetColor default $00AD5C0B;
  end;

  { THyeThemeItems }

  THyeThemeItems = class(TOwnedCollection)
  private
    function GetItem(AIndex: Integer): THyeThemeItem;
  protected
    procedure Update(AItem: TCollectionItem); override;
  public
    function Add: THyeThemeItem;
    function Find(const AName: string): THyeThemeItem;
    property Items[AIndex: Integer]: THyeThemeItem read GetItem; default;
  end;

  { THyeTheme }

  THyeTheme = class(TComponent)
  private
    FActive: Boolean;
    FThemeName: string;
    FThemes: THyeThemeItems;
    FOnChange: TNotifyEvent;
    function GetThemeName: string;
    function IsThemeNameStored: Boolean;
    procedure SetActive(AValue: Boolean);
    procedure SetThemeName(const AValue: string);
    procedure SetThemes(AValue: THyeThemeItems);
    procedure ThemesChanged;
    procedure UpdateHub;
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { Põe a tela no tema: o fundo dela vira a cor de fundo e, a cada troca, o que nela tem uma cor do
      tema anterior (Color ou Font.Color) passa para a equivalente. Uma vez por tela. }
    procedure ApplyTo(AForm: TCustomForm);
    { Veste uma grade: sem linhas verticais nem indicador, cabeçalho claro, linhas alternadas. As cores
      acompanham a troca de tema. Chame depois de atribuir o OnPrepareCanvas da grade. }
    procedure StyleGrid(AGrid: TCustomGrid);
    { Refaz a lista com ícones da fonte Segoe MDL2 Assets, um por código, na ordem. A cor acompanha a
      troca de tema. Com AImages.Scaled, sai uma imagem para cada escala do monitor. }
    procedure FillIcons(AImages: TCustomImageList; const ACodes: array of Word; AColor: THyeThemeColor = tcBrand);
    function HasTheme(const AName: string): Boolean;
    // Os nomes, na ordem em que foram definidos, para montar um menu.
    procedure GetThemeNames(AList: TStrings);
  published
    // False: tudo volta à aparência sem tema.
    property Active: Boolean read FActive write SetActive default True;
    { Azul, Verde, Grafite, um de Themes ou um de RegisterHyeTheme. É um só para a aplicação: com mais
      de um THyeTheme, todos mudam juntos. Nome que não existe dá erro. }
    property ThemeName: string read GetThemeName write SetThemeName stored IsThemeNameStored;
    // Temas da aplicação. O que tiver o nome de um pronto fica no lugar dele.
    property Themes: THyeThemeItems read FThemes write SetThemes;
    // Depois da troca, com tudo já nas cores novas.
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

{ Registra ou substitui um tema por código. Vale antes ou depois de criar o THyeTheme. }
procedure RegisterHyeTheme(const AName: string; const AColors: THyeThemeColors);

// A cor do tema atual. Sem tema, a do Azul.
function HyeThemeColor(AColor: THyeThemeColor): TColor;

procedure Register;

implementation

// Ícones da paleta; as imagens estão em icons\.
{$R hyetheme_icons.res}

resourcestring
  rsTemaInvalido = 'Não existe o tema "%s".';
  rsNomeVazio = 'Informe o nome do tema.';

const
  HUB_NAME = 'HyeThemeHub';

type
  THyeThemeEntry = record
    Name: string;
    Colors: THyeThemeColors;
  end;

const
  BUILT_IN: array[0..2] of THyeThemeEntry = (
    (Name: 'Azul'; Colors: ($004D3217, $00F8F5F3, $00FFFFFF, $00EAE2DC, $0036281B, $007D6B5B, $00F7F2EE,
      $00FAE8D9, $00F4ECE6, $00FCFAF8, $00AD5C0B, $002B82D9, $001823B4, $00AD5C0B)),
    (Name: 'Verde'; Colors: ($002D5314, $00F5F8F4, $00FFFFFF, $00DFE7DC, $00212A1B, $005D6956, $00EFF4ED,
      $00DDEBD6, $00E6EFE3, $00F9FBF8, $00457A1F, $000A68C2, $001823B4, $00457A1F)),
    (Name: 'Grafite'; Colors: ($00362F2B, $00F6F5F5, $00FFFFFF, $00E4E1E0, $0026211F, $006B615C, $00F2F0EF,
      $00EAE3DF, $00EBE8E6, $00FBFAFA, $00A56E3B, $000A68C2, $001823B4, $00A56E3B)));

type
  { Do hub para os controles ('HyeThemeChanged') e de quem pergunta para o hub ('HyeThemeColors').
    Colors e OldColors: vetores de TColor na ordem de THyeThemeColor; nil = sem tema. }
  THyeThemeMessage = record
    Name: string[31];
    Handled: Boolean;     // quem segue o tema sozinho marca
    Count: Integer;
    Colors, OldColors: PColor;
  end;

  // 'HyeThemeCard': retângulo de cantos arredondados e bordas suaves. Border = clNone: sem contorno.
  THyeThemeCardMessage = record
    Name: string[31];
    Canvas: TCanvas;
    Bounds: TRect;
    Radius: Integer;
    Fill, Border: TColor;
  end;

  { THyeThemeHub }

  THyeThemeHub = class(TComponent)
  private
    FClients: TFPList;    // THyeTheme ligados
    FForms: TFPList;      // telas de ApplyTo
    FPlainColors: array of TColor;   // o fundo delas antes do tema
    FThemeName: string;   // pode ainda não existir: vale quando for registrado
    FColors: THyeThemeColors;
    FReady: Boolean;      // há tema
    FUsed: Boolean;       // FColors já valeu: há telas com essas cores
    FToken: ULONG_PTR;
    function Find(const AName: string; out AColors: THyeThemeColors): Boolean;
    procedure Notify(AOld, ANew: PColor);
    function IsApplied(AControl: TControl): Boolean;
    procedure QueryColors(var Message: THyeThemeMessage); message 'HyeThemeColors';
    procedure DrawCard(var Message: THyeThemeCardMessage); message 'HyeThemeCard';
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AddClient(AClient: THyeTheme);
    procedure RemoveClient(AClient: THyeTheme);
    procedure Select(const AName: string);
    procedure Refresh;
    procedure ApplyTo(AForm: TCustomForm);
  end;

var
  Hub: THyeThemeHub = nil;
  Registered: array of THyeThemeEntry;

type
  // Só para alcançar as propriedades protegidas.
  TOpenGrid = class(TCustomGrid);

  { TGridLook: o que StyleGrid pôs numa grade. É da grade e some com ela. }

  TGridLook = class(TComponent)
  private
    FColors: THyeThemeColors;        // as cores em uso na grade
    FOnPrepare: TOnPrepareCanvasEvent;
    FOnPrepareDB: TPrepareDbGridCanvasEvent;
    procedure FixSelected(ACanvas: TCanvas; AState: TGridDrawState);
    procedure PrepareCanvas(Sender: TObject; ACol, ARow: Integer; AState: TGridDrawState);
    procedure PrepareCanvasDB(Sender: TObject; DataCol: Integer; Column: TColumn; AState: TGridDrawState);
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  public
    procedure Dress(const AColors: THyeThemeColors);
  end;

  { TIconLook: os ícones que FillIcons pôs numa lista. É da lista e some com ela. }

  TIconLook = class(TComponent)
  private
    FCodes: array of Word;
    FColor: THyeThemeColor;
    procedure ThemeChanged(var Message: THyeThemeMessage); message 'HyeThemeChanged';
  public
    procedure Draw(AColor: TColor);
  end;

procedure Register;
begin
  RegisterComponents('Hyperdrive Engine', [THyeTheme]);
end;

{ ---------------------------------------------------------------- GDI+ }

const
  GDIP = 'gdiplus.dll';
  SMOOTHING_ANTIALIAS = 4;
  UNIT_PIXEL = 2;

type
  TGdipStartup = record
    Version: Cardinal;
    DebugCallback: Pointer;
    NoThread, NoCodecs: LongBool;
  end;

function GdiplusStartup(out AToken: ULONG_PTR; const AInput: TGdipStartup; AOutput: Pointer): Integer; stdcall; external GDIP;
procedure GdiplusShutdown(AToken: ULONG_PTR); stdcall; external GDIP;
function GdipCreateFromHDC(ADC: HDC; out AGraphics: Pointer): Integer; stdcall; external GDIP;
function GdipDeleteGraphics(AGraphics: Pointer): Integer; stdcall; external GDIP;
function GdipSetSmoothingMode(AGraphics: Pointer; AMode: Integer): Integer; stdcall; external GDIP;
function GdipCreatePath(AMode: Integer; out APath: Pointer): Integer; stdcall; external GDIP;
function GdipDeletePath(APath: Pointer): Integer; stdcall; external GDIP;
function GdipAddPathArc(APath: Pointer; X, Y, W, H, AStart, ASweep: Single): Integer; stdcall; external GDIP;
function GdipClosePathFigure(APath: Pointer): Integer; stdcall; external GDIP;
function GdipCreateSolidFill(AColor: Cardinal; out ABrush: Pointer): Integer; stdcall; external GDIP;
function GdipDeleteBrush(ABrush: Pointer): Integer; stdcall; external GDIP;
function GdipCreatePen1(AColor: Cardinal; AWidth: Single; AUnit: Integer; out APen: Pointer): Integer; stdcall; external GDIP;
function GdipDeletePen(APen: Pointer): Integer; stdcall; external GDIP;
function GdipFillPath(AGraphics, ABrush, APath: Pointer): Integer; stdcall; external GDIP;
function GdipDrawPath(AGraphics, APen, APath: Pointer): Integer; stdcall; external GDIP;

function Argb(AColor: TColor): Cardinal;
begin
  AColor := ColorToRGB(AColor);
  Result := $FF000000 or (Cardinal(Red(AColor)) shl 16) or (Cardinal(Green(AColor)) shl 8) or Blue(AColor);
end;

procedure THyeThemeHub.DrawCard(var Message: THyeThemeCardMessage);
var
  Graphics, Path, Tool: Pointer;
  X, Y, W, H, D: Single;
begin
  X := Message.Bounds.Left;
  Y := Message.Bounds.Top;
  W := Message.Bounds.Width - 1;
  H := Message.Bounds.Height - 1;
  if (W <= 0) or (H <= 0) then
    Exit;
  D := Max(1, Min(2 * Message.Radius, Min(W, H)));
  // Sem GDI+ (falta de recursos), um retângulo comum.
  if (FToken = 0) or (GdipCreateFromHDC(Message.Canvas.Handle, Graphics) <> 0) then
  begin
    Message.Canvas.Brush.Style := bsSolid;
    Message.Canvas.Brush.Color := Message.Fill;
    Message.Canvas.FillRect(Message.Bounds);
    Exit;
  end;
  GdipSetSmoothingMode(Graphics, SMOOTHING_ANTIALIAS);
  GdipCreatePath(0, Path);
  GdipAddPathArc(Path, X, Y, D, D, 180, 90);
  GdipAddPathArc(Path, X + W - D, Y, D, D, 270, 90);
  GdipAddPathArc(Path, X + W - D, Y + H - D, D, D, 0, 90);
  GdipAddPathArc(Path, X, Y + H - D, D, D, 90, 90);
  GdipClosePathFigure(Path);
  GdipCreateSolidFill(Argb(Message.Fill), Tool);
  GdipFillPath(Graphics, Tool, Path);
  GdipDeleteBrush(Tool);
  if Message.Border <> clNone then
  begin
    GdipCreatePen1(Argb(Message.Border), 1, UNIT_PIXEL, Tool);
    GdipDrawPath(Graphics, Tool, Path);
    GdipDeletePen(Tool);
  end;
  GdipDeletePath(Path);
  GdipDeleteGraphics(Graphics);
end;

{ ---------------------------------------------------------------- THyeThemeHub }

constructor THyeThemeHub.Create(AOwner: TComponent);
var
  Input: TGdipStartup;
begin
  inherited Create(AOwner);
  FClients := TFPList.Create;
  FForms := TFPList.Create;
  Input := Default(TGdipStartup);
  Input.Version := 1;
  if GdiplusStartup(FToken, Input, nil) <> 0 then
    FToken := 0;
end;

destructor THyeThemeHub.Destroy;
begin
  Hub := nil;
  if FToken <> 0 then
    GdiplusShutdown(FToken);
  FreeAndNil(FClients);
  FreeAndNil(FForms);
  inherited Destroy;
end;

procedure THyeThemeHub.Notification(AComponent: TComponent; Operation: TOperation);
var
  I: Integer;
begin
  inherited Notification(AComponent, Operation);
  if (Operation <> opRemove) or not Assigned(FForms) then
    Exit;
  I := FForms.IndexOf(AComponent);
  if I < 0 then
    Exit;
  FForms.Delete(I);
  Delete(FPlainColors, I, 1);
end;

procedure THyeThemeHub.ApplyTo(AForm: TCustomForm);
var
  Plain: TColor;
begin
  if FForms.IndexOf(AForm) >= 0 then
    Exit;
  FForms.Add(AForm);
  // clDefault não serve para voltar: a LCL o passa aos filhos com ParentColor, e a TToolBar fica branca.
  Plain := AForm.Color;
  if Plain = clDefault then
    Plain := clBtnFace;
  Insert(Plain, FPlainColors, Length(FPlainColors));
  AForm.FreeNotification(Self);
  if FReady then
    AForm.Color := FColors[tcBackground];
end;

procedure THyeThemeHub.AddClient(AClient: THyeTheme);
begin
  if FClients.IndexOf(AClient) < 0 then
    FClients.Add(AClient);
end;

// O último a sair leva o tema: os controles voltam à aparência de sempre.
procedure THyeThemeHub.RemoveClient(AClient: THyeTheme);
var
  I: Integer;
begin
  FClients.Remove(AClient);
  if (FClients.Count > 0) or not FReady then
    Exit;
  FReady := False;
  Name := '';   // quem perguntar daqui em diante não acha o tema
  if Application.Terminated then
    Exit;
  Notify(@FColors, nil);
  for I := 0 to FForms.Count - 1 do
    if TCustomForm(FForms[I]).Color = FColors[tcBackground] then
      TCustomForm(FForms[I]).Color := FPlainColors[I];
end;

function THyeThemeHub.Find(const AName: string; out AColors: THyeThemeColors): Boolean;
var
  I: Integer;
  Item: THyeThemeItem;
begin
  Result := True;
  for I := 0 to FClients.Count - 1 do
  begin
    Item := THyeTheme(FClients[I]).Themes.Find(AName);
    if Assigned(Item) then
    begin
      AColors := Item.Colors;
      Exit;
    end;
  end;
  for I := 0 to High(Registered) do
    if SameText(Registered[I].Name, AName) then
    begin
      AColors := Registered[I].Colors;
      Exit;
    end;
  for I := 0 to High(BUILT_IN) do
    if SameText(BUILT_IN[I].Name, AName) then
    begin
      AColors := BUILT_IN[I].Colors;
      Exit;
    end;
  Result := False;
end;

procedure THyeThemeHub.Select(const AName: string);
begin
  if FReady and (AName = FThemeName) then
    Exit;
  FThemeName := AName;
  Refresh;
end;

// Relê o tema escolhido. O que ainda não existe espera o registro, com o atual ou o Azul no lugar.
procedure THyeThemeHub.Refresh;
var
  Old, New: THyeThemeColors;
  I: Integer;
  Clients: TFPList;
begin
  if not Find(FThemeName, New) then
    if FReady then
      New := FColors
    else
      New := BUILT_IN[0].Colors;
  if FReady and CompareMem(@New, @FColors, SizeOf(New)) then
    Exit;
  Old := FColors;
  FColors := New;
  if FReady then
    Notify(@Old, @FColors)
  else
  begin
    FReady := True;
    Name := HUB_NAME;
    if FUsed then
      Notify(@Old, @FColors)   // desligado e ligado de novo: as telas ainda têm as cores antigas
    else
      Notify(nil, @FColors);
    FUsed := True;
    for I := 0 to FForms.Count - 1 do
      TCustomForm(FForms[I]).Color := FColors[tcBackground];
  end;
  // Um OnChange pode destruir ou desligar um THyeTheme, e com ele este objeto.
  Clients := TFPList.Create;
  try
    Clients.Assign(FClients);
    for I := 0 to Clients.Count - 1 do
      if Assigned(Hub) and (Hub.FClients.IndexOf(Clients[I]) >= 0) and Assigned(THyeTheme(Clients[I]).OnChange) then
        THyeTheme(Clients[I]).OnChange(THyeTheme(Clients[I]));
  finally
    Clients.Free;
  end;
end;

type
  // Só para alcançar Color e Font.
  TOpenControl = class(TControl);

// A tela, ou a tela em volta, está em ApplyTo.
function THyeThemeHub.IsApplied(AControl: TControl): Boolean;
begin
  while Assigned(AControl) and (FForms.IndexOf(AControl) < 0) do
    AControl := AControl.Parent;
  Result := Assigned(AControl);
end;

{ Avisa todos os componentes da aplicação. Quem não conhece o aviso, numa tela de ApplyTo, tem as cores
  do tema anterior trocadas pelas equivalentes. }
procedure THyeThemeHub.Notify(AOld, ANew: PColor);

  function NewColor(AColor: TColor): TColor;
  var
    I: Integer;
  begin
    for I := 0 to Length(THyeThemeColors) - 1 do
      if AOld[I] = AColor then
        Exit(ANew[I]);
    Result := AColor;
  end;

  procedure Recolor(AControl: TOpenControl);
  begin
    if not AControl.ParentColor and (NewColor(AControl.Color) <> AControl.Color) then
      AControl.Color := NewColor(AControl.Color);
    if not AControl.ParentFont and (NewColor(AControl.Font.Color) <> AControl.Font.Color) then
      AControl.Font.Color := NewColor(AControl.Font.Color);
    AControl.Invalidate;
  end;

  procedure Tell(AComponent: TComponent);
  var
    Msg: THyeThemeMessage;
    I: Integer;
  begin
    Msg.Name := 'HyeThemeChanged';
    Msg.Handled := False;
    Msg.Count := Length(THyeThemeColors);
    Msg.Colors := ANew;
    Msg.OldColors := AOld;
    AComponent.DispatchStr(Msg);
    if not Msg.Handled and Assigned(AOld) and Assigned(ANew) and (AComponent is TControl)
      and IsApplied(TControl(AComponent)) then
      Recolor(TOpenControl(AComponent));
    for I := 0 to AComponent.ComponentCount - 1 do
      Tell(AComponent.Components[I]);
    // Controle criado sem dono só aparece aqui.
    if AComponent is TWinControl then
      for I := 0 to TWinControl(AComponent).ControlCount - 1 do
        if TWinControl(AComponent).Controls[I].Owner = nil then
          Tell(TWinControl(AComponent).Controls[I]);
  end;

var
  I: Integer;
begin
  Tell(Application);
  for I := 0 to Screen.CustomFormCount - 1 do
    if Screen.CustomForms[I].Owner = nil then
      Tell(Screen.CustomForms[I]);
  for I := 0 to Screen.DataModuleCount - 1 do
    if Screen.DataModules[I].Owner = nil then
      Tell(Screen.DataModules[I]);
end;

procedure THyeThemeHub.QueryColors(var Message: THyeThemeMessage);
begin
  if not FReady then
    Exit;
  Message.Count := Length(THyeThemeColors);
  Message.Colors := @FColors;
  Message.OldColors := nil;
end;

{ ---------------------------------------------------------------- THyeThemeItem }

constructor THyeThemeItem.Create(ACollection: TCollection);
begin
  FColors := BUILT_IN[0].Colors;
  inherited Create(ACollection);
end;

procedure THyeThemeItem.Assign(ASource: TPersistent);
begin
  if ASource is THyeThemeItem then
  begin
    FName := THyeThemeItem(ASource).FName;
    FColors := THyeThemeItem(ASource).FColors;
    Changed(False);
  end
  else
    inherited Assign(ASource);
end;

function THyeThemeItem.GetDisplayName: string;
begin
  Result := FName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

function THyeThemeItem.GetColor(AIndex: THyeThemeColor): TColor;
begin
  Result := FColors[AIndex];
end;

procedure THyeThemeItem.SetColor(AIndex: THyeThemeColor; AValue: TColor);
begin
  if FColors[AIndex] = AValue then
    Exit;
  FColors[AIndex] := AValue;
  Changed(False);
end;

procedure THyeThemeItem.SetName(const AValue: string);
begin
  if FName = AValue then
    Exit;
  FName := AValue;
  Changed(False);
end;

{ THyeThemeItems }

function THyeThemeItems.GetItem(AIndex: Integer): THyeThemeItem;
begin
  Result := THyeThemeItem(inherited Items[AIndex]);
end;

function THyeThemeItems.Add: THyeThemeItem;
begin
  Result := THyeThemeItem(inherited Add);
end;

function THyeThemeItems.Find(const AName: string): THyeThemeItem;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if (AName <> '') and SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

procedure THyeThemeItems.Update(AItem: TCollectionItem);
begin
  inherited Update(AItem);
  (Owner as THyeTheme).ThemesChanged;
end;

{ ---------------------------------------------------------------- THyeTheme }

constructor THyeTheme.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FActive := True;
  FThemeName := BUILT_IN[0].Name;
  FThemes := THyeThemeItems.Create(Self, THyeThemeItem);
  // Criado por código, não passa por Loaded: liga já. O que vem de um .lfm espera as propriedades.
  if (AOwner = nil) or (AOwner.ComponentState * [csLoading, csReading, csDesigning] = []) then
  begin
    if Assigned(Hub) and Hub.FReady then
      FThemeName := Hub.FThemeName;
    UpdateHub;
  end;
end;

destructor THyeTheme.Destroy;
begin
  FOnChange := nil;
  if Assigned(Hub) and (Hub.FClients.IndexOf(Self) >= 0) then
    Hub.RemoveClient(Self);
  FreeAndNil(FThemes);
  inherited Destroy;
end;

procedure THyeTheme.Loaded;
begin
  inherited Loaded;
  UpdateHub;
end;

// No designer nada muda: o tema pegaria também os forms dos outros projetos abertos.
procedure THyeTheme.UpdateHub;
begin
  if ComponentState * [csLoading, csDesigning, csDestroying] <> [] then
    Exit;
  if FActive then
  begin
    if not Assigned(Hub) then
      Hub := THyeThemeHub.Create(Application);
    Hub.AddClient(Self);
    Hub.Select(FThemeName);
  end
  else if Assigned(Hub) and (Hub.FClients.IndexOf(Self) >= 0) then
  begin
    FThemeName := Hub.FThemeName;
    Hub.RemoveClient(Self);
  end;
end;

procedure THyeTheme.SetActive(AValue: Boolean);
begin
  if FActive = AValue then
    Exit;
  FActive := AValue;
  UpdateHub;
end;

function THyeTheme.GetThemeName: string;
begin
  Result := FThemeName;
  if FActive and Assigned(Hub) and (Hub.FClients.IndexOf(Self) >= 0) then
    Result := Hub.FThemeName;
end;

function THyeTheme.IsThemeNameStored: Boolean;
begin
  Result := FThemeName <> BUILT_IN[0].Name;
end;

procedure THyeTheme.SetThemeName(const AValue: string);
begin
  if (ComponentState * [csLoading, csDesigning] = []) and not HasTheme(AValue) then
    raise EHyeTheme.CreateFmt(rsTemaInvalido, [AValue]);
  FThemeName := AValue;
  if FActive then
    UpdateHub;
end;

procedure THyeTheme.SetThemes(AValue: THyeThemeItems);
begin
  FThemes.Assign(AValue);
end;

procedure THyeTheme.ThemesChanged;
begin
  if FActive and Assigned(Hub) and (Hub.FClients.IndexOf(Self) >= 0) then
    Hub.Refresh;
end;

procedure THyeTheme.GetThemeNames(AList: TStrings);

  procedure Add(const AName: string);
  var
    I: Integer;
  begin
    if AName = '' then
      Exit;
    for I := 0 to AList.Count - 1 do
      if SameText(AList[I], AName) then
        Exit;
    AList.Add(AName);
  end;

  procedure AddFrom(ATheme: THyeTheme);
  var
    I: Integer;
  begin
    for I := 0 to ATheme.Themes.Count - 1 do
      Add(ATheme.Themes[I].Name);
  end;

var
  I: Integer;
begin
  AList.BeginUpdate;
  try
    AList.Clear;
    for I := 0 to High(BUILT_IN) do
      Add(BUILT_IN[I].Name);
    for I := 0 to High(Registered) do
      Add(Registered[I].Name);
    AddFrom(Self);
    if Assigned(Hub) then
      for I := 0 to Hub.FClients.Count - 1 do
        AddFrom(THyeTheme(Hub.FClients[I]));
  finally
    AList.EndUpdate;
  end;
end;

function THyeTheme.HasTheme(const AName: string): Boolean;
var
  Names: TStringList;
begin
  Names := TStringList.Create;
  try
    GetThemeNames(Names);
    Result := Names.IndexOf(AName) >= 0;
  finally
    Names.Free;
  end;
end;

procedure THyeTheme.ApplyTo(AForm: TCustomForm);
begin
  if csDesigning in ComponentState then
    Exit;
  if not Assigned(Hub) then
    Hub := THyeThemeHub.Create(Application);
  Hub.ApplyTo(AForm);
end;

// O estilo já posto em AOwner, ou nil.
function FindLook(AOwner: TComponent; AClass: TComponentClass): TComponent;
var
  I: Integer;
begin
  for I := 0 to AOwner.ComponentCount - 1 do
    if AOwner.Components[I] is AClass then
      Exit(AOwner.Components[I]);
  Result := nil;
end;

function CurrentColors: THyeThemeColors;
begin
  if Assigned(Hub) and Hub.FReady then
    Result := Hub.FColors
  else
    Result := BUILT_IN[0].Colors;
end;

procedure THyeTheme.StyleGrid(AGrid: TCustomGrid);
begin
  if (csDesigning in ComponentState) or Assigned(FindLook(AGrid, TGridLook)) then
    Exit;
  TGridLook.Create(AGrid).Dress(CurrentColors);
end;

procedure THyeTheme.FillIcons(AImages: TCustomImageList; const ACodes: array of Word; AColor: THyeThemeColor);
var
  Look: TIconLook;
  I: Integer;
begin
  if csDesigning in ComponentState then
    Exit;
  Look := TIconLook(FindLook(AImages, TIconLook));
  if Look = nil then
    Look := TIconLook.Create(AImages);
  SetLength(Look.FCodes, Length(ACodes));
  for I := 0 to High(ACodes) do
    Look.FCodes[I] := ACodes[I];
  Look.FColor := AColor;
  Look.Draw(HyeThemeColor(AColor));
end;

{ ---------------------------------------------------------------- TGridLook }

procedure TGridLook.Dress(const AColors: THyeThemeColors);
var
  Grid: TOpenGrid;
begin
  Grid := TOpenGrid(Owner);
  FColors := AColors;
  Grid.BeginUpdate;
  try
    if Owner is TDBGrid then
    begin
      TDBGrid(Owner).Options := TDBGrid(Owner).Options - [dgColLines, dgIndicator];
      // O padrão da TDBGrid mostra as barras de rolagem mesmo sem ter o que rolar.
      if Grid.ScrollBars = StdCtrls.ssBoth then
        Grid.ScrollBars := StdCtrls.ssAutoBoth;
      FOnPrepareDB := TDBGrid(Owner).OnPrepareCanvas;
      TDBGrid(Owner).OnPrepareCanvas := @PrepareCanvasDB;
    end
    else
    begin
      Grid.Options := Grid.Options - [goVertLine, goFixedVertLine];
      FOnPrepare := Grid.OnPrepareCanvas;
      Grid.OnPrepareCanvas := @PrepareCanvas;
    end;
    Grid.DefaultRowHeight := Grid.Scale96ToFont(25);
    Grid.BorderStyle := bsNone;
    Grid.Flat := True;
    Grid.TitleStyle := tsStandard;
    Grid.TitleFont.Style := [fsBold];
    Grid.FocusRectVisible := False;
    Grid.Color := AColors[tcSurface];
    Grid.AlternateColor := AColors[tcZebra];
    Grid.Font.Color := AColors[tcText];
    Grid.TitleFont.Color := AColors[tcSoftText];
    Grid.FixedColor := AColors[tcHeader];
    Grid.GridLineColor := AColors[tcHeader];
    Grid.FixedGridLineColor := AColors[tcHeader];
    Grid.SelectedColor := AColors[tcSelection];
  finally
    Grid.EndUpdate;
  end;
end;

// Só muda o que ainda está como o estilo deixou: a cor escolhida depois é do programador.
procedure TGridLook.ThemeChanged(var Message: THyeThemeMessage);
var
  Grid: TOpenGrid;
  New: THyeThemeColors;

  function Follows(AColor: TColor; AIndex: THyeThemeColor): Boolean;
  begin
    Result := AColor = FColors[AIndex];
  end;

begin
  Message.Handled := True;
  if Message.Colors = nil then
    Exit;
  Move(Message.Colors^, New, SizeOf(New));
  Grid := TOpenGrid(Owner);
  Grid.BeginUpdate;
  try
    if Follows(Grid.AlternateColor, tcZebra) then
      Grid.AlternateColor := New[tcZebra];
    if Follows(Grid.Color, tcSurface) then
      Grid.Color := New[tcSurface];
    if Follows(Grid.Font.Color, tcText) then
      Grid.Font.Color := New[tcText];
    if Follows(Grid.TitleFont.Color, tcSoftText) then
      Grid.TitleFont.Color := New[tcSoftText];
    if Follows(Grid.FixedColor, tcHeader) then
      Grid.FixedColor := New[tcHeader];
    if Follows(Grid.GridLineColor, tcHeader) then
      Grid.GridLineColor := New[tcHeader];
    if Follows(Grid.FixedGridLineColor, tcHeader) then
      Grid.FixedGridLineColor := New[tcHeader];
    if Follows(Grid.SelectedColor, tcSelection) then
      Grid.SelectedColor := New[tcSelection];
  finally
    Grid.EndUpdate;
  end;
  FColors := New;
end;

// A LCL escreve em branco na linha escolhida, o que some sobre a seleção clara.
procedure TGridLook.FixSelected(ACanvas: TCanvas; AState: TGridDrawState);
begin
  if not (gdFixed in AState) and (ACanvas.Brush.Color = FColors[tcSelection]) then
    ACanvas.Font.Color := FColors[tcText];
end;

procedure TGridLook.PrepareCanvas(Sender: TObject; ACol, ARow: Integer; AState: TGridDrawState);
begin
  FixSelected(TOpenGrid(Owner).Canvas, AState);
  if Assigned(FOnPrepare) then
    FOnPrepare(Sender, ACol, ARow, AState);
end;

procedure TGridLook.PrepareCanvasDB(Sender: TObject; DataCol: Integer; Column: TColumn; AState: TGridDrawState);
begin
  FixSelected(TOpenGrid(Owner).Canvas, AState);
  if Assigned(FOnPrepareDB) then
    FOnPrepareDB(Sender, DataCol, Column, AState);
end;

{ ---------------------------------------------------------------- TIconLook }

procedure TIconLook.ThemeChanged(var Message: THyeThemeMessage);
begin
  Message.Handled := True;
  if Assigned(Message.Colors) then
    Draw(Message.Colors[Ord(FColor)]);
end;

{ O glifo é desenhado em branco sobre preto, e o brilho de cada ponto vira a opacidade dele. As cores
  vão multiplicadas pela opacidade, como o Windows espera. }
function GlyphBitmap(ACode: Word; ASize: Integer; AColor: TColor): TBitmap;
var
  Mold: TBitmap;
  Glyph: string;
  Extent: TSize;
  Source, Target: PByte;
  X, Y, Alpha: Integer;
begin
  AColor := ColorToRGB(AColor);
  Glyph := UTF8Encode(UnicodeString(WideChar(ACode)));
  Result := TBitmap.Create;
  Mold := TBitmap.Create;
  try
    Mold.PixelFormat := pf32bit;
    Mold.SetSize(ASize, ASize);
    Mold.Canvas.Brush.Color := clBlack;
    Mold.Canvas.FillRect(0, 0, ASize, ASize);
    Mold.Canvas.Font.Name := 'Segoe MDL2 Assets';
    Mold.Canvas.Font.Height := -(ASize - 1);
    Mold.Canvas.Font.Quality := fqAntialiased;
    Mold.Canvas.Font.Color := clWhite;
    Extent := Mold.Canvas.TextExtent(Glyph);
    Mold.Canvas.TextOut((ASize - Extent.cx) div 2, (ASize - Extent.cy) div 2, Glyph);
    Result.PixelFormat := pf32bit;
    Result.SetSize(ASize, ASize);
    Result.BeginUpdate;
    for Y := 0 to ASize - 1 do
    begin
      Source := Mold.ScanLine[Y];
      Target := Result.ScanLine[Y];
      for X := 0 to ASize - 1 do
      begin
        Alpha := Source[X * 4 + 1];
        Target[X * 4] := Blue(AColor) * Alpha div 255;
        Target[X * 4 + 1] := Green(AColor) * Alpha div 255;
        Target[X * 4 + 2] := Red(AColor) * Alpha div 255;
        Target[X * 4 + 3] := Alpha;
      end;
    end;
    Result.EndUpdate;
  finally
    Mold.Free;
  end;
end;

procedure TIconLook.Draw(AColor: TColor);
var
  Images: TCustomImageList;
  Bitmaps: array[0..2] of TCustomBitmap;
  I, J, Size: Integer;
begin
  Images := TCustomImageList(Owner);
  Size := Images.Width;
  Images.BeginUpdate;
  try
    Images.Clear;
    if Images.Scaled then
      Images.RegisterResolutions([Size, Size * 3 div 2, Size * 2]);
    for I := 0 to High(FCodes) do
    begin
      for J := 0 to High(Bitmaps) do
        Bitmaps[J] := GlyphBitmap(FCodes[I], Size * (2 + J) div 2, AColor);
      try
        if Images.Scaled then
          Images.AddMultipleResolutions(Bitmaps)
        else
          Images.Add(Bitmaps[0], nil);
      finally
        for J := 0 to High(Bitmaps) do
          Bitmaps[J].Free;
      end;
    end;
  finally
    Images.EndUpdate;
  end;
end;

{ ---------------------------------------------------------------- Funções }

procedure RegisterHyeTheme(const AName: string; const AColors: THyeThemeColors);
var
  I: Integer;
begin
  if AName = '' then
    raise EHyeTheme.Create(rsNomeVazio);
  I := 0;
  while (I < Length(Registered)) and not SameText(Registered[I].Name, AName) do
    Inc(I);
  if I = Length(Registered) then
    SetLength(Registered, I + 1);
  Registered[I].Name := AName;
  Registered[I].Colors := AColors;
  if Assigned(Hub) then
    Hub.Refresh;
end;

function HyeThemeColor(AColor: THyeThemeColor): TColor;
begin
  if Assigned(Hub) and Hub.FReady then
    Result := Hub.FColors[AColor]
  else
    Result := BUILT_IN[0].Colors[AColor];
end;

end.
