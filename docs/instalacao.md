# Instalação

## O que é preciso

- Windows, 32 ou 64 bits.
- Lazarus com FPC 3.2.2. A biblioteca é compilada e testada no Lazarus 4.8, em 32 e 64 bits.
- Nada além do que vem com o Lazarus.

## Pela IDE

Os pacotes são independentes, menos o `hyeeditdaterange`, que precisa do `hyebuttonperiod`: instale o do botão antes. Para cada um:

1. No Lazarus, use **Pacote > Abrir arquivo de pacote (.lpk)** e escolha `PeriodButton\hyebuttonperiod.lpk`, `TitlePanel\hyetitlepanel.lpk`, `LoadingPanel\hyepanelloading.lpk`, `NumberEdit\hyeeditnumber.lpk`, `DateRange\hyeeditdaterange.lpk`, `SearchEdit\hyeeditsearch.lpk`, `InfoCard\hyecardinfo.lpk`, `Notification\hyenotify.lpk`, `SectionPanel\hyepanelsection.lpk`, `TabBar\hyebartabs.lpk` ou `Theme\hyeapptheme.lpk`.
2. Na janela do pacote, clique em **Compilar** e depois em **Usar > Instalar**.
3. Confirme a recompilação da IDE. Ela reabre com o componente na aba `Hyperdrive Engine` da paleta.

Não mova a pasta depois de instalar: o Lazarus guarda o caminho do `.lpk`.

## Pela linha de comando

Com o Lazarus fechado, na pasta do repositório:

```powershell
C:\lazarus\lazbuild.exe --add-package PeriodButton\hyebuttonperiod.lpk TitlePanel\hyetitlepanel.lpk LoadingPanel\hyepanelloading.lpk NumberEdit\hyeeditnumber.lpk DateRange\hyeeditdaterange.lpk SearchEdit\hyeeditsearch.lpk InfoCard\hyecardinfo.lpk Notification\hyenotify.lpk SectionPanel\hyepanelsection.lpk TabBar\hyebartabs.lpk Theme\hyeapptheme.lpk --build-ide=
```

Troque `C:\lazarus` pela pasta da sua instalação.

Para só compilar projetos que usam os pacotes, sem instalá-los na IDE, basta registrá-los:

```powershell
C:\lazarus\lazbuild.exe --add-package-link PeriodButton\hyebuttonperiod.lpk TitlePanel\hyetitlepanel.lpk LoadingPanel\hyepanelloading.lpk NumberEdit\hyeeditnumber.lpk DateRange\hyeeditdaterange.lpk SearchEdit\hyeeditsearch.lpk InfoCard\hyecardinfo.lpk Notification\hyenotify.lpk SectionPanel\hyepanelsection.lpk TabBar\hyebartabs.lpk Theme\hyeapptheme.lpk
```

## Usar em um projeto

Soltar o componente no form já acrescenta o pacote ao projeto. Quem cria o componente por código acrescenta em **Projeto > Inspetor de projetos > Adicionar > Novo requisito**.

| Componente | Pacote | Unit |
|---|---|---|
| `THyePeriodButton` | `hyebuttonperiod` | `HyePeriodButton` |
| `THyePanelTitle` | `hyetitlepanel` | `HyePanelTitle` |
| `THyeLoadingPanel` | `hyepanelloading` | `HyeLoadingPanel` |
| `THyeCurrencyEdit`, `THyeNumberEdit` | `hyeeditnumber` | `HyeNumberEdit` |
| `THyeDateRangeEdit` | `hyeeditdaterange` | `HyeDateRangeEdit` |
| `THyeSearchEdit` | `hyeeditsearch` | `HyeSearchEdit` |
| `THyeInfoCard` | `hyecardinfo` | `HyeInfoCard` |
| `THyeNotification` | `hyenotify` | `HyeNotification` |
| `THyeSectionPanel` | `hyepanelsection` | `HyeSectionPanel` |
| `THyeTabBar` | `hyebartabs` | `HyeTabBar` |
| `THyeTheme` | `hyeapptheme` | `HyeTheme` |

As units da pasta `HyEUnidades` não têm pacote: copie a de que precisa para o projeto ou aponte o caminho da pasta em **Opções do projeto > Caminhos > Outros arquivos de units**.

## Atualizar

1. Leia "Atenção ao atualizar" no [histórico](../CHANGELOG.md).
2. Baixe a versão nova por cima da antiga, na mesma pasta.
3. Recompile a IDE em **Ferramentas > Construir Lazarus**. Sem isso, o designer continua com o componente antigo.
4. Recompile as aplicações.

## Problemas comuns

| Sintoma | O que fazer |
|---|---|
| "Broken dependency" ou pacote não encontrado | O pacote não está registrado nesta instalação do Lazarus. Abra o `.lpk` nela uma vez, ou use `--add-package-link` |
| "Classe não encontrada" ao abrir o form | O pacote não está instalado na IDE. Cancele, sem deixar o Lazarus remover o componente, e instale o pacote |
| Faltam componentes na aba `Hyperdrive Engine` | A paleta foi personalizada e guardou a lista antiga da aba. Em **Ferramentas > Opções > Paleta de Componentes**, use **Restaurar padrões**. Isso desfaz a personalização de todas as abas |
| O componente muda na aplicação, mas não no designer | Falta recompilar a IDE |
| Duas instalações do Lazarus | Cada uma tem o seu registro de pacotes: repita a instalação nas duas |
