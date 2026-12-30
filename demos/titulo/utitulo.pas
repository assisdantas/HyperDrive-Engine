unit UTitulo;

{ THyePanelTitle em cada tipo de janela. As janelas abertas pelos botões são criadas por código. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, StdCtrls, HyePanelTitle;

type

  { TfrmTitulo }

  TfrmTitulo = class(TForm)
    btnDialog: TButton;
    btnEmbutido: TButton;
    btnNone: TButton;
    btnSemMax: TButton;
    btnSingle: TButton;
    btnSizeable: TButton;
    chkTeclado: TCheckBox;
    chkVersao: TCheckBox;
    edtTitulo: TEdit;
    HyePanelTitle1: THyePanelTitle;
    lblJanelas: TLabel;
    lblTitulo: TLabel;
    mmoEventos: TMemo;
    pnlConteiner: TPanel;
    procedure chkTecladoChange(Sender: TObject);
    procedure chkVersaoChange(Sender: TObject);
    procedure edtTituloChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure OpenClick(Sender: TObject);
  private
    FEmbedded: TForm;
    function NewWindow(const ATitle, ASubTitle: string; ABorder: TFormBorderStyle): TForm;
    procedure OpenEmbedded;
    procedure CloseAndFree(Sender: TObject; var CloseAction: TCloseAction);
    procedure Maximized(Sender: TObject);
    procedure Restored(Sender: TObject);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  end;

var
  frmTitulo: TfrmTitulo;

implementation

{$R *.lfm}

procedure TfrmTitulo.FormCreate(Sender: TObject);
begin
  HyePanelTitle1.OnMaximize := @Maximized;
  HyePanelTitle1.OnRestore := @Restored;
end;

procedure TfrmTitulo.edtTituloChange(Sender: TObject);
begin
  HyePanelTitle1.Title := edtTitulo.Text;
end;

procedure TfrmTitulo.chkVersaoChange(Sender: TObject);
begin
  HyePanelTitle1.ShowVersionLine := chkVersao.Checked;
end;

// A barra entra na ordem do Tab: as setas trocam de botão, Enter ou espaço aperta.
procedure TfrmTitulo.chkTecladoChange(Sender: TObject);
begin
  HyePanelTitle1.TabStop := chkTeclado.Checked;
end;

procedure TfrmTitulo.Maximized(Sender: TObject);
begin
  mmoEventos.Lines.Add('OnMaximize');
end;

procedure TfrmTitulo.Restored(Sender: TObject);
begin
  mmoEventos.Lines.Add('OnRestore');
end;

function TfrmTitulo.NewWindow(const ATitle, ASubTitle: string; ABorder: TFormBorderStyle): TForm;
var
  Bar: THyePanelTitle;
begin
  Result := TForm.CreateNew(Self);
  Result.Caption := ATitle;
  Result.BorderStyle := ABorder;
  Result.Position := poOwnerFormCenter;
  Result.SetBounds(0, 0, Scale96ToForm(460), Scale96ToForm(260));
  Result.OnClose := @CloseAndFree;

  Bar := THyePanelTitle.Create(Result);
  Bar.Align := alTop;
  Bar.Height := Scale96ToForm(64);
  Bar.Color := HyePanelTitle1.Color;
  Bar.Title := ATitle;
  Bar.SubTitle := ASubTitle;
  Bar.Version := '1.0.0';
  Bar.Parent := Result;
end;

procedure TfrmTitulo.CloseAndFree(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
end;

procedure TfrmTitulo.OpenClick(Sender: TObject);
var
  Window: TForm;
begin
  case TButton(Sender).Tag of
    0: NewWindow('Com borda', 'Redimensiona e encaixa nos cantos', bsSizeable).Show;
    1: NewWindow('Tamanho fixo', 'Tem borda, mas não redimensiona', bsSingle).Show;
    2: NewWindow('Diálogo', 'Modal, só com o botão fechar', bsDialog).ShowModal;
    3: NewWindow('Sem borda', 'BorderStyle = bsNone', bsNone).Show;
    4:
      begin
        Window := NewWindow('Sem maximizar', 'BorderIcons sem biMaximize', bsSizeable);
        Window.BorderIcons := [biSystemMenu, biMinimize];
        Window.Show;
      end;
    5: OpenEmbedded;
  end;
end;

// Num form embutido, só o botão fechar funciona, e ele fecha o embutido, não esta janela.
procedure TfrmTitulo.OpenEmbedded;
begin
  if Assigned(FEmbedded) then
    Exit;
  FEmbedded := NewWindow('Embutido', 'Fecha só esta área', bsNone);
  FEmbedded.Parent := pnlConteiner;
  FEmbedded.Align := alClient;
  FEmbedded.Show;
end;

procedure TfrmTitulo.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FEmbedded) then
    FEmbedded := nil;
end;

end.
