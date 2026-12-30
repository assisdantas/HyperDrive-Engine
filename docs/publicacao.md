# Lançar uma versão

O Online Package Manager (OPM) é a loja de pacotes que vem no Lazarus. Quem instala por ele não baixa nem abre o `.lpk` à mão.

## 1. Mudar a versão

A mesma versão, nestes lugares:

| Arquivo | O que mudar |
|---|---|
| `PeriodButton/hyebuttonperiod.lpk`, `TitlePanel/hyetitlepanel.lpk` | Em **Opções do pacote > Integração com a IDE**, ou na linha `Version` |
| `opm/update_HyperdriveEngine.json` | `Version` dos dois pacotes e o número no fim de `DownloadZipURL` |
| `CHANGELOG.md` | Título da versão, com a data |

## 2. Testar e montar o pacote

Rode os testes em 32 e 64 bits e abra as demonstrações. Depois, com tudo no commit, no PowerShell 7:

```powershell
pwsh opm\preparar.ps1
```

O script confere se as versões batem e monta `opm\saida\HyperdriveEngine`, só com os arquivos do repositório. Ele não envia nada.

## 3. Publicar no GitHub

Envie o commit para o `main` e crie a tag `vX.Y.Z` nele, por exemplo `v2.0.0`. O `DownloadZipURL` aponta para o `.zip` que o GitHub gera dessa tag: sem ela, a atualização pelo OPM falha.

## 4. Enviar ao OPM

Só na primeira vez, ou se os dados abaixo mudarem. Nas versões seguintes, o OPM lê o arquivo de atualização no GitHub e oferece a versão nova sozinho.

1. No Lazarus, abra **Pacote > Online Package Manager** e escolha **Criar repositório de pacote** (*Create repository package*).
2. Escolha a pasta `opm\saida\HyperdriveEngine`. Os dois pacotes devem aparecer marcados.
3. Preencha:

| Campo | Valor |
|---|---|
| Category | `Date and Time, Panels` |
| Display name | `Hyperdrive Engine` |
| Home page | `https://github.com/assisdantas/HyperDrive-Engine` |
| Update link (JSON) | `https://raw.githubusercontent.com/assisdantas/HyperDrive-Engine/main/opm/update_HyperdriveEngine.json` |
| Community description | O texto abaixo |
| Lazarus compatibility, nos dois pacotes | `4.8.0` |
| FPC compatibility, nos dois pacotes | `3.2.2` |
| Supported widgetsets, nos dois pacotes | `win32/win64` |

```text
Two visual components for Windows desktop applications. THyePeriodButton: a button with a menu of ready-made periods (today, current month, last year...) that fills a pair of TDateTimePicker or TDateEdit. THyePanelTitle: a custom title bar with title, subtitle, version and window buttons that replaces the Windows one and keeps borders, shadow and snapping. Default texts in Brazilian Portuguese, translatable. Windows only.
```

4. Deixe desmarcada a opção de criar o JSON de atualização: ele já existe no repositório. Clique em **Submeter** (*Submit*).

O pacote passa pela equipe do OPM antes de entrar na lista. Quando ele aparecer lá, acrescente ao `README.md` e ao `docs/instalacao.md` a instalação pelo OPM.
