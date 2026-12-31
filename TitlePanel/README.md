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
- `bsSingle`: igual, mas de tamanho fixo.
- `bsDialog`, `bsToolWindow`, `bsSizeToolWin`: igual, só com o botão fechar.
- `bsNone`: janela sem borda nenhuma, de tamanho fixo.

No form com borda, os botões seguem também o `BorderIcons`: sem `biMaximize`, por exemplo, o botão
maximizar some e o duplo clique não maximiza. Em `bsNone`, o `BorderIcons` não é usado: escolha os
botões por `Show...Button`.

Se o form tem `TMainMenu`, a barra original continua aparecendo, porque é nela que o Windows põe o
menu. Para ficar só com o painel, use uma `TToolBar` ou um `TPopupMenu`.

Use um painel por form. Havendo mais de um, só o primeiro cuida da janela; se ele for destruído,
outro assume.

Para devolver a borda a um form que usa `bsNone`, basta trocar para `bsSizeable`. Com a borda, a
área do form fica cerca de 31 px mais alta que o `Height` dele: posicione por `Align` ou
`Anchors`, ou use `ClientHeight`.

Em sessão remota sem a composição do Windows, como em alguns aplicativos publicados, o Windows
desenharia a barra e as bordas antigas por cima da janela. Nesse caso o componente mesmo desenha
uma borda fina, na cor da barra e do form. A troca é automática: ele percebe quando o Windows
pinta a moldura antiga e assume dali em diante.

No Windows 11, parar o mouse sobre o maximizar mostra os layouts de encaixe, em form `bsSizeable`
com o painel direto nele. O painel do Windows aparece no lugar da dica desse botão.

## Teclado e leitor de tela

- Alt + espaço abre o menu do sistema e Alt + F4 fecha, como em qualquer janela com borda.
- Com `TabStop = True`, a barra entra na ordem do Tab: as setas trocam de botão, Enter ou espaço
  aperta. O padrão é `False`, como na barra original.
- Leitores de tela (NVDA, JAWS, Narrador) encontram o título e os botões, com nome e estado.

## Form dentro de outro form

Num form aberto dentro de outro (com `Parent`, em uma aba, por exemplo), o painel é só um cabeçalho:
não arrasta nem maximiza, e só o botão fechar aparece, para fechar o form embutido. O minimizar
aparece se houver `OnMinimize`. A janela principal não é afetada.

## Propriedades

| Propriedade | Uso |
|---|---|
| `Title`, `SubTitle`, `Version` | Textos. Os longos terminam em reticências. Com título de letra grande, o subtítulo desce: aumente o `Height` da barra |
| `TitleFont`, `SubTitleFont`, `VersionFont`, `Color`, `LineColor` | Aparência |
| `ControlImages`, `CloseImageIndex`, `MaximizeImageIndex`, `RestoreImageIndex`, `MinimizeImageIndex` | Botões por imagem |
| `UseGlyphs` | Botões desenhados na cor de `TitleFont`, mesmo com `ControlImages`. Sem imagens, já é assim |
| `Show...Button`, `Enable...Button`, `ShowVersionLine` | O que aparece e o que funciona |
| `HideCaption` | Esconde a barra original do form (padrão) |
| `ShowHint` | Dica com o nome de cada botão |
| `TabStop` | Botões pelo teclado |

## Por código

- `MinimizeForm`, `ToggleMaximize`, `CloseForm`: o mesmo que os botões.
- `UpdateMaximizeState(True)` e `NormalBounds`: para a janela que já abre maximizada. Sem
  `NormalBounds`, restaurar a deixa centralizada, com 3/4 da tela.
- `OnMinimize` e `OnClose` substituem a ação padrão; `OnMaximize` e `OnRestore` vêm depois dela.
  Estes dois também avisam quando é o Windows que maximiza (Win + seta, arrastar para o topo da
  tela). Abrir o form já maximizado não dispara `OnMaximize`.

## Traduzir

Os nomes dos botões estão em `languages/hyepaneltitle.pot`. Traduza uma cópia e carregue antes de
abrir os forms, com a unit `Translations`:

```pascal
TranslateUnitResourceStrings('HyePanelTitle', 'languages\hyepaneltitle.en.po');
```

Numa aplicação com [`THyeTheme`](../Theme/README.md), a barra, os textos e os botões seguem o tema.

Exemplo completo: [`demos/titulo`](../demos/titulo).
