unit HyeTestCase;

{ Base dos testes que usam janela. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Windows, fpcunit;

type

  { THyeTestCase }

  THyeTestCase = class(TTestCase)
  protected
    FForm: TForm;
    procedure SetUp; override;
    procedure TearDown; override;
    // Deixa o Windows entregar as mensagens pendentes.
    procedure Pump(ACount: Integer = 5);
    function NewForm(ABorder: TFormBorderStyle = bsSizeable): TForm;
    // Altura da barra original: distância do topo da janela à área cliente.
    function CaptionSize(AForm: TForm): Integer;
    function WindowRect(AForm: TForm): Windows.TRect;
    { Defeito conhecido, ainda sem correção: o teste sai como ignorado. Corrigido o defeito, ele
      falha, para lembrar de trocar a chamada por AssertTrue. }
    procedure KnownIssue(const AMessage: string; AFixed: Boolean);
  end;

implementation

procedure THyeTestCase.SetUp;
begin
  FForm := NewForm;
end;

procedure THyeTestCase.TearDown;
begin
  FreeAndNil(FForm);
  Pump(2);
end;

procedure THyeTestCase.Pump(ACount: Integer);
var
  I: Integer;
begin
  for I := 1 to ACount do
  begin
    Application.ProcessMessages;
    Sleep(10);
  end;
end;

function THyeTestCase.NewForm(ABorder: TFormBorderStyle): TForm;
begin
  Result := TForm.CreateNew(nil);
  Result.SetBounds(150, 150, 600, 300);
  Result.BorderStyle := ABorder;
end;

function THyeTestCase.WindowRect(AForm: TForm): Windows.TRect;
begin
  Windows.GetWindowRect(AForm.Handle, Result);
end;

function THyeTestCase.CaptionSize(AForm: TForm): Integer;
var
  P: Windows.TPoint;
begin
  P.X := 0;
  P.Y := 0;
  Windows.ClientToScreen(AForm.Handle, P);
  Result := P.Y - WindowRect(AForm).Top;
end;

procedure THyeTestCase.KnownIssue(const AMessage: string; AFixed: Boolean);
begin
  if AFixed then
    Fail('Defeito corrigido, troque KnownIssue por AssertTrue: ' + AMessage)
  else
    Ignore('Defeito conhecido: ' + AMessage);
end;

end.
