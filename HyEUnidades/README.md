# hyeutils

Funções para grades, campos, texto e recursos embutidos. É uma unit avulsa, fora dos pacotes, que só depende do Lazarus: copie `hyeutils.pas` para o projeto. Nenhum componente precisa dela.

| Função | O que faz |
|---|---|
| `ReOrderField(Grade, Campo, 'ASC')` | Põe a seta de ordenação no título da coluna e tira a das outras |
| `GetSelectedCodesFromDBGrid(Grade, Campo)` | Valores das linhas selecionadas, na ordem da grade. Sem `Campo`, vale o primeiro |
| `CalculateGrandTotal(Dataset, Campo)` | Soma uma coluna sem sair do registro atual |
| `ClearAllEdits(Form, ['edtCodigo'])` | Limpa os campos, menos os da lista. Um painel na lista protege tudo o que está dentro dele |
| `HaveEmptyEdit(Form, ['edtObs'])` | Avisa se há campo vazio e devolve `True`. A mensagem usa o `Hint` do campo |
| `TryParseCurrency(Texto, Valor)` | Lê `R$ 1.234,56`. Devolve `False` se o texto não for um valor |
| `FormatCurrencyString(Texto)` | O mesmo, mas devolve 0 para texto inválido |
| `ExtractResource`, `ExtractResourceToMemory` | Tiram um recurso `.lrs` embutido para arquivo ou memória |
| `TranslateFromResource` | Traduz a aplicação por um `.po` embutido |
