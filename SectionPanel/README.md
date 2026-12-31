# THyeSectionPanel

Painel com título, para separar as partes de uma tela. Faz o papel do `TGroupBox`. Pacote: `hyepanelsection.lpk`. Unit: `HyeSectionPanel`.

## Uso

Escreva o título em `Caption` e ponha os controles dentro. Os que usam `Align` ficam abaixo do título, com 8 px de folga nas bordas. Com `Caption` vazio, a faixa do título some.

Os controles sem `Align` ficam onde você os puser: o painel não os afasta do título.

| Propriedade | O que faz | Padrão |
|---|---|---|
| `Caption` | O título, em negrito | vazio |
| `Color` | O fundo | `clWindow` |
| `AccentColor` | O filete da esquerda, para chamar a atenção. `clNone`: sem filete | `clNone` |
| `Font` | A letra do título. Os controles de dentro a herdam, sem o negrito | |

## Com um tema

Numa aplicação com [`THyeTheme`](../Theme/README.md), o painel ganha cantos arredondados e o título sai na cor da marca. `Color` e `Font.Color` escolhidos por você ficam. Se `AccentColor` é uma cor do tema, como `HyeThemeColor(tcNegative)`, passa para a equivalente a cada troca.

A demonstração está em [`demos/tema`](../demos/tema).
