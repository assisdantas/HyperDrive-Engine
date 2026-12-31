# THyeTheme

As cores da aplicação num lugar só, com troca de tema nas telas abertas. Pacote: `hyeapptheme.lpk`. Unit: `HyeTheme`. Só Windows.

## Uso

Solte um `THyeTheme` na tela principal. Os outros componentes Hyperdrive Engine passam a seguir o tema em todas as telas, inclusive nas que forem criadas depois. Para trocar:

```pascal
HyeTheme1.ThemeName := 'Verde';
```

**O tema é um só para a aplicação**, e não por form. Vale enquanto houver um `THyeTheme` com `Active = True`. Sem ele, cada componente volta à aparência padrão. Os outros pacotes não dependem deste.

No designer nada muda de cor: o tema vale com o programa em execução.

## Propriedades, eventos e métodos

| Nome | O que faz | Padrão |
|---|---|---|
| `ThemeName` | O tema em uso: `Azul`, `Verde`, `Grafite` ou um seu. Nome que não existe dá erro | `Azul` |
| `Active` | `False` desliga o tema | `True` |
| `Themes` | Os temas da aplicação, montados no Object Inspector | vazia |
| `OnChange` | Depois da troca, com tudo já nas cores novas | |
| `ApplyTo(Form)` | Inclui no tema os controles comuns da tela | |
| `StyleGrid(Grade)` | Veste uma `TDBGrid` ou `TStringGrid` | |
| `FillIcons(Lista, Códigos, Cor)` | Enche uma `TImageList` de ícones na cor do tema | |
| `GetThemeNames(Lista)`, `HasTheme(Nome)` | Os temas que existem, para montar um menu | |

O componente não guarda a escolha do usuário: grave `ThemeName` onde a aplicação guarda as preferências.

## As cores

| Cor | Para quê |
|---|---|
| `tcBrand` | A marca: barra de título, ícones, títulos de seção |
| `tcBackground`, `tcSurface` | O fundo da tela e o dos cartões |
| `tcBorder` | Contornos |
| `tcText`, `tcSoftText` | O texto e o texto secundário |
| `tcHeader`, `tcSelection`, `tcTotal`, `tcZebra` | Na grade: cabeçalho, linha escolhida, linha de total e linha alternada |
| `tcCredit`, `tcDebit`, `tcNegative` | Valores |
| `tcHighlight` | Destaque: foco e item ativo |

`HyeThemeColor(tcTotal)` devolve a cor do tema em uso.

## Criar um tema

No Object Inspector, acrescente um item em `Themes`, dê o nome e mude as cores. Ele começa com as do Azul. Ou por código, na ordem da tabela acima:

```pascal
RegisterHyeTheme('Areia', Cores);   // Cores: THyeThemeColors
```

O registro pode vir antes ou depois de o `THyeTheme` ser criado. Usar o nome de um tema pronto o substitui.

## O resto da tela

`TLabel`, `TPanel` e outros controles comuns não conhecem o tema. Em cada tela, no fim do `FormCreate`:

```pascal
pnlRodape.Color := HyeThemeColor(tcTotal);
HyeTheme1.ApplyTo(Self);
```

O fundo da tela passa para `tcBackground`. A cada troca, `Color` e `Font.Color` que tiverem uma cor do tema anterior recebem a equivalente do novo. As outras cores ficam como estão.

Se o tema tem a mesma cor em dois papéis, vale o primeiro da tabela. Nesse caso, ou no de cores desenhadas à mão, use o `OnChange`. Com `Active = False`, só o fundo da tela volta; os controles comuns ficam com as últimas cores.

## Grades

```pascal
HyeTheme1.StyleGrid(grdPedidos);
```

Tira as linhas verticais, o indicador e a borda, alterna a cor das linhas, clareia o cabeçalho e a seleção e deixa as linhas com 25 px. As cores acompanham a troca de tema; a que você mudar depois fica.

- Chame depois de atribuir o `OnPrepareCanvas` da grade. O seu evento continua valendo e roda por último.
- Na `TDBGrid`, as barras de rolagem passam a aparecer só quando há o que rolar.
- A largura das colunas não muda. Para preencher a grade, ordenar pelo título ou destacar totais, veja a unit [`hyegrid`](../HyEUnidades/README.md).
- Com `Active = False`, a grade fica com as últimas cores.

## Ícones

```pascal
HyeTheme1.FillIcons(ImageList1, [$E72C, $E749, $E716]);           // cor da marca
HyeTheme1.FillIcons(ImageList2, [$E7BA], tcNegative);
```

A lista é refeita com um ícone por código, na ordem, e de novo a cada troca de tema. Os códigos são os da fonte Segoe MDL2 Assets, do Windows 10 e do 11: veja a [lista da Microsoft](https://learn.microsoft.com/windows/apps/design/style/segoe-ui-symbol-font). O tamanho é o da `TImageList`; com `Scaled = True`, saem também as imagens para monitores de 150% e 200%.

Para a troca de tema alcançar a lista, ela precisa ter um dono, como toda `TImageList` posta no form.

## O que muda em cada componente

| Componente | Com o tema |
|---|---|
| `THyePanelTitle` | Fundo na cor da marca, textos em branco e botões desenhados. Em marca clara, os textos usam `tcText` |
| `THyePeriodButton`, `THyeDateRangeEdit` | Calendário na cor da marca, no lugar da imagem do botão |
| `THyeInfoCard` | Cantos arredondados e as cores do tema. Veja o [README dele](../InfoCard/README.md) |
| `THyeSectionPanel` | Cantos arredondados e título na cor da marca. `AccentColor` acompanha a troca |
| `THyeTabBar` | Aba ativa na cor da marca, com a linha na de destaque |
| `THyeLoadingPanel` | Anel e barra na cor da marca, fundo `tcSurface` |
| `THyeNotification` | Fundo e textos do tema; informação na cor da marca e erro em `tcNegative` |
| `THyeCurrencyEdit`, `THyeNumberEdit`, `THyeSearchEdit` | Nada: são campos do Windows |

**A cor que você escolheu fica.** Só segue o tema a propriedade que está no valor padrão. Se a cor escolhida for igual à padrão, ela também segue.

A demonstração está em [`demos/tema`](../demos/tema).
