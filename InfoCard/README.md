# THyeInfoCard

Cartão com título, valor em destaque e detalhe, para painéis e resumos. Substitui o `TPanel` com três `TLabel` por um controle só. Pacote: `hyecardinfo.lpk`. Unit: `HyeInfoCard`.

## Uso

```pascal
crdSaldo.Value := 'R$ ' + FormatCurr('#,##0.00', Saldo);
crdSaldo.Detail := Format('%d contas', [Contas]);
if Saldo < 0 then
  crdSaldo.ValueColor := clRed
else
  crdSaldo.ValueColor := clGreen;
```

O título é o `Caption`. O texto chega pronto: o componente não formata números nem escolhe cores.

## Propriedades e eventos

| Nome | O que faz | Padrão |
|---|---|---|
| `Caption` | O título | |
| `Value` | O valor em destaque. Vazio, aparece um traço | vazio |
| `Detail` | A linha de baixo | vazio |
| `AccentColor` | A faixa da esquerda. `clNone`: sem faixa | `clHighlight` |
| `ValueColor` | A cor do valor. `clDefault`: a do `Font` | `clDefault` |
| `Images`, `ImageIndex` | O ícone, no canto direito | sem ícone |
| `OnClick` | O clique no cartão inteiro | |

## Clique

Basta preencher `OnClick`. O cartão passa a mostrar a mão e o contorno de destaque, entra na ordem do Tab e responde a Enter e Espaço. Para deixá-lo fora do Tab, use `TabStop = False`.

Sem `OnClick`, ele se comporta como um rótulo e não recebe o foco.

## Vários cartões na mesma linha

Ponha os cartões num `TPanel` e deixe a LCL dividir a largura:

| Propriedade do painel | Valor |
|---|---|
| `ChildSizing.Layout` | `cclLeftToRightThenTopToBottom` |
| `ChildSizing.ControlsPerLine` | a quantidade de cartões |
| `ChildSizing.EnlargeHorizontal`, `ShrinkHorizontal` | `crsHomogenousChildResize` |
| `ChildSizing.EnlargeVertical`, `ShrinkVertical` | `crsHomogenousChildResize` |
| `ChildSizing.HorizontalSpacing` | `8` |

Um cartão com `Visible = False` cede o espaço aos outros.

## O que saber

- **Valor comprido diminui de letra** até o tamanho do título. Se nem assim couber, termina em reticências: dê largura suficiente, para um número não aparecer pela metade.
- **O leitor de tela lê só o título.** Se o valor for essencial para quem usa leitor, mostre-o também num `TLabel` ou numa grade.

A demonstração está em [`demos/cartoes`](../demos/cartoes).
