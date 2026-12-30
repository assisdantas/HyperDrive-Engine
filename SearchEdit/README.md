# THyeSearchEdit

Campo de pesquisa que espera o usuário parar de digitar para pesquisar. Assim, "arroz" faz uma consulta, e não cinco. Pacote: `hyeeditsearch.lpk`. Unit: `HyeSearchEdit`.

## Uso

```pascal
procedure TForm1.HyeSearchEdit1Search(Sender: TObject; const ATerm: string);
begin
  Query.Close;
  Query.ParamByName('TERMO').AsString := '%' + UTF8UpperCase(ATerm) + '%';
  Query.Open;
end;
```

com `SELECT ... WHERE UPPER(DESCRICAO) LIKE :TERMO`. A `UTF8UpperCase` está na unit `LazUTF8`.

Ao abrir, a tela não pesquisa. Para já mostrar a lista, chame `HyeSearchEdit1.SearchNow` no `OnShow`.

## Teclas e botão

| Ação | O que acontece |
|---|---|
| Digitar e parar | Pesquisa depois de `Delay` |
| Enter | Pesquisa na hora, mesmo com o termo repetido, sem acionar o botão `Default` do form |
| Lupa, com o campo vazio | Pesquisa na hora |
| X, que aparece no lugar da lupa quando há texto | Limpa e pesquisa |
| Esc | Com texto, limpa e pesquisa. Vazio, segue para o form |
| Seta para baixo | Vai para `ResultControl` |

## Propriedades, métodos e eventos

| Nome | O que faz | Padrão |
|---|---|---|
| `OnSearch` | A hora de pesquisar. `ATerm` vem sem espaços nas pontas; vazio, o campo foi limpo | |
| `Delay` | Espera depois da última tecla, em milésimos de segundo. `0`: só com Enter ou a lupa | `400` |
| `MinChars` | Com menos letras que isto, só pesquisa com Enter. Campo limpo sempre pesquisa | `1` |
| `ResultControl` | A grade ou lista do resultado | |
| `TextHint` | O texto cinza do campo vazio. Ao soltar no form, vem "Pesquisar" | |
| `SearchNow`, `CancelSearch` | Pesquisa já; desiste da que está esperando | |
| `Term`, `Pending` | O texto sem espaços nas pontas; há pesquisa esperando | |

## O que saber

- **Só o usuário dispara a pesquisa.** Mudar ou limpar `Text` por código não dispara, e cancela a que estiver esperando. Para pesquisar, chame `SearchNow`.
- **O mesmo termo não é pesquisado de novo**, a não ser com Enter: digitar uma letra e apagá-la não refaz a consulta.
- **A consulta continua travando a tela enquanto roda.** O componente reduz quantas são feitas, não o tempo de cada uma. Em tabela grande, use `MinChars = 3` ou `Delay = 0`.
- **Uma pesquisa não começa dentro de outra.** Se o `OnSearch` trata mensagens, a seguinte espera.
- **Tela escondida não pesquisa.**

O campo com botão é o da LCL (o mesmo do `TEditButton`).

A demonstração está em [`demos/pesquisa`](../demos/pesquisa).
