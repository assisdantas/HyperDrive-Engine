# THyeNotification

Avisos curtos no canto do form, que somem sozinhos. Pacote: `hyenotify.lpk`. Unit: `HyeNotification`.

## Uso

Solte o componente no form e chame:

```pascal
HyeNotification1.Show('Pedido gravado.', nkSuccess);
HyeNotification1.Show('Consulta atualizada.');
HyeNotification1.Show('Não foi possível enviar o e-mail.', nkError);
```

| Tipo | Quando usar | Some sozinho |
|---|---|---|
| `nkInfo` (padrão) | Informação | Sim |
| `nkSuccess` | A operação deu certo | Sim |
| `nkWarning` | Deu certo, mas há algo a conferir | Sim |
| `nkError` | Falhou, e o usuário precisa saber | Não: fica até o clique |

Clicar em qualquer ponto do aviso o fecha.

## Aviso ou MessageDlg

Use o aviso para o que o usuário só precisa saber. `Show` não para o código, e o aviso pode sumir sem ser lido. Continue com `MessageDlg` para perguntas, para erro que impede de prosseguir e para o que não pode passar despercebido.

## Propriedades e métodos

| Nome | O que faz | Padrão |
|---|---|---|
| `Show(Texto, Tipo)` | Mostra o aviso e volta na hora | |
| `Clear` | Fecha todos | |
| `Count` | Quantos estão na tela | |
| `Duration` | Tempo na tela, em milésimos de segundo. `0`: só fecha no clique | `4000` |

## O que saber

- **Não tira o foco** do campo em que o usuário está, nem entra na ordem do Tab.
- **Texto comprido fica mais tempo**, e o aviso espera enquanto o mouse está em cima dele.
- **O mesmo texto não se acumula:** se ainda está na tela, só o tempo recomeça.
- **Vários se empilham**, com o mais novo embaixo. Os que não cabem no form saem, a começar pelos mais antigos, inclusive os de erro.
- **Onde aparece:** no form em que o componente está. Em tela embutida numa aba, no form de fora. Num `TDataModule`, no form ativo.
- **Fechou o form, o aviso some.** Para avisar algo ao fechar uma tela, use o componente do form que continua aberto.
- **Só na thread principal.** De outra thread, use `Synchronize` ou `Queue`.
- **O leitor de tela não anuncia o aviso** quando ele aparece.
- Em form com `AutoSize` menor que o aviso, o form cresce para mostrá-lo.

## Por que não o TPopupNotifier

O da LCL abre em outra janela, na posição que a aplicação calcular, mostra um aviso por vez e não some sozinho.

Numa aplicação com [`THyeTheme`](../Theme/README.md), os avisos usam as cores dele.

A demonstração está em [`demos/avisos`](../demos/avisos).
