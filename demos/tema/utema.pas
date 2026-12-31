unit UTema;

{ Demonstração do THyeTheme: troca de tema com telas abertas, um tema registrado por código, seção com
  título, abas, grade e ícones. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Grids, DBGrids, DB, BufDataset, HyeTheme, HyePanelTitle, HyePeriodButton,
  HyeInfoCard, HyeLoadingPanel, HyeNotification, HyeSectionPanel, HyeTabBar, HyeGrid;

type

  { TfrmTema }

  TfrmTema = class(TForm)
    Avisos: THyeNotification;
    btnAtualizar: TToolButton;
    btnEspera: TButton;
    btnImprimir: TToolButton;
    btnPeriodo: THyePeriodButton;
    btnPessoas: TToolButton;
    btnTela: TButton;
    cbbTema: TComboBox;
    chkAtivo: TCheckBox;
    crdCreditos: THyeInfoCard;
    crdDebitos: THyeInfoCard;
    crdNegativos: THyeInfoCard;
    crdSaldo: THyeInfoCard;
    dsMovimento: TDataSource;
    grdMovimento: TDBGrid;
    ilFerramentas: TImageList;
    lblAjuda: TLabel;
    lblTema: TLabel;
    pgcPaginas: TPageControl;
    pnlCartoes: TPanel;
    pnlTitulo: THyePanelTitle;
    secMovimento: THyeSectionPanel;
    secOpcoes: THyeSectionPanel;
    tabPaginas: THyeTabBar;
    tbrFerramentas: TToolBar;
    tshMovimento: TTabSheet;
    tshResumo: TTabSheet;
    Tema: THyeTheme;
    procedure btnEsperaClick(Sender: TObject);
    procedure btnTelaClick(Sender: TObject);
    procedure cbbTemaChange(Sender: TObject);
    procedure chkAtivoChange(Sender: TObject);
    procedure crdNegativosClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure grdMovimentoDrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn;
      State: TGridDrawState);
  private
    FMovimento: TBufDataset;
    procedure CriarMovimento;
  end;

var
  frmTema: TfrmTema;

implementation

{$R *.lfm}

const
  // Marca, fundo, superfície, borda, texto, texto suave, cabeçalho, seleção, total, zebra, crédito, débito,
  // negativo e destaque.
  AREIA: THyeThemeColors = ($002F4A6B, $00EEF4F7, $00FFFFFF, $00D3DEE5, $0020282E, $00606D76, $00E6EEF2, $00C9DDEA,
    $00DBE6EC, $00F7FAFB, $006E7A2E, $001E6FB8, $002B2BB0, $003A7FB5);

procedure TfrmTema.FormCreate(Sender: TObject);
begin
  RegisterHyeTheme('Areia', AREIA);
  Tema.GetThemeNames(cbbTema.Items);
  cbbTema.ItemIndex := cbbTema.Items.IndexOf(Tema.ThemeName);
  CriarMovimento;
  Tema.StyleGrid(grdMovimento);
  SortByTitle(grdMovimento, 'TIPO');   // o total fica sempre no fim
  FillGridWidth(grdMovimento);
  Tema.FillIcons(ilFerramentas, [$E72C, $E749, $E716]);
  Tema.ApplyTo(Self);
end;

// Os dados ficam só na memória. TIPO: 0 = lançamento, 1 = total.
procedure TfrmTema.CriarMovimento;
begin
  FMovimento := TBufDataset.Create(Self);
  FMovimento.FieldDefs.Add('DATA', ftDate);
  FMovimento.FieldDefs.Add('HISTORICO', ftString, 60);
  FMovimento.FieldDefs.Add('VALOR', ftFloat);
  FMovimento.FieldDefs.Add('TIPO', ftInteger);
  FMovimento.CreateDataset;
  FMovimento.AppendRecord([EncodeDate(2026, 1, 2), 'Venda à vista, pedido 10', 1250.0, 0]);
  FMovimento.AppendRecord([EncodeDate(2026, 1, 3), 'Conta de luz', -318.4, 0]);
  FMovimento.AppendRecord([EncodeDate(2026, 1, 5), 'Venda a prazo', 4980.0, 0]);
  FMovimento.AppendRecord([EncodeDate(2026, 1, 6), 'Aluguel', -2100.0, 0]);
  FMovimento.AppendRecord([EncodeDate(2026, 1, 7), 'Venda à vista, pedido 9', 760.0, 0]);
  FMovimento.AppendRecord([nil, 'Total', 4571.6, 1]);
  FMovimento.First;
  dsMovimento.DataSet := FMovimento;
end;

procedure TfrmTema.grdMovimentoDrawColumnCell(Sender: TObject; const Rect: TRect; DataCol: Integer; Column: TColumn;
  State: TGridDrawState);
begin
  DrawGridCell(grdMovimento, Rect, DataCol, Column, State, FMovimento.FieldByName('TIPO').AsInteger = 1);
end;

procedure TfrmTema.cbbTemaChange(Sender: TObject);
begin
  Tema.ThemeName := cbbTema.Text;
  Avisos.Show('Tema ' + cbbTema.Text);
end;

procedure TfrmTema.chkAtivoChange(Sender: TObject);
begin
  Tema.Active := chkAtivo.Checked;
end;

procedure TfrmTema.crdNegativosClick(Sender: TObject);
begin
  Avisos.Show('Duas contas estão negativas.', nkError);
end;

procedure TfrmTema.btnTelaClick(Sender: TObject);
var
  Tela: TForm;
  Cartao: THyeInfoCard;
begin
  Tela := TForm.CreateNew(Application);
  Tela.Caption := 'Outra tela';
  Tela.SetBounds(Left + 60, Top + 60, Scale96ToFont(320), Scale96ToFont(200));
  Cartao := THyeInfoCard.Create(Tela);
  Cartao.Caption := 'Pessoas';
  Cartao.Value := '128';
  Cartao.IconCode := $E716;
  Cartao.ThemeRole := crlHighlight;
  Cartao.Align := alClient;
  Cartao.BorderSpacing.Around := Scale96ToFont(16);
  Cartao.Parent := Tela;
  with THyePanelTitle.Create(Tela) do
  begin
    Align := alTop;
    Title := 'Outra tela';
    Parent := Tela;
  end;
  Tema.ApplyTo(Tela);
  Tela.Show;
end;

procedure TfrmTema.btnEsperaClick(Sender: TObject);
var
  Espera: THyeLoadingPanel;
begin
  Espera := THyeLoadingPanel.Create(Self);
  try
    Espera.Parent := Self;
    Espera.BeginWait('Aguarde');
    try
      Sleep(2500);
    finally
      Espera.EndWait;
    end;
  finally
    Espera.Free;
  end;
end;

end.
