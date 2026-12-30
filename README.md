# Hyperdrive Engine

Componentes visuais para [Lazarus](https://www.lazarus-ide.org/) e Free Pascal, feitos para aplicações desktop no Windows.

| Componente | O que faz | Pacote |
|---|---|---|
| [`THyePeriodButton`](PeriodButton/README.md) | Botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que preenche um par de `TDateTimePicker` ou `TDateEdit` | `PeriodButton/hyebuttonperiod.lpk` |
| [`THyePanelTitle`](TitlePanel/README.md) | Barra de título própria, com título, subtítulo, versão e botões de janela, no lugar da original do Windows | `TitlePanel/hyetitlepanel.lpk` |

Há também a unit [`hyeutils`](HyEUnidades/README.md), com funções para grades e campos.

![Demonstração: consulta de pedidos com a barra de título e o botão de período](docs/demo-completa.png)

## Requisitos

- Windows, 32 ou 64 bits. O `THyePanelTitle` usa a API do Windows e não compila em outros sistemas.
- Lazarus com FPC 3.2.2. Testado no Lazarus 4.8, em 32 e 64 bits.

## Instalação

1. Baixe ou clone este repositório.
2. No Lazarus, abra o `.lpk` do componente que for usar. Os pacotes são independentes.
3. Compile o pacote, instale e confirme a recompilação da IDE.
4. O componente aparece na aba `Hyperdrive Engine` da paleta.

O [guia de instalação](docs/instalacao.md) traz a linha de comando, a atualização e os problemas comuns.

## Começo rápido

Solte um `THyePanelTitle`, dois `TDateTimePicker` e um `THyePeriodButton` no form:

```pascal
procedure TForm1.FormCreate(Sender: TObject);
begin
  HyePanelTitle1.Title := 'Pedidos';
  HyePanelTitle1.SubTitle := 'Consulta de pedidos por período';
  HyePanelTitle1.Version := '1.0.0';

  HyePeriodButton1.StartDatePicker := dtpInicio;
  HyePeriodButton1.EndDatePicker := dtpFim;
  HyePeriodButton1.ApplyPeriod(ptMesAtual);
end;
```

O `BorderStyle` do form define o tipo de janela: `bsSizeable` mantém a borda, a sombra e o redimensionamento; `bsNone` deixa a janela sem borda e de tamanho fixo.

## Demonstrações

| Projeto | O que mostra |
|---|---|
| [`demos/periodo`](demos/periodo) | O botão com `TDateTimePicker` e `TDateEdit`, períodos futuros, limpeza e eventos |
| [`demos/titulo`](demos/titulo) | A barra em cada tipo de janela, em form modal e em form embutido |
| [`demos/completa`](demos/completa) | Uma consulta com os dois componentes, filtro por período e totais. Usa a `hyeutils` |

Registre os dois pacotes no Lazarus antes de abri-las. Nenhuma precisa de banco de dados.

## Testes

O projeto [`tests/hyetests.lpi`](tests/hyetests.lpi) testa o cálculo dos períodos, os campos de data, o comportamento da janela e a unit `hyeutils`. Com os dois pacotes registrados no Lazarus, compile e rode a partir da pasta do repositório:

```powershell
lazbuild tests\hyetests.lpi
tests\bin\hyetests-x86_64.exe
```

No Lazarus de 32 bits, o executável é `hyetests-i386.exe`. Os testes levam cerca de 30 segundos e abrem janelas de verdade: não use o mouse nem o teclado enquanto rodam.

Teste ignorado com a mensagem "Defeito conhecido" é um problema já identificado e ainda sem correção.

## Contribuição

Relatos de bugs, sugestões e pull requests são bem-vindos. Antes de enviar uma mudança, compile os pacotes e rode os testes em 32 e 64 bits, e confira o resultado na demonstração.

## Licença

LGPL com a exceção de ligação, a mesma licença da LCL: a biblioteca pode ser usada em programas fechados, e quem distribuir uma versão alterada dela precisa publicar as alterações. O texto que vale está em [`LICENSE`](LICENSE) e [`COPYING.LGPL.txt`](COPYING.LGPL.txt).

As mudanças de cada versão estão no [histórico](CHANGELOG.md). Quem mantém a biblioteca encontra em [`docs/publicacao.md`](docs/publicacao.md) como lançar uma versão.
