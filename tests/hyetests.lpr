program hyetests;

{ Testes dos componentes e das units. Uso:

    hyetests -a --format=plain           todos
    hyetests --suite=TTestPeriodRange    um grupo

  Abre e fecha janelas de verdade: não use o mouse nem o teclado enquanto roda. O código de
  saída é diferente de zero quando há falha. }

{$mode objfpc}{$H+}

uses
  Interfaces, Classes, SysUtils, Forms, ConsoleTestRunner,
  HyeTestCase, TestPeriodRange, TestPeriodButton, TestPanelTitle, TestLoadingPanel, TestNumberEdit, TestDateRange,
  TestSearchEdit,
  TestInfoCard,
  TestNotification,
  TestCompleta,
  TestTheme,
  TestThemeLooks,
  TestUnits,
  TestHyeUtils;

type
  THyeTestRunner = class(TTestRunner)
  end;

var
  Runner: THyeTestRunner;
begin
  Application.Initialize;
  DefaultFormat := fPlain;
  DefaultRunAllTests := True;
  Runner := THyeTestRunner.Create(nil);
  try
    Runner.Initialize;
    Runner.Run;
  finally
    Runner.Free;
  end;
end.
