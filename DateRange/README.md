# THyeDateRangeEdit

Intervalo de datas pronto: dois campos e o menu de períodos do [`THyePeriodButton`](../PeriodButton/README.md) num componente só. Pacote: `hyeeditdaterange.lpk`, que usa o `hyebuttonperiod.lpk`. Unit: `HyeDateRangeEdit`.

## Uso

```pascal
procedure TForm1.FormCreate(Sender: TObject);
begin
  HyeDateRangeEdit1.ApplyPeriod(ptMesAtual);
end;

procedure TForm1.btnConsultarClick(Sender: TObject);
begin
  HyeDateRangeEdit1.CheckRange;
  Query.SQL.Text := 'SELECT * FROM PEDIDOS WHERE DATA >= :INICIO AND DATA < :FIM';
  Query.ParamByName('INICIO').AsDateTime := HyeDateRangeEdit1.StartDate;
  Query.ParamByName('FIM').AsDateTime := HyeDateRangeEdit1.EndDate + 1;
  Query.Open;
end;
```

Para usar `ptMesAtual` e os outros períodos, acrescente `HyePeriodButton` ao `uses`.

As datas vêm sem hora, por isso o filtro compara com o dia seguinte ao fim. Campo vazio vale `0`.

## Conferir o intervalo

`CheckRange` gera `EHyeDateRange`, com o texto para o usuário e o foco no campo a corrigir, quando:

- a data inicial é maior que a final;
- falta uma das datas e `AllowClear` é `False`.

O componente não troca nem ajusta datas invertidas sozinho, porque não há como saber qual delas está errada. Os campos ficam em vermelho, e `Inverted` vale `True`.

Com `AllowClear = True`, `CheckRange` aceita data vazia. Trate o `0` na consulta: ele não significa "sem limite" para o banco.

## Propriedades, métodos e eventos

| Nome | O que faz | Padrão |
|---|---|---|
| `StartDate`, `EndDate` | As datas. Atribuir `0` esvazia | vazias |
| `ApplyPeriod(ptMesAtual)` | Aplica um período | |
| `SetRange(Inicio, Fim)` | Muda as duas de uma vez | |
| `Clear` | Esvazia as duas | |
| `CheckRange`, `Inverted` | Conferem o intervalo | |
| `AllowClear` | Deixa esvaziar, pelo menu ou pela tecla Delete | `False` |
| `MenuPeriods`, `ShowFuturePeriods`, `IconColor` | Como no `THyePeriodButton` | |
| `AutoSize` | Largura da data. Com `False`, os campos dividem a largura do componente | `True` |
| `OnChange` | Uma vez por mudança, com as duas datas já no lugar | |

Escolher um período dispara `OnChange` uma vez só. Para mudar as duas datas por código, use `SetRange`: atribuir uma e depois a outra dispara duas.

`StartField`, `EndField` e `Button` dão acesso aos três controles, por código:

```pascal
HyeDateRangeEdit1.EndField.MaxDate := Date;
```

## Este ou o THyePeriodButton

Use este em telas novas. O `THyePeriodButton` continua valendo para telas que já têm os campos, para `TDateEdit` e para quando os campos ficam separados.

O registro `THyeDateRange`, da unit `HyePeriodButton`, é outra coisa: o par de datas que `PeriodRange` devolve.

A demonstração está em [`demos/intervalo`](../demos/intervalo).
