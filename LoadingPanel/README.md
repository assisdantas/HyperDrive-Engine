# THyeLoadingPanel

Aviso de espera sobre o form, com anel girando, texto e barra de progresso. Pacote: `hyepanelloading.lpk`. Unit: `HyeLoadingPanel`. Só Windows.

O anel continua girando com a aplicação parada numa consulta, sem `Application.ProcessMessages` e sem levar a consulta para uma thread.

## Uso

Solte o componente no form. Ele aparece no designer, mas na aplicação fica escondido até `BeginWait`, que o mostra no centro.

```pascal
HyeLoadingPanel1.BeginWait('Consultando pedidos...');
try
  Query.Open;
finally
  HyeLoadingPanel1.EndWait;
end;
```

Use sempre `try..finally`: sem o `EndWait`, o form continua bloqueado. As chamadas podem ser aninhadas, e o painel some no último `EndWait`.

## Progresso

Com `Max` maior que zero, aparece uma barra no pé do painel. O texto e a barra são pintados na hora, mesmo dentro de um laço:

```pascal
HyeLoadingPanel1.Max := Total;
HyeLoadingPanel1.Position := 0;
HyeLoadingPanel1.BeginWait('Preparando...');
try
  for I := 1 to Total do
  begin
    HyeLoadingPanel1.Caption := Format('Fornecedor %d de %d', [I, Total]);
    GravarVerba(I);
    HyeLoadingPanel1.Position := I;
  end;
finally
  HyeLoadingPanel1.EndWait;
end;
```

## Propriedades e métodos

| Nome | O que faz | Padrão |
|---|---|---|
| `BeginWait(Texto)` | Mostra o painel. Sem texto, mantém o `Caption` | |
| `EndWait` | Esconde o painel e libera o form | |
| `Waiting` | Se há espera em andamento | |
| `Caption` | Texto, com uma ou mais linhas | vazio |
| `Max`, `Position` | Progresso, de 0 a `Max`. Com `Max = 0`, não há barra | `0` |
| `ShowRing` | Mostra o anel | `True` |
| `RingColor` | Cor do anel e da barra | `clHighlight` |
| `BlockForm` | Bloqueia mouse e teclado do form durante a espera | `True` |
| `Color`, `Font`, `Width`, `Height` | Aparência | |

## Durante a espera

- Com `BlockForm`, o que for clicado ou digitado é descartado. Isso evita que um segundo clique em "Gravar" grave de novo quando a primeira gravação terminar.
- O bloqueio vale para o form em que o painel está. Os outros forms da aplicação continuam livres quando ela trata mensagens.
- Um `MessageDlg` aberto no meio da espera funciona normalmente.
- Chame os métodos e mude as propriedades só na thread principal. Dentro de uma `TThread`, use `Synchronize`.
- Depois de uns 5 segundos sem resposta, o Windows costuma trocar a janela por uma cópia parada, com "Não está respondendo" no título. A primeira espera com anel desliga essa troca **na aplicação inteira**, até ela fechar. Com isso, uma janela travada de verdade também deixa de receber o aviso. Com `ShowRing = False`, nada muda.

Numa aplicação com [`THyeTheme`](../Theme/README.md), o anel, a barra e o fundo seguem o tema.

A demonstração está em [`demos/espera`](../demos/espera).
