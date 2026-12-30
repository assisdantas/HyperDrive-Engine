# THyeCurrencyEdit e THyeNumberEdit

Campos de valor em dinheiro e de número. Pacote: `hyeeditnumber.lpk`. Unit: `HyeNumberEdit`.

| Componente | Para | Começa |
|---|---|---|
| `THyeCurrencyEdit` | Preço, verba, total: `R$ 1.234,56` | em zero, com 2 casas |
| `THyeNumberEdit` | Código, quantidade, percentual: `12345` | vazio, sem casas |

## Uso

```pascal
Query.ParamByName('CODPROD').AsLargeInt := HyeNumberEdit1.AsInteger;
Query.ParamByName('PRECO').AsCurrency := HyeCurrencyEdit1.Value;
```

`Value` é do tipo `Currency`: exato, com até 4 casas, sem os erros de centavo do `Double`. Ele pode ser lido a qualquer momento, também durante a digitação. Não converta o `Text`.

Campo vazio vale `0`. Para saber se o usuário deixou de preencher, use `ValueEmpty`:

```pascal
if HyeNumberEdit1.ValueEmpty then
  raise Exception.Create('Informe o código do produto.');
```

## Digitação

- Com o foco, o campo mostra só o número, já selecionado. Ao sair, volta o formato.
- Só entram algarismos e uma vírgula, até o número de casas. O ponto do teclado numérico vale como vírgula.
- O sinal de menos só entra se `MinValue` for menor que zero.
- São aceitos até 14 algarismos na parte inteira.

Texto colado entra se for um número sem ambiguidade. Se não for, o campo fica como estava:

| Colado | Resultado, com 2 casas |
|---|---|
| `R$ 1.234,56` | 1234,56 |
| `1.234` | 1234 |
| `1.5`, `1234.56` | recusado: ponto que não separa milhar |
| `1,239` | recusado: perderia uma casa |

Os separadores são os da aplicação (`DefaultFormatSettings`), como nas grades.

## Propriedades

| Nome | O que faz | Padrão |
|---|---|---|
| `Value` | O valor. Atribuir arredonda para `Decimals`, com meio para cima: 0,125 vira 0,13 | `0` |
| `ValueEmpty` | Se o campo está vazio | `False` no de dinheiro, `True` no de número |
| `Decimals` | Casas decimais, de 0 a 4 | `2` no de dinheiro, `0` no de número |
| `MinValue`, `MaxValue` | Limites do que é digitado. `MaxValue = 0` é sem máximo | `0` |
| `CurrencySymbol` | Símbolo, só no de dinheiro. Vazio volta a `R$` | `R$` |
| `ShowThousands` | Separador de milhar, só no de número | `False` |
| `AsInteger` | O valor sem as casas, só no de número e por código | |

## Limites

O que o usuário digitar fora dos limites vai para o limite mais próximo ao sair do campo. Campo vazio continua vazio.

Um valor posto por código não é limitado: um registro antigo fora da faixa aparece como está, e só muda se o usuário o alterar.

As casas são diferentes: um valor com 4 casas num campo de 2 é arredondado ao entrar. Ponha em `Decimals` as casas da coluna do banco.

## Por código

- `Text` e `Clear` funcionam: `Text := '1.234,56'` muda o valor, e um texto que não é número dá erro (`EConvertError`).
- `ClearAllEdits` e `HaveEmptyEdit`, da `hyeutils`, funcionam com os dois. O de dinheiro com `R$ 0,00` conta como preenchido.
- `OnChange` dispara a cada tecla e quando o valor muda por código. Ganhar e perder o foco não dispara.

## No lugar de outros campos

| Antes | Agora |
|---|---|
| `TFloatSpinEdit`, com `DecimalPlaces` | `THyeNumberEdit`, com `Decimals` e sem as setas |
| `TEdit` de código, com `StrToInt(Edit1.Text)` | `THyeNumberEdit`, com `AsInteger` |
| `TCurrencyEdit` de outras bibliotecas | `THyeCurrencyEdit`, com `Value` |

Código com letra ou com zero à esquerda não é número: continue com `TEdit`.

A demonstração está em [`demos/valores`](../demos/valores).
