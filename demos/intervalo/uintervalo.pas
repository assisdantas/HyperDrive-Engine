unit UIntervalo;

{ Demonstração do THyeDateRangeEdit. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Dialogs, StdCtrls, HyePeriodButton, HyeDateRangeEdit;

type

  { TfrmIntervalo }

  TfrmIntervalo = class(TForm)
    btnConsultar: TButton;
    chkVazio: TCheckBox;
    HyeDateRangeEdit1: THyeDateRangeEdit;
    lblAjuda: TLabel;
    lblMudancas: TLabel;
    lblPeriodo: TLabel;
    procedure btnConsultarClick(Sender: TObject);
    procedure chkVazioChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure HyeDateRangeEdit1Change(Sender: TObject);
  private
    FCount: Integer;
  end;

var
  frmIntervalo: TfrmIntervalo;

implementation

{$R *.lfm}

procedure TfrmIntervalo.FormCreate(Sender: TObject);
begin
  HyeDateRangeEdit1.ApplyPeriod(ptMesAtual);
end;

// Um aviso por mudança, com as duas datas já no lugar.
procedure TfrmIntervalo.HyeDateRangeEdit1Change(Sender: TObject);
begin
  Inc(FCount);
  lblMudancas.Caption := Format('Mudanças: %d', [FCount]);
end;

function DateText(ADate: TDate): string;
begin
  if ADate = 0 then
    Result := 'sem limite'
  else
    Result := DateToStr(ADate);
end;

procedure TfrmIntervalo.btnConsultarClick(Sender: TObject);
begin
  try
    HyeDateRangeEdit1.CheckRange;
  except
    on E: EHyeDateRange do
    begin
      MessageDlg(E.Message, mtWarning, [mbOK], 0);
      Exit;
    end;
  end;
  // Com uma data vazia, o filtro ficaria aberto daquele lado.
  ShowMessage(Format('Início: %s' + LineEnding + 'Fim: %s',
    [DateText(HyeDateRangeEdit1.StartDate), DateText(HyeDateRangeEdit1.EndDate)]));
end;

procedure TfrmIntervalo.chkVazioChange(Sender: TObject);
begin
  HyeDateRangeEdit1.AllowClear := chkVazio.Checked;
end;

end.
