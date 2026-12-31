# THyeTabBar

Abas com o desenho da suíte para um `TPageControl`. Pacote: `hyebartabs.lpk`. Unit: `HyeTabBar`. Só Windows.

## Uso

1. Ponha a barra com `Align = alTop` e, embaixo dela, o `TPageControl` com `Align = alClient`.
2. Em `PageControl` da barra, escolha o `TPageControl`.

Com o programa em execução, as abas e a moldura originais somem, e a barra mostra as páginas. No designer elas continuam, porque é por elas que se troca de página ao montar a tela.

O `TPageControl` continua cuidando das páginas. `ActivePage`, `TabVisible`, `OnChanging` e `OnChange` funcionam como antes, e a barra acompanha o que mudar por código.

| Nome | O que faz | Padrão |
|---|---|---|
| `PageControl` | As páginas. Vazio, as abas originais voltam | vazio |
| `PageAt(X, Y)` | O índice da página da aba nesse ponto, ou -1 | |
| `TabRect(Indice)` | O retângulo da aba; vazio se ela não aparece | |

## O que saber

- **Teclado:** a barra entra na ordem do Tab. Setas, Home e End trocam de página. A aba só ganha contorno quando se usa o teclado, não com o mouse.
- **Muitas abas:** se não cabem, todas encolhem e o texto termina em reticências. Não há setas de rolagem.
- **Fundo das páginas:** fica igual ao da barra. A página com `Color` escolhido por você não muda.
- **Página muito baixa**, como ao minimizar: ela para de encolher um pouco abaixo dos controles `alTop` dela, e o resto fica escondido. Sem isso, a LCL poderia parar com "loop detected".
- **Imagens das páginas** (`Images`, `ImageIndex`) não aparecem na barra.
- **O leitor de tela não lê as abas desenhadas.** Se isso for essencial, use as abas originais.

Numa aplicação com [`THyeTheme`](../Theme/README.md), as abas usam as cores dele.

A demonstração está em [`demos/tema`](../demos/tema).
