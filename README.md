# Hyperdrive Engine

Componentes visuais para [Lazarus](https://www.lazarus-ide.org/) e Free Pascal, feitos para aplicações desktop no Windows.

| Componente | O que faz | Pacote |
|---|---|---|
| [`THyePeriodButton`](PeriodButton/README.md) | Botão com menu de períodos prontos (hoje, mês atual, ano anterior...) que preenche um par de `TDateTimePicker` ou `TDateEdit` | `PeriodButton/hyebuttonperiod.lpk` |
| [`THyePanelTitle`](TitlePanel/README.md) | Barra de título própria, com título, subtítulo, versão e botões de janela, no lugar da original do Windows | `TitlePanel/hyetitlepanel.lpk` |

## Requisitos

- Windows, 32 ou 64 bits. O `THyePanelTitle` usa a API do Windows e não compila em outros sistemas.
- Lazarus com FPC 3.2.2. Compilação testada no Lazarus 4.8 (32 bits) e no 5.0RC1 (64 bits).
- Pacote `DateTimeCtrls`, que acompanha o Lazarus, para o `THyePeriodButton`.

## Instalação

Os pacotes são independentes: instale só o que for usar.

1. Baixe ou clone este repositório.
2. No Lazarus, abra o arquivo `.lpk` do componente.
3. Compile o pacote, instale e confirme a recompilação da IDE.
4. O componente aparece na aba `Hyperdrive Engine` da paleta.

## Uso

### THyePeriodButton

Ligue os dois campos de data, aqui ou no Object Inspector:

```pascal
procedure TForm1.FormCreate(Sender: TObject);
begin
  HyePeriodButton1.StartDatePicker := dtpInicio;
  HyePeriodButton1.EndDatePicker := dtpFim;
  HyePeriodButton1.ApplyPeriod(ptMesAtual);
end;
```

`StartDatePicker` e `EndDatePicker` aceitam `TDateTimePicker` e `TDateEdit`. O Object Inspector lista também outros controles, mas ligar um deles dá erro.

`StartDate` e `EndDate` vêm sem hora. Para filtrar uma coluna que guarda hora, use `>= StartDate` e `< EndDate + 1`.

O menu traz estes períodos:

| Grupo | Períodos |
|---|---|
| Dia e semana | Hoje, ontem, semana atual e anterior (de segunda a domingo) |
| Últimos | 7, 15, 30 e 90 dias, 12 meses |
| Mês | Atual, atual até hoje, anterior, mesmo mês do ano anterior |
| Quinzena | 1ª (dias 1 a 15) e 2ª (dia 16 ao fim do mês) do mês atual |
| Bimestre, trimestre e semestre | Atual e anterior |
| Ano | Atual, atual até hoje, anterior |
| Futuros, com `ShowFuturePeriods = True` | Amanhã, próxima semana, próximos 7, 15 e 30 dias, próximo mês |

"Últimos" e "próximos" contam o dia de hoje. `ShowFuturePeriods` vem desligada e só afeta o menu: por código, `ApplyPeriod` aceita qualquer período.

Com `AllowClear = True` no Object Inspector, o menu ganha as opções **Limpar data inicial**, **Limpar data final** e **Limpar as duas datas**. O padrão é `False`.

- Data limpa vale `0`: confira `StartDate <> 0` e `EndDate <> 0` antes de montar o filtro.
- `OnDatesCleared` avisa que algo foi limpo. `OnPeriodSelected` não dispara nesse caso.
- `ClearStartDate`, `ClearEndDate` e `ClearDates` fazem o mesmo por código.
- Campo vazio mostra o `TextForNullDate` do `TDateTimePicker`, que por padrão é `NULL`. Deixe a propriedade em branco para não mostrar esse texto.
- `TDateEdit` com `DefaultToday = True` não fica vazio: ao limpar, ele volta para a data de hoje.

### THyePanelTitle

Solte o componente no form. Ele se alinha ao topo e esconde a barra original:

```pascal
procedure TForm1.FormCreate(Sender: TObject);
begin
  HyePanelTitle1.Title := 'Pedidos';
  HyePanelTitle1.SubTitle := 'Consulta de pedidos por período';
  HyePanelTitle1.Version := '1.0.0';
end;
```

O `BorderStyle` do form define o tipo de janela: `bsSizeable` mantém a borda, a sombra e o redimensionamento; `bsNone` deixa a janela sem borda e de tamanho fixo.

As propriedades e os eventos de cada componente estão no README da pasta dele.

## Demonstração

O projeto [`project1.lpi`](TitlePanel/Nova%20pasta/project1.lpi), em `TitlePanel/Nova pasta`, usa os dois componentes no mesmo form. Instale os dois pacotes antes de abri-lo.

## Unit utilitária

A unit [`hyeutils`](HyEUnidades/README.md) tem funções para grades, campos e texto.

## Contribuição

Relatos de bugs, sugestões e pull requests são bem-vindos. Antes de enviar uma mudança, compile os pacotes em 32 e 64 bits e confira o resultado na demonstração.
