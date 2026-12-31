unit UTema;

{ Demonstração do THyeTheme: troca de tema com telas abertas, um tema registrado por código, seção com
  título, abas, grade e ícones. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, ComCtrls, Grids, HyeTheme, HyePanelTitle, HyePeriodButton,
  HyeInfoCard, HyeLoadingPanel, HyeNotification, HyeSectionPanel, HyeTabBar;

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
    grdMovimento: TStringGrid;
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
  grdMovimento.Rows[0].CommaText := 'Data,Histórico,Valor';
  grdMovimento.Rows[1].CommaText := '02/01/2026,"Venda à vista","1.250,00"';
  grdMovimento.Rows[2].CommaText := '03/01/2026,"Conta de luz","-318,40"';
  grdMovimento.Rows[3].CommaText := '05/01/2026,"Venda a prazo","4.980,00"';
  grdMovimento.Rows[4].CommaText := '06/01/2026,"Aluguel","-2.100,00"';
  grdMovimento.Rows[5].CommaText := '07/01/2026,"Venda à vista","760,00"';
  Tema.StyleGrid(grdMovimento);
  Tema.FillIcons(ilFerramentas, [$E72C, $E749, $E716]);
  Tema.ApplyTo(Self);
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
