# Hyperdrive Engine

Componentes visuais para [Lazarus](https://www.lazarus-ide.org/) e Free Pascal, feitos para aplicações desktop no Windows.

| Componente | O que faz | Pacote |
|---|---|---|
| [`THyePeriodButton`](PeriodButton/README.md) | Botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que preenche um par de `TDateTimePicker` ou `TDateEdit` | `PeriodButton/hyebuttonperiod.lpk` |
| [`THyePanelTitle`](TitlePanel/README.md) | Barra de título própria, com título, subtítulo, versão e botões de janela, no lugar da original do Windows | `TitlePanel/hyetitlepanel.lpk` |
| [`THyeLoadingPanel`](LoadingPanel/README.md) | Aviso de espera com anel, texto e progresso, que continua animado com a aplicação parada numa consulta | `LoadingPanel/hyepanelloading.lpk` |
| [`THyeCurrencyEdit` e `THyeNumberEdit`](NumberEdit/README.md) | Campos de valor em reais e de número, com valor exato, limites e colagem conferida | `NumberEdit/hyeeditnumber.lpk` |
| [`THyeDateRangeEdit`](DateRange/README.md) | Intervalo de datas pronto: dois campos com o menu de períodos e a conferência das datas | `DateRange/hyeeditdaterange.lpk` |
| [`THyeSearchEdit`](SearchEdit/README.md) | Campo de pesquisa que espera o usuário parar de digitar para pesquisar | `SearchEdit/hyeeditsearch.lpk` |
| [`THyeInfoCard`](InfoCard/README.md) | Cartão com título, valor em destaque e detalhe, para painéis | `InfoCard/hyecardinfo.lpk` |
| [`THyeNotification`](Notification/README.md) | Avisos curtos no canto do form, que somem sozinhos | `Notification/hyenotify.lpk` |
| [`THyeSectionPanel`](SectionPanel/README.md) | Painel com título, para separar as partes de uma tela | `SectionPanel/hyepanelsection.lpk` |
| [`THyeTabBar`](TabBar/README.md) | Abas com o desenho da suíte para um `TPageControl` | `TabBar/hyebartabs.lpk` |
| [`THyeTheme`](Theme/README.md) | Cores da aplicação num lugar só, com troca de tema nas telas abertas. Os outros componentes o seguem, se ele existir | `Theme/hyeapptheme.lpk` |

Há também [units avulsas](HyEUnidades/README.md), sem pacote: `hyeutils` (campos e textos), `hyegrid` (ordenação e aparência de grades), `hyedraw` (desenho suavizado) e `hyesettings` (preferências e lugar da janela).

![Demonstração: consulta de pedidos](docs/demo-completa.png)

## Requisitos

- Windows, 32 ou 64 bits. O `THyePanelTitle`, o `THyeLoadingPanel`, o `THyeTabBar` e o `THyeTheme` usam a API do Windows e não compilam em outros sistemas.
- Lazarus com FPC 3.2.2. Testado no Lazarus 4.8, em 32 e 64 bits.

## Instalação

1. Baixe ou clone este repositório.
2. No Lazarus, abra o `.lpk` do componente que for usar. Os pacotes são independentes, menos o do `THyeDateRangeEdit`, que usa o do `THyePeriodButton`.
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
| [`demos/completa`](demos/completa) | Uma consulta de pedidos com os componentes de campo, painel e aviso no mesmo form: filtros, cartões, espera e avisos. Usa a `hyeutils` |
| [`demos/espera`](demos/espera) | O painel de espera com a aplicação parada por 10 segundos e num lote com progresso |
| [`demos/valores`](demos/valores) | Os campos de valor e de número no total de um item de pedido |
| [`demos/intervalo`](demos/intervalo) | O intervalo de datas, com a conferência e a data vazia |
| [`demos/pesquisa`](demos/pesquisa) | O campo de pesquisa filtrando uma lista e contando as pesquisas |
| [`demos/cartoes`](demos/cartoes) | Uma linha de cartões que divide a largura do form |
| [`demos/avisos`](demos/avisos) | Os quatro tipos de aviso, empilhados |
| [`demos/tema`](demos/tema) | A troca de tema com telas abertas, um tema registrado por código, seções, abas, grade e ícones |

Registre os onze pacotes no Lazarus antes de abri-las. Nenhuma precisa de banco de dados.

## Testes

O projeto [`tests/hyetests.lpi`](tests/hyetests.lpi) testa o cálculo dos períodos, os campos de data, o comportamento da janela, o painel de espera, os campos de valor, o intervalo de datas, o campo de pesquisa, o cartão, os avisos, o tema, a seção, as abas, as units avulsas e a demonstração completa. Com os onze pacotes registrados no Lazarus, compile e rode a partir da pasta do repositório:

```powershell
lazbuild tests\hyetests.lpi
tests\bin\hyetests-x86_64.exe
```

No Lazarus de 32 bits, o executável é `hyetests-i386.exe`. Os testes levam cerca de um minuto e abrem janelas de verdade: não use o mouse nem o teclado enquanto rodam.

Teste ignorado com a mensagem "Defeito conhecido" é um problema já identificado e ainda sem correção. O do teclado no painel de espera também é ignorado se a janela do teste não ficar na frente.

## Contribuição

Relatos de bugs, sugestões e pull requests são bem-vindos. Antes de enviar uma mudança, compile os pacotes e rode os testes em 32 e 64 bits, e confira o resultado na demonstração.

## Licença

LGPL com a exceção de ligação, a mesma licença da LCL: a biblioteca pode ser usada em programas fechados, e quem distribuir uma versão alterada dela precisa publicar as alterações. O texto que vale está em [`LICENSE`](LICENSE) e [`COPYING.LGPL.txt`](COPYING.LGPL.txt).

As mudanças de cada versão estão no [histórico](CHANGELOG.md). Quem mantém a biblioteca encontra em [`docs/publicacao.md`](docs/publicacao.md) como lançar uma versão.
