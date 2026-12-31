unit HyeSettings;

{ Preferências do usuário e lugar da janela, num .ini.

  O arquivo tem o nome do executável e fica na pasta dele. Se a pasta não aceita gravação, vai para a de
  dados do usuário (%LOCALAPPDATA%). Preferência não interrompe a aplicação: sem conseguir ler, vale o
  padrão; sem conseguir gravar, só a escolha se perde.

  Copyright (C) 2025-2026 assisdantas. LGPL com exceção de ligação: veja LICENSE. }

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, IniFiles, Controls, Forms, LazFileUtils;

var
  // O arquivo. Vazio: escolhido no primeiro uso, pela regra acima.
  HyeSettingsFile: string = '';

function ReadSetting(const ASection, AName: string; ADefault: Integer): Integer; overload;
// Fora de AMin..AMax, por exemplo com o arquivo editado à mão, vale ADefault.
function ReadSetting(const ASection, AName: string; ADefault, AMin, AMax: Integer): Integer; overload;
function ReadSetting(const ASection, AName, ADefault: string): string; overload;
procedure WriteSetting(const ASection, AName: string; AValue: Integer); overload;
procedure WriteSetting(const ASection, AName, AValue: string); overload;

{ Põe o form onde estava. Chame no OnCreate. Sem lugar gravado, ou se ele ficou fora dos monitores, o
  form vai para o centro.

  Devolve True se estava maximizado; na primeira vez, AMaximized. ANormal é o lugar fora do maximizado.
  Form sem borda fica do tamanho da área de trabalho, sem cobrir a barra de tarefas. }
function RestoreWindow(AForm: TCustomForm; out ANormal: TRect; AMaximized: Boolean = False): Boolean; overload;
function RestoreWindow(AForm: TCustomForm; AMaximized: Boolean = False): Boolean; overload;

{ Grava o lugar do form. Chame no OnClose ou no OnDestroy. }
procedure SaveWindow(AForm: TCustomForm); overload;
// Para form sem borda, em que só a aplicação sabe se está maximizado.
procedure SaveWindow(const ANormal: TRect; AMaximized: Boolean); overload;

implementation

const
  SECTION = 'Janela';
  KEY_MAXIMIZED = 'Maximizada';
  KEY_LEFT = 'Esquerda';
  KEY_TOP = 'Topo';
  KEY_WIDTH = 'Largura';
  KEY_HEIGHT = 'Altura';
  // Menor que isto não é tamanho de uso.
  LEAST_WIDTH = 120;
  LEAST_HEIGHT = 60;
  // O pedaço da barra de título que precisa ficar ao alcance do mouse.
  GRIP_WIDTH = 100;
  GRIP_HEIGHT = 20;

function SettingsFile: string;
var
  Name: string;
begin
  if HyeSettingsFile = '' then
  begin
    Name := ExtractFileNameOnly(Application.ExeName) + '.ini';
    HyeSettingsFile := ExtractFilePath(Application.ExeName) + Name;
    if not DirectoryIsWritable(ExtractFileDir(HyeSettingsFile))
      or (FileExistsUTF8(HyeSettingsFile) and not FileIsWritable(HyeSettingsFile)) then
    begin
      HyeSettingsFile := AppendPathDelim(GetAppConfigDirUTF8(False)) + Name;
      ForceDirectoriesUTF8(ExtractFileDir(HyeSettingsFile));
    end;
  end;
  Result := HyeSettingsFile;
end;

function ReadSetting(const ASection, AName, ADefault: string): string;
var
  Ini: TIniFile;
begin
  Result := ADefault;
  try
    Ini := TIniFile.Create(SettingsFile);
    try
      Result := Ini.ReadString(ASection, AName, ADefault);
    finally
      Ini.Free;
    end;
  except
    on EStreamError do ;
    on EInOutError do ;
  end;
end;

function ReadSetting(const ASection, AName: string; ADefault: Integer): Integer;
begin
  Result := StrToIntDef(ReadSetting(ASection, AName, ''), ADefault);
end;

function ReadSetting(const ASection, AName: string; ADefault, AMin, AMax: Integer): Integer;
begin
  Result := ReadSetting(ASection, AName, ADefault);
  if (Result < AMin) or (Result > AMax) then
    Result := ADefault;
end;

procedure WriteSetting(const ASection, AName, AValue: string);
var
  Ini: TIniFile;
begin
  try
    Ini := TIniFile.Create(SettingsFile);
    try
      if not Ini.ValueExists(ASection, AName) or (Ini.ReadString(ASection, AName, '') <> AValue) then
        Ini.WriteString(ASection, AName, AValue);
    finally
      Ini.Free;
    end;
  except
    on EStreamError do ;
    on EInOutError do ;
  end;
end;

procedure WriteSetting(const ASection, AName: string; AValue: Integer);
begin
  WriteSetting(ASection, AName, IntToStr(AValue));
end;

// Com o monitor desligado, ou a resolução menor, a janela poderia abrir onde ninguém a alcança.
function Reachable(const ARect: TRect): Boolean;
var
  I: Integer;
  Grip: TRect;
begin
  Result := False;
  for I := 0 to Screen.MonitorCount - 1 do
    if IntersectRect(Grip, Screen.Monitors[I].WorkareaRect, Rect(ARect.Left, ARect.Top, ARect.Right, ARect.Top + 30))
      and (Grip.Width >= GRIP_WIDTH) and (Grip.Height >= GRIP_HEIGHT) then
      Exit(True);
end;

function RestoreWindow(AForm: TCustomForm; out ANormal: TRect; AMaximized: Boolean): Boolean;
var
  Area: TRect;
  W, H: Integer;
begin
  Result := ReadSetting(SECTION, KEY_MAXIMIZED, Ord(AMaximized)) <> 0;
  ANormal := Bounds(ReadSetting(SECTION, KEY_LEFT, 0), ReadSetting(SECTION, KEY_TOP, 0),
    ReadSetting(SECTION, KEY_WIDTH, 0, 0, MaxSmallint), ReadSetting(SECTION, KEY_HEIGHT, 0, 0, MaxSmallint));
  if (ANormal.Width < LEAST_WIDTH) or (ANormal.Height < LEAST_HEIGHT) or not Reachable(ANormal) then
  begin
    Area := Screen.PrimaryMonitor.WorkareaRect;
    W := Min(AForm.Width, Area.Width);
    H := Min(AForm.Height, Area.Height);
    ANormal := Bounds((Area.Left + Area.Right - W) div 2, (Area.Top + Area.Bottom - H) div 2, W, H);
  end;
  if AForm is TForm then
    TForm(AForm).Position := poDesigned;
  AForm.BoundsRect := ANormal;
  if Result then
    if AForm.BorderStyle = bsNone then
      AForm.BoundsRect := Screen.MonitorFromRect(ANormal).WorkareaRect
    else
      AForm.WindowState := wsMaximized;
end;

function RestoreWindow(AForm: TCustomForm; AMaximized: Boolean): Boolean;
var
  Normal: TRect;
begin
  Result := RestoreWindow(AForm, Normal, AMaximized);
end;

procedure SaveWindow(const ANormal: TRect; AMaximized: Boolean);
begin
  WriteSetting(SECTION, KEY_MAXIMIZED, Ord(AMaximized));
  if (ANormal.Width < LEAST_WIDTH) or (ANormal.Height < LEAST_HEIGHT) then
    Exit;
  WriteSetting(SECTION, KEY_LEFT, ANormal.Left);
  WriteSetting(SECTION, KEY_TOP, ANormal.Top);
  WriteSetting(SECTION, KEY_WIDTH, ANormal.Width);
  WriteSetting(SECTION, KEY_HEIGHT, ANormal.Height);
end;

procedure SaveWindow(AForm: TCustomForm);
begin
  // Restored*: o lugar de antes de maximizar ou minimizar.
  SaveWindow(Bounds(AForm.RestoredLeft, AForm.RestoredTop, AForm.RestoredWidth, AForm.RestoredHeight),
    AForm.WindowState = wsMaximized);
end;

end.
