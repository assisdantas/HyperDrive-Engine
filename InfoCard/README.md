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
| `ValueScale` | O tamanho da letra do valor, em porcentagem da letra do título (100 a 400) | 200 |
| `ShowDetail` | `False`: só título e valor, no meio da altura. Para cartões baixos | `True` |
| `AccentColor` | A faixa da esquerda. `clNone`: sem faixa | `clHighlight` |
| `ValueColor` | A cor do valor. `clDefault`: a do `Font` | `clDefault` |
| `Images`, `ImageIndex` | O ícone, no canto direito | sem ícone |
| `IconCode` | O ícone pelo código na fonte Segoe MDL2 Assets, que vem com o Windows 10 e o 11. Sai na cor do cartão e vence `Images` | `0` |
| `ThemeRole` | De qual cor do tema é o cartão | `crlAuto` |
| `OnClick` | O clique no cartão inteiro | |

## Clique

Basta preencher `OnClick`. O cartão passa a mostrar a mão e o contorno de destaque, entra na ordem do Tab e responde a Enter e Espaço. Para deixá-lo fora do Tab, use `TabStop = False`.

Sem `OnClick`, ele se comporta como um rótulo e não recebe o foco.

## Com um tema

Se a aplicação tem um [`THyeTheme`](../Theme/README.md), o cartão ganha cantos arredondados e as cores do tema. Com `IconCode`, o ícone fica num quadrado de tom claro e a faixa some; sem ele, a faixa vira um filete.

```pascal
crdClientes.IconCode := $E716;        // pessoas
crdClientes.ThemeRole := crlCredit;   // cor de crédito, que acompanha a troca de tema
```

`ThemeRole` aceita `crlBrand`, `crlHighlight`, `crlSoftText`, `crlCredit`, `crlDebit` e `crlNegative`, e vence `AccentColor`. Em `crlAuto`, a cor é a da marca, ou `AccentColor`, se você a mudou. `Color`, `Font.Color` e `ValueColor` escolhidos por você ficam; `ValueColor` com uma cor do tema passa para a equivalente na troca.

Os códigos dos ícones estão na [lista da Microsoft](https://learn.microsoft.com/windows/apps/design/style/segoe-ui-symbol-font). No Windows 7 e 8 a fonte não existe: use `Images`.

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

- **A linha do detalhe ocupa espaço mesmo vazia**, para os títulos de cartões vizinhos ficarem alinhados. Em cartões de até uns 70 px de altura, use `ShowDetail = False` em todos os da linha. Um `ValueScale` menor, como 140, deixa o conjunto mais folgado.
- **Valor comprido diminui de letra** até o tamanho do título. Se nem assim couber, termina em reticências: dê largura suficiente, para um número não aparecer pela metade.
- **O leitor de tela lê só o título.** Se o valor for essencial para quem usa leitor, mostre-o também num `TLabel` ou numa grade.

A demonstração está em [`demos/cartoes`](../demos/cartoes).
