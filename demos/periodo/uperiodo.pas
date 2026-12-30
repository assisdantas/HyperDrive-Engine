unit UPeriodo;

{ THyePeriodButton com TDateTimePicker e com TDateEdit. Os eventos aparecem na lista. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, EditBtn, DateTimePicker, HyePeriodButton;

type

  { TfrmPeriodo }

  TfrmPeriodo = class(TForm)
    btnAnoAnterior: TButton;
    btnDateEdit: THyePeriodButton;
    btnPicker: THyePeriodButton;
    chkFuturos: TCheckBox;
    chkLimpar: TCheckBox;
    chkMenuCurto: TCheckBox;
    dedFim: TDateEdit;
    dedInicio: TDateEdit;
    dtpFim: TDateTimePicker;
    dtpInicio: TDateTimePicker;
    lblDateEdit: TLabel;
    lblPicker: TLabel;
    mmoEventos: TMemo;
    procedure btnAnoAnteriorClick(Sender: TObject);
    procedure DatesCleared(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure OptionChange(Sender: TObject);
    procedure PeriodSelected(Sender: TObject; PeriodType: TPeriodType; StartDate, EndDate: TDate);
  end;

var
  frmPeriodo: TfrmPeriodo;

implementation

{$R *.lfm}

function DateText(ADate: TDate): string;
begin
  if ADate = 0 then
    Result := '(vazia)'
  else
    Result := DateToStr(ADate);
end;

procedure TfrmPeriodo.FormCreate(Sender: TObject);
begin
  btnPicker.ApplyPeriod(ptMesAtual);
  btnDateEdit.ApplyPeriod(ptMesAnterior);
end;

procedure TfrmPeriodo.OptionChange(Sender: TObject);
begin
  btnPicker.ShowFuturePeriods := chkFuturos.Checked;
  btnDateEdit.ShowFuturePeriods := chkFuturos.Checked;
  btnPicker.AllowClear := chkLimpar.Checked;
  btnDateEdit.AllowClear := chkLimpar.Checked;
  // No designer, é a lista MenuPeriods. Vazia, vale o menu padrão.
  if chkMenuCurto.Checked then
    btnPicker.MenuPeriods.CommaText := 'ptMesAtual,ptMesAnterior,-,ptHoje,ptOntem'
  else
    btnPicker.MenuPeriods.Clear;
  btnDateEdit.MenuPeriods := btnPicker.MenuPeriods;
end;

procedure TfrmPeriodo.btnAnoAnteriorClick(Sender: TObject);
begin
  btnPicker.ApplyPeriod(ptAnoAnterior);
  btnDateEdit.ApplyPeriod(ptAnoAnterior);
end;

procedure TfrmPeriodo.PeriodSelected(Sender: TObject; PeriodType: TPeriodType; StartDate, EndDate: TDate);
begin
  mmoEventos.Lines.Add('%s: OnPeriodSelected, de %s a %s',
    [TControl(Sender).Name, DateText(StartDate), DateText(EndDate)]);
end;

procedure TfrmPeriodo.DatesCleared(Sender: TObject);
var
  Button: THyePeriodButton;
begin
  Button := THyePeriodButton(Sender);
  mmoEventos.Lines.Add('%s: OnDatesCleared, ficou de %s a %s',
    [Button.Name, DateText(Button.StartDate), DateText(Button.EndDate)]);
end;

end.
