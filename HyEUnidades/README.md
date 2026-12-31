# Units avulsas

Funções prontas, fora dos pacotes, que só dependem do Lazarus. Copie para o projeto a unit de que precisa, ou ponha esta pasta nos caminhos de busca dele. Nenhum componente precisa delas.

| Unit | Para quê |
|---|---|
| [`hyeutils`](#hyeutils) | Grades, campos, texto e recursos embutidos |
| [`hyegrid`](#hyegrid) | Ordenar pelo título, preencher a largura, destacar totais e negativos |
| [`hyedraw`](#hyedraw) | Desenho com as bordas suaves, para gráficos. Só Windows |
| [`hyesettings`](#hyesettings) | Preferências do usuário e lugar da janela |

## hyeutils

| Função | O que faz |
|---|---|
| `ReOrderField(Grade, Campo, 'ASC')` | Põe a seta de ordenação no título da coluna e tira a das outras. Só a seta: para ordenar os dados, veja a `hyegrid` |
| `GetSelectedCodesFromDBGrid(Grade, Campo)` | Valores das linhas selecionadas, na ordem da grade. Sem `Campo`, vale o primeiro |
| `CalculateGrandTotal(Dataset, Campo)` | Soma uma coluna sem sair do registro atual |
| `ClearAllEdits(Form, ['edtCodigo'])` | Limpa os campos, menos os da lista. Um painel na lista protege tudo o que está dentro dele |
| `HaveEmptyEdit(Form, ['edtObs'])` | Avisa se há campo vazio e devolve `True`. A mensagem usa o `Hint` do campo |
| `DistributeWidths(Linha, [Cartao1, Cartao2], [2, 1])` | Reparte a largura de `Linha` entre os controles visíveis, na proporção dos pesos. Eles devem ter `Align = alLeft`. Chame no `OnResize` da linha e ao mostrar ou esconder um deles |
| `TryParseCurrency(Texto, Valor)` | Lê `R$ 1.234,56`. Devolve `False` se o texto não for um valor |
| `FormatCurrencyString(Texto)` | O mesmo, mas devolve 0 para texto inválido |
| `ExtractResource`, `ExtractResourceToMemory` | Tiram um recurso `.lrs` embutido para arquivo ou memória |
| `TranslateFromResource` | Traduz a aplicação por um `.po` embutido |

## hyegrid

```pascal
SortByTitle(grdPedidos, 'TIPO_LINHA');   // no FormCreate
FillGridWidth(grdPedidos);
```

Com um [`THyeTheme`](../Theme/README.md) na aplicação, as cores são as do tema.

### Ordenar pelo título

O clique no título ordena em crescente, depois em decrescente e, no terceiro, volta à ordem original. A ordenação é feita em memória, sem consultar o banco. Funciona com `TBufDataset` e `TSQLQuery`; com outro dataset, o clique não faz nada.

- **Texto** é comparado como gente lê: `2 · ANA` antes de `10 · BIA`, `987,10` antes de `1.234,56`. O ponto é sempre separador de milhar.
- **Linhas de total:** o segundo parâmetro diz o campo que vem antes na ordem, sempre crescente. Se ele vale 0 nos detalhes e 1 no total, o total fica no fim.
- **Campo auxiliar:** se existe `PERIODO_ORD`, a coluna `PERIODO` é ordenada por ele. Serve para o texto que não ordena bem, como "Semana de 03/08".
- **Campos calculados** e *lookup* não são ordenados.
- A unit ocupa a `TitleImageList` da grade.

| Função | Quando chamar |
|---|---|
| `ReleaseSort(Dataset)` | Antes de recarregar. Volta à ordem original e lembra a escolha do usuário |
| `RestoreSort(DataSource)` | Depois de recarregar ou de refazer as colunas. Ordena de novo |
| `ClearSort(Grade)` | Para esquecer a escolha |
| `MouseOnTitle(Grade)` | No `OnDblClick`, para ignorar o duplo clique no título |

Enquanto ordena, a unit troca a comparação de texto da aplicação inteira. Não ordene com outra thread comparando textos.

### Preencher a largura

`FillGridWidth` alarga as colunas até ocupar a grade e refaz a conta a cada mudança de tamanho. Sem espaço, valem as larguras originais, com a barra de rolagem. A `TDBGrid` reparte a sobra entre todas; a `TStringGrid`, só para a coluna mais larga ou a que você indicar.

A coluna que o usuário arrasta fica na nova proporção. Para exportar ou imprimir, `OriginalWidth(Coluna)` devolve a largura sem o ajuste.

### Desenhar as células

```pascal
procedure TfrmPedidos.grdPedidosDrawColumnCell(...);
begin
  DrawGridCell(grdPedidos, Rect, DataCol, Column, State, qryPedidosTIPO_LINHA.AsInteger > 0);
end;
```

`DrawGridCell` põe o negativo em vermelho e, se o último parâmetro é `True`, a linha em negrito com o fundo de total. Para a `TStringGrid`, no `OnDrawCell`, há `DrawCellText`, com o texto centrado na altura e reticências, e `PrepareTitle`, com as cores do título.

## hyedraw

```pascal
Desenho := THyeDraw.Create(pbxGrafico.Canvas);   // dentro do OnPaint
try
  Desenho.Column(20, 100, 30, 14, clHighlight);
finally
  Desenho.Free;
end;
```

`Card`, `Bar`, `Column`, `Line`, `Polyline`, `Area` e `Dot`. As medidas são em pixels, com fração. São só as formas: escala, eixos e legendas do gráfico ficam com a aplicação.

## hyesettings

```pascal
RestoreWindow(Self);                            // no FormCreate
SaveWindow(Self);                               // no FormClose
Ordem := ReadSetting('Pedidos', 'Ordem', 0);
WriteSetting('Pedidos', 'Ordem', 2);
```

O `.ini` tem o nome do executável e fica na pasta dele ou, se ela não aceita gravação, em `%LOCALAPPDATA%`. Para escolher outro, atribua `HyeSettingsFile` antes do primeiro uso. Falha ao ler ou gravar não interrompe a aplicação. Não guarde senhas nele: é um arquivo de texto.

Uma janela que ficou num monitor desligado volta para o centro. Em form sem borda (`BorderStyle = bsNone`), só a aplicação sabe se ele está maximizado: use `RestoreWindow(Self, Normal)`, que devolve o lugar normal, e `SaveWindow(Normal, Maximizado)`.
