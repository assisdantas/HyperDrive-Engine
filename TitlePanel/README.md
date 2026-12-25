# THyePanelTitle

Barra de título própria para formulários do Lazarus, no lugar da original do Windows: título, subtítulo,
versão e os botões minimizar, maximizar/restaurar e fechar. Pacote: `hyetitlepanel.lpk`.

- Arrastar a barra move a janela; duplo clique maximiza ou restaura.
- Arrastar uma janela maximizada a restaura debaixo do mouse.
- Maximizar respeita a barra de tarefas e o monitor em que a janela está.

## Borda da janela

O `BorderStyle` do form decide:

- `bsSizeable` (padrão do Lazarus): o componente esconde só a barra original. Ficam a borda, a
  sombra, o redimensionar (também pela borda de cima) e o encaixe nos cantos da tela.
  `HideCaption = False` mostra a barra original.
- `bsNone`: janela sem borda nenhuma, de tamanho fixo.

Para devolver a borda a um form que usa `bsNone`, basta trocar para `bsSizeable`. Com a borda, a
área do form fica cerca de 31 px mais alta que o `Height` dele: posicione por `Align` ou
`Anchors`, ou use `ClientHeight`.

Em sessão remota sem a composição do Windows, como em alguns aplicativos publicados, o Windows
desenharia a barra e as bordas antigas por cima da janela. Nesse caso o componente mesmo desenha
uma borda fina, na cor da barra e do form. A troca é automática: ele percebe quando o Windows
pinta a moldura antiga e assume dali em diante.

## Propriedades

| Propriedade | Uso |
|---|---|
| `Title`, `SubTitle`, `Version` | Textos. Os longos terminam em reticências |
| `TitleFont`, `SubTitleFont`, `VersionFont`, `Color`, `LineColor` | Aparência |
| `ControlImages`, `CloseImageIndex`, `MaximizeImageIndex`, `RestoreImageIndex`, `MinimizeImageIndex` | Botões por imagem |
| `UseGlyphs` | Botões desenhados na cor de `TitleFont`, mesmo com `ControlImages`. Sem imagens, já é assim |
| `Show...Button`, `Enable...Button`, `ShowVersionLine` | O que aparece e o que funciona |
| `HideCaption` | Esconde a barra original do form (padrão) |
| `ShowHint` | Dica com o nome de cada botão |

## Por código

- `MinimizeForm`, `ToggleMaximize`, `CloseForm`: o mesmo que os botões.
- `UpdateMaximizeState(True)` e `NormalBounds`: para a janela que já abre maximizada. Sem
  `NormalBounds`, restaurar a deixa centralizada, com 3/4 da tela.
- `OnMinimize` e `OnClose` substituem a ação padrão; `OnMaximize` e `OnRestore` vêm depois dela.
