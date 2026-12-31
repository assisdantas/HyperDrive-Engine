# Lançar uma versão

O Online Package Manager (OPM) é a loja de pacotes que vem no Lazarus. Quem instala por ele não baixa nem abre o `.lpk` à mão.

## 1. Mudar a versão

A mesma versão, nestes lugares:

| Arquivo | O que mudar |
|---|---|
| Os `.lpk` de todos os componentes | Em **Opções do pacote > Integração com a IDE**, ou na linha `Version` |
| `opm/update_HyperdriveEngine.json` | `Version` de cada pacote e o número no fim de `DownloadZipURL` |
| `CHANGELOG.md` | Título da versão, com a data, no lugar de "Não lançada" |

Componente novo precisa também de uma entrada em `opm/update_HyperdriveEngine.json`. Mude esse arquivo só no lançamento: o OPM lê o que está no `main`.

## 2. Testar e montar o pacote

Rode os testes em 32 e 64 bits e abra as demonstrações. Depois, com tudo no commit, no PowerShell 7:

```powershell
pwsh opm\preparar.ps1
```

O script confere se as versões batem e monta `opm\saida\HyperdriveEngine`, só com os arquivos do repositório. Ele não envia nada.

## 3. Publicar no GitHub

Envie o commit para o `main` e crie a tag `vX.Y.Z` nele, por exemplo `v2.1.0`. O `DownloadZipURL` aponta para o `.zip` que o GitHub gera dessa tag: sem ela, a atualização pelo OPM falha.

Depois da tag, crie a release, que é onde as pessoas procuram o download:

1. No GitHub, abra **Releases > Draft a new release** e escolha a tag.
2. No título, ponha `Hyperdrive Engine X.Y`. No texto, a parte da versão no `CHANGELOG.md` e como instalar.
3. Anexe `opm\saida\HyperdriveEngine.zip`, sem mudar o nome: o link `releases/latest/download/HyperdriveEngine.zip` depende dele.
4. Deixe marcado **Set as the latest release** e publique.

Com o GitHub CLI, o mesmo em um comando, com o texto em `notas.md`:

```powershell
gh release create vX.Y.Z opm\saida\HyperdriveEngine.zip --verify-tag --latest --title "Hyperdrive Engine X.Y" --notes-file notas.md
```

## 4. Enviar ao OPM

Só na primeira vez, ou se os dados abaixo mudarem. Nas versões seguintes, o OPM lê o arquivo de atualização no GitHub e oferece a versão nova sozinho.

1. No Lazarus, abra **Pacote > Online Package Manager** e escolha **Criar repositório de pacote** (*Create repository package*).
2. Escolha a pasta `opm\saida\HyperdriveEngine`. Todos os pacotes devem aparecer marcados.
3. Preencha:

| Campo | Valor |
|---|---|
| Category | `Date and Time, Panels` |
| Display name | `Hyperdrive Engine` |
| Home page | `https://github.com/assisdantas/HyperDrive-Engine` |
| Update link (JSON) | `https://raw.githubusercontent.com/assisdantas/HyperDrive-Engine/main/opm/update_HyperdriveEngine.json` |
| Community description | O texto abaixo |
| Lazarus compatibility, em cada pacote | `4.8.0` |
| FPC compatibility, em cada pacote | `3.2.2` |
| Supported widgetsets, em cada pacote | `win32/win64` |

```text
Twelve components for Windows desktop applications. THyePeriodButton: a button with a menu of ready-made periods (today, current month, last year...) that fills a pair of TDateTimePicker or TDateEdit. THyePanelTitle: a custom title bar with title, subtitle, version and window buttons that replaces the Windows one and keeps borders, shadow and snapping. THyeLoadingPanel: a wait panel with ring, text and progress bar that keeps animating while the application is blocked by a query. THyeCurrencyEdit and THyeNumberEdit: edits for money and numbers with an exact Currency value. THyeDateRangeEdit: two date fields plus the period menu in a single component. THyeSearchEdit: a search box that waits until the user stops typing before searching. THyeInfoCard: a dashboard card with title, highlighted value and detail. THyeNotification: short stacked messages in the corner of the form that close by themselves. THyeSectionPanel: a titled panel for grouping controls. THyeTabBar: custom-drawn tabs for a TPageControl. THyeTheme: application-wide colour themes, switched at run time, that the other components follow. Default texts in Brazilian Portuguese, translatable. Windows only.
```

4. Deixe desmarcada a opção de criar o JSON de atualização: ele já existe no repositório. Clique em **Submeter** (*Submit*).

O pacote passa pela equipe do OPM antes de entrar na lista. Quando ele aparecer lá, acrescente ao `README.md` e ao `docs/instalacao.md` a instalação pelo OPM.
