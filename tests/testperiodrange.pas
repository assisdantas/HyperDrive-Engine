unit TestPeriodRange;

{ Cálculo dos períodos. Não usa janela. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, fpcunit, testregistry, HyePeriodButton;

type

  { TTestPeriodRange }

  TTestPeriodRange = class(TTestCase)
  private
    procedure Check(APeriod: TPeriodType; const AToday, AStart, AEnd: string);
  published
    procedure SavedOrdinals;
    procedure Days;
    procedure Weeks;
    procedure LastDays;
    procedure LastTwelveMonths;
    procedure Months;
    procedure SameMonthLastYear;
    procedure Fortnights;
    procedure Blocks;
    procedure Years;
    procedure FuturePeriods;
    procedure SeparatorIsToday;
    procedure EveryDayOfManyYears;
  end;

implementation

function ISO(const AText: string): TDate;
begin
  Result := ScanDateTime('yyyy-mm-dd', AText);
end;

// A hora vai junto de propósito: o resultado tem de vir sem ela.
procedure TTestPeriodRange.Check(APeriod: TPeriodType; const AToday, AStart, AEnd: string);
var
  R: TDateRange;
begin
  R := THyePeriodButton.PeriodRange(APeriod, ISO(AToday) + 0.7);
  AssertEquals(Format('período %d em %s', [Ord(APeriod), AToday]), AStart + '..' + AEnd,
    FormatDateTime('yyyy-mm-dd', R.DataInicio) + '..' + FormatDateTime('yyyy-mm-dd', R.DataFim));
  AssertTrue('sem hora', (Frac(R.DataInicio) = 0) and (Frac(R.DataFim) = 0));
end;

// Aplicações podem ter guardado estes números: período novo entra só no fim do tipo.
procedure TTestPeriodRange.SavedOrdinals;
begin
  AssertEquals('ptHoje', 0, Ord(ptHoje));
  AssertEquals('ptUltimos15Dias', 6, Ord(ptUltimos15Dias));
  AssertEquals('ptAnoAnterior', 17, Ord(ptAnoAnterior));
  AssertEquals('ptUltimos7Dias', 18, Ord(ptUltimos7Dias));
  AssertEquals('ptAmanha', 29, Ord(ptAmanha));
  AssertEquals('ptProximoMes', 34, Ord(ptProximoMes));
end;

procedure TTestPeriodRange.Days;
begin
  Check(ptHoje, '2026-12-25', '2026-12-25', '2026-12-25');
  Check(ptOntem, '2026-01-01', '2025-12-31', '2025-12-31');
  Check(ptOntem, '2028-03-01', '2028-02-29', '2028-02-29');
end;

// De segunda a domingo.
procedure TTestPeriodRange.Weeks;
begin
  Check(ptSemanaAtual, '2026-12-25', '2026-12-21', '2026-12-27');
  Check(ptSemanaAtual, '2026-12-21', '2026-12-21', '2026-12-27');
  Check(ptSemanaAtual, '2026-12-27', '2026-12-21', '2026-12-27');
  Check(ptSemanaAtual, '2027-01-01', '2026-12-28', '2027-01-03');
  Check(ptSemanaAnterior, '2026-12-27', '2026-12-14', '2026-12-20');
end;

procedure TTestPeriodRange.LastDays;
begin
  Check(ptUltimos7Dias, '2026-12-25', '2026-12-19', '2026-12-25');
  Check(ptUltimos15Dias, '2026-12-25', '2026-12-11', '2026-12-25');
  Check(ptUltimos30Dias, '2026-12-25', '2026-11-26', '2026-12-25');
  Check(ptUltimos90Dias, '2026-12-25', '2026-09-27', '2026-12-25');
end;

procedure TTestPeriodRange.LastTwelveMonths;
begin
  Check(ptUltimos12Meses, '2026-12-25', '2025-12-26', '2026-12-25');
  Check(ptUltimos12Meses, '2026-12-31', '2026-01-01', '2026-12-31');
  Check(ptUltimos12Meses, '2028-02-29', '2027-03-01', '2028-02-29');
  Check(ptUltimos12Meses, '2029-02-28', '2028-02-29', '2029-02-28');
end;

procedure TTestPeriodRange.Months;
begin
  Check(ptMesAtual, '2028-02-10', '2028-02-01', '2028-02-29');
  Check(ptMesAnterior, '2026-01-31', '2025-12-01', '2025-12-31');
  Check(ptMesAnterior, '2026-03-31', '2026-02-01', '2026-02-28');
  Check(ptMesAteHoje, '2026-12-25', '2026-12-01', '2026-12-25');
end;

procedure TTestPeriodRange.SameMonthLastYear;
begin
  Check(ptMesmoMesAnoAnterior, '2028-02-29', '2027-02-01', '2027-02-28');
  Check(ptMesmoMesAnoAnterior, '2029-02-10', '2028-02-01', '2028-02-29');
end;

procedure TTestPeriodRange.Fortnights;
begin
  Check(ptPrimeiraQuinzena, '2026-02-20', '2026-02-01', '2026-02-15');
  Check(ptSegundaQuinzena, '2026-02-03', '2026-02-16', '2026-02-28');
  Check(ptSegundaQuinzena, '2026-12-25', '2026-12-16', '2026-12-31');
end;

procedure TTestPeriodRange.Blocks;
begin
  Check(ptBimestreAtual, '2026-12-25', '2026-11-01', '2026-12-31');
  Check(ptBimestreAnterior, '2026-01-15', '2025-11-01', '2025-12-31');
  Check(ptTrimestreAtual, '2026-12-25', '2026-10-01', '2026-12-31');
  Check(ptTrimestreAnterior, '2026-02-01', '2025-10-01', '2025-12-31');
  Check(ptSemestreAtual, '2026-06-30', '2026-01-01', '2026-06-30');
  Check(ptSemestreAtual, '2026-07-01', '2026-07-01', '2026-12-31');
  Check(ptSemestreAnterior, '2026-06-30', '2025-07-01', '2025-12-31');
end;

procedure TTestPeriodRange.Years;
begin
  Check(ptAnoAtual, '2026-12-25', '2026-01-01', '2026-12-31');
  Check(ptAnoAteHoje, '2026-12-25', '2026-01-01', '2026-12-25');
  Check(ptAnoAnterior, '2026-12-25', '2025-01-01', '2025-12-31');
end;

procedure TTestPeriodRange.FuturePeriods;
begin
  Check(ptAmanha, '2026-12-31', '2027-01-01', '2027-01-01');
  Check(ptProximaSemana, '2026-12-27', '2026-12-28', '2027-01-03');
  Check(ptProximos7Dias, '2026-12-25', '2026-12-25', '2026-12-31');
  Check(ptProximos15Dias, '2026-12-25', '2026-12-25', '2027-01-08');
  Check(ptProximos30Dias, '2026-12-25', '2026-12-25', '2027-01-23');
  Check(ptProximoMes, '2026-12-31', '2027-01-01', '2027-01-31');
  Check(ptProximoMes, '2026-01-31', '2026-02-01', '2026-02-28');
end;

procedure TTestPeriodRange.SeparatorIsToday;
begin
  Check(ptSeparator1, '2026-12-25', '2026-12-25', '2026-12-25');
end;

// Regras que valem para qualquer dia, de 2019 a 2033, com quatro anos bissextos.
procedure TTestPeriodRange.EveryDayOfManyYears;

  function Range(APeriod: TPeriodType; ADay: TDate): TDateRange;
  begin
    Result := THyePeriodButton.PeriodRange(APeriod, ADay);
  end;

const
  CURRENT: array[0..5] of TPeriodType = (ptSemanaAtual, ptMesAtual, ptBimestreAtual,
    ptTrimestreAtual, ptSemestreAtual, ptAnoAtual);
  PREVIOUS: array[0..5] of TPeriodType = (ptSemanaAnterior, ptMesAnterior, ptBimestreAnterior,
    ptTrimestreAnterior, ptSemestreAnterior, ptAnoAnterior);
var
  Day: TDate;
  Period: TPeriodType;
  I: Integer;
  Info: string;
  Cur, Prev: TDateRange;
begin
  Day := EncodeDate(2019, 1, 1);
  while Day < EncodeDate(2033, 1, 1) do
  begin
    Info := FormatDateTime('yyyy-mm-dd', Day);
    for Period := Low(TPeriodType) to High(TPeriodType) do
    begin
      Cur := Range(Period, Day);
      if Cur.DataInicio > Cur.DataFim then
        Fail('início depois do fim: período %d em %s', [Ord(Period), Info]);
    end;
    for I := Low(CURRENT) to High(CURRENT) do
    begin
      Cur := Range(CURRENT[I], Day);
      Prev := Range(PREVIOUS[I], Day);
      if (Day < Cur.DataInicio) or (Day > Cur.DataFim) then
        Fail('o período atual não contém o dia: %d em %s', [Ord(CURRENT[I]), Info]);
      if Prev.DataFim <> Cur.DataInicio - 1 then
        Fail('o anterior não termina na véspera do atual: %d em %s', [Ord(CURRENT[I]), Info]);
    end;
    Cur := Range(ptMesAtual, Day);
    if (Range(ptPrimeiraQuinzena, Day).DataInicio <> Cur.DataInicio)
      or (Range(ptSegundaQuinzena, Day).DataInicio <> Range(ptPrimeiraQuinzena, Day).DataFim + 1)
      or (Range(ptSegundaQuinzena, Day).DataFim <> Cur.DataFim) then
      Fail('as quinzenas não formam o mês em ' + Info);
    if Range(ptProximoMes, Day).DataInicio <> Cur.DataFim + 1 then
      Fail('o próximo mês não começa depois do atual em ' + Info);
    Day := Day + 1;
  end;
end;

initialization
  RegisterTest(TTestPeriodRange);
end.
