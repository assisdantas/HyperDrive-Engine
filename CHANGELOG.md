# Histórico de alterações

As mudanças que podem exigir ajuste em aplicações existentes estão em **Atenção ao atualizar**.

## 2.2.1 (31/12/2026)

### Corrigido

- `THyeTabBar`: a aba escolhida não fica mais com o contorno pontilhado do Windows ao usar o mouse ou abrir a tela. Com o teclado, o contorno é uma linha na cor de destaque.

## 2.2 (31/12/2026)

Três pacotes novos: tema, painel com título e abas. Sem um `THyeTheme` na aplicação, os componentes existentes continuam como estavam.

### Novo

- Componente `THyeTheme`: cores da aplicação num lugar só, com troca de tema nas telas abertas, temas prontos e temas da aplicação. Os outros componentes o seguem, sem depender do pacote. Demonstração em `demos/tema`.
- `THyeTheme`: `StyleGrid` veste uma grade e `FillIcons` enche uma `TImageList` de ícones. Os dois acompanham a troca de tema.
- Componente `THyeSectionPanel`: painel com título, no papel do `TGroupBox`, e filete colorido opcional.
- Componente `THyeTabBar`: abas com o desenho da suíte para um `TPageControl`.
- `THyeInfoCard`: `IconCode` desenha um ícone da fonte Segoe MDL2 Assets na cor do cartão, com ou sem tema. `ThemeRole` escolhe a cor do cartão pelo papel no tema.
- `THyeInfoCard`: `ShowDetail = False` deixa o cartão só com título e valor, para cartões baixos. `ValueScale` escolhe o tamanho do valor.
- Unit `hyegrid`: ordenação pelo título, em memória e com os totais no lugar; colunas na largura da grade; linha de total e valor negativo.
- Unit `hyedraw`: barras, colunas, linhas, áreas e pontos com as bordas suaves, para gráficos e controles próprios.
- Unit `hyesettings`: preferências do usuário e lugar da janela num `.ini`.
- `hyeutils`: `DistributeWidths` reparte a largura de uma linha entre os controles visíveis.

### Corrigido

- `THyeNotification`: o símbolo do aviso sai com as bordas suaves, sem serrilhado.

## 2.1 (30/12/2026)

Seis pacotes novos. Os componentes da 2.0 não mudaram: os forms existentes abrem sem alteração.

### Novo

- Componente `THyeLoadingPanel`: aviso de espera com anel, texto e progresso. O anel gira mesmo com a aplicação parada numa consulta. Demonstração em `demos/espera`.
- Componentes `THyeCurrencyEdit` e `THyeNumberEdit`: campos de valor em reais e de número, com valor exato em `Currency`. Texto ambíguo não entra. Demonstração em `demos/valores`.
- Componente `THyeDateRangeEdit`: dois campos de data com o menu de períodos, um só `OnChange` por mudança e a conferência do intervalo. Demonstração em `demos/intervalo`.
- Componente `THyeSearchEdit`: campo de pesquisa que espera o usuário parar de digitar, com lupa, botão de limpar e teclas. Demonstração em `demos/pesquisa`.
- Componente `THyeInfoCard`: cartão com título, valor em destaque, detalhe, faixa de cor, ícone e clique. Demonstração em `demos/cartoes`.
- Componente `THyeNotification`: avisos de informação, sucesso, alerta e erro no canto do form, sem tirar o foco. Demonstração em `demos/avisos`.
- A demonstração `demos/completa` usa todos os componentes no mesmo form, e os testes a abrem e operam.

## 2.0 (30/12/2026)

Primeira versão estável. Dos componentes, nenhuma propriedade, evento ou método da 1.1 mudou de nome: os forms existentes abrem sem alteração.

### Atenção ao atualizar

- `THyePeriodButton`: `StartDate` e `EndDate` valem 0 quando o campo está vazio. Confira isso antes de montar um filtro.
- `THyePanelTitle`: em form com borda, os botões seguem o `BorderIcons`, e `bsDialog` mostra só o de fechar.
- `THyePeriodButton`: aplicar um período ou limpar as datas passa a disparar o `OnChange` do `TDateTimePicker`, como já acontecia com o `TDateEdit`. Se a consulta é refeita no `OnChange` e também em `OnPeriodSelected`, ela rodará mais de uma vez.
- `THyePeriodButton`: `TDateTimePicker` com a caixa desmarcada (`ShowCheckBox`) vale 0.

### Novo

- `THyePeriodButton`: `MenuPeriods` escolhe os períodos do menu e a ordem deles.
- `THyePanelTitle`: layouts de encaixe do Windows 11 no botão maximizar; botões pelo teclado, com `TabStop`; título e botões visíveis para leitores de tela.
- Os dois componentes: textos traduzíveis e nomes de tipos com o prefixo `THye`, ao lado dos antigos.
- Unit `hyeutils`, com funções de tela, grade, texto e recursos.
- Testes automáticos em `tests/`.
- Licença, guia de instalação, documentação de cada parte e três demonstrações em `demos/`.

### Corrigido

- `THyePeriodButton`: a imagem posta em `Glyph` com o form já aberto não se perde mais, e as datas informadas em `OnPeriodSelected` respeitam os limites dos campos. O calendário acompanha a mudança de escala da tela, e voltar `IconColor` a `clDefault` devolve a imagem configurada.
- `THyePanelTitle`: painel em form embutido não age mais sobre a janela principal; minimizar um form modal não deixa a aplicação presa; a borda de cima redimensiona a janela; rótulos e outros controles sem janela própria aparecem também no fim da janela; dois painéis no mesmo form não disputam mais a janela; título de letra grande não invade o subtítulo; as medidas seguem a escala do monitor em que a janela está.

## 1.1 (25/12/2026)

- `THyePeriodButton`: suporte a `TDateEdit`; novos períodos; períodos futuros, com `ShowFuturePeriods`; limpeza das datas, com `AllowClear` e `OnDatesCleared`.
- `THyePanelTitle`: a barra e as bordas antigas não aparecem mais em sessão remota.
- Ícones dos componentes na paleta.
