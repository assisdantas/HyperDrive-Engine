# THyePeriodButton

Para uma tela nova, veja também o [`THyeDateRangeEdit`](../DateRange/README.md), que já traz os dois campos.

Botão com menu de períodos prontos que preenche um par de campos de data. Pacote: `hyebuttonperiod.lpk`. Unit: `HyePeriodButton`.

## Uso

Ligue os dois campos no Object Inspector ou por código:

```pascal
procedure TForm1.FormCreate(Sender: TObject);
begin
  HyePeriodButton1.StartDatePicker := dtpInicio;
  HyePeriodButton1.EndDatePicker := dtpFim;
  HyePeriodButton1.ApplyPeriod(ptMesAtual);
end;
```

Os campos podem ser `TDateTimePicker` ou `TDateEdit`. O Object Inspector lista também outros controles, mas ligar um deles dá erro. Sem campos ligados, o botão guarda as datas em `StartDate` e `EndDate`.

## Filtrar uma consulta

As datas vêm sem hora. Numa coluna que guarda hora, compare o fim com o dia seguinte:

```pascal
if (HyePeriodButton1.StartDate = 0) or (HyePeriodButton1.EndDate = 0) then
  Exit;   // campo vazio
Query.SQL.Text := 'SELECT * FROM PEDIDOS WHERE DATA >= :INICIO AND DATA < :FIM';
Query.ParamByName('INICIO').AsDateTime := HyePeriodButton1.StartDate;
Query.ParamByName('FIM').AsDateTime := HyePeriodButton1.EndDate + 1;
```

- Campo vazio vale `0`, mesmo com `AllowClear = False`.
- Atribuir `0` a `StartDate` ou `EndDate` esvazia o campo.
- Se o campo tem `MinDate` e `MaxDate`, a data que passar deles vai para o limite.

## Períodos

| Grupo | Períodos |
|---|---|
| Dia e semana | Hoje, ontem, semana atual e anterior (de segunda a domingo) |
| Últimos | 7, 15, 30 e 90 dias, 12 meses |
| Mês | Atual, atual até hoje, anterior, mesmo mês do ano anterior |
| Quinzena | 1ª (dias 1 a 15) e 2ª (dia 16 ao fim do mês) do mês atual |
| Bimestre, trimestre e semestre | Atual e anterior |
| Ano | Atual, atual até hoje, anterior |
| Futuros, com `ShowFuturePeriods = True` | Amanhã, próxima semana, próximos 7, 15 e 30 dias, próximo mês |

"Últimos" e "próximos" contam o dia de hoje.

## Escolher os períodos do menu

`MenuPeriods` é a lista do que aparece no menu, na ordem. No Object Inspector ela já vem com o menu padrão: apague as linhas que não quer e mude as outras de lugar. Um traço (`-`) é uma linha separadora.

```pascal
HyePeriodButton1.MenuPeriods.CommaText := 'ptMesAtual,ptMesAnterior,-,ptHoje,ptOntem';
```

- Os nomes são os de `TPeriodType`. Um nome errado dá erro na hora.
- Um período futuro posto na lista aparece mesmo com `ShowFuturePeriods = False`. Com `True`, os futuros que faltam entram no fim.
- Lista vazia vale o menu padrão.
- `ApplyPeriod` aceita qualquer período, esteja ele no menu ou não.

## Propriedades

| Propriedade | Padrão | Uso |
|---|---|---|
| `StartDatePicker`, `EndDatePicker` | vazio | Campos que o botão preenche |
| `StartDate`, `EndDate` | | Datas escolhidas. Com os campos ligados, são sempre as deles |
| `MenuPeriods` | menu padrão | Períodos do menu e a ordem deles |
| `ShowFuturePeriods` | `False` | Mostra os períodos futuros no menu |
| `AllowClear` | `False` | Acrescenta ao menu **Limpar data inicial**, **Limpar data final** e **Limpar as duas datas** |
| `IconColor` | `clDefault` | Cor do calendário. Com uma cor escolhida, ele aparece no lugar de `Images` e `Glyph`. No padrão, volta a imagem; sem nenhuma, o calendário fica na cor do texto |

As demais são as de `TBitBtn`.

## Eventos

| Evento | Quando |
|---|---|
| `OnPeriodSelected` | Depois de aplicar um período. Informa o período e as datas que ficaram nos campos |
| `OnDatesCleared` | Depois de limpar uma ou as duas datas. `OnPeriodSelected` não dispara nesse caso |

## Por código

- `ApplyPeriod(ptAnoAnterior)`: aplica um período. Aceita os futuros mesmo com `ShowFuturePeriods = False`.
- `ClearStartDate`, `ClearEndDate`, `ClearDates`: esvaziam os campos, mesmo com `AllowClear = False`.
- `THyePeriodButton.PeriodRange(ptMesAtual, Date)`: calcula as datas de um período, sem precisar de um botão na tela.

Os nomes dos períodos, do tipo `TPeriodType`, estão no começo de `hyeperiodbutton.pas`. Se outra unit da aplicação tiver um tipo com o mesmo nome, use os que começam por `THye`: `THyePeriodType`, `THyeDateRange`, `THyePeriodSelectedEvent`.

## Avisos dos campos

Aplicar um período ou limpar as datas dispara o `OnChange` dos campos que mudaram, primeiro o do inicial. Nesse momento o final ainda tem a data antiga: para refazer uma consulta, use `OnPeriodSelected`, que vem uma vez só, com as duas datas prontas.

## Campos vazios

- O `TDateTimePicker` vazio mostra o `TextForNullDate`, que por padrão é `NULL`. Deixe a propriedade em branco para não mostrar esse texto.
- O `TDateTimePicker` com `ShowCheckBox` e a caixa desmarcada conta como vazio. Aplicar um período marca a caixa; limpar desmarca.
- O `TDateEdit` com `DefaultToday = True` não fica vazio: ao limpar, ele volta para a data de hoje.

## Traduzir

Os textos do menu estão em `languages/hyeperiodbutton.pot`. Traduza uma cópia, por exemplo `hyeperiodbutton.en.po`, e carregue antes de abrir os forms, com a unit `Translations`:

```pascal
TranslateUnitResourceStrings('HyePeriodButton', 'languages\hyeperiodbutton.en.po');
```

Numa aplicação com [`THyeTheme`](../Theme/README.md), `IconColor` no padrão vira a cor da marca.

Exemplo completo: [`demos/periodo`](../demos/periodo).
