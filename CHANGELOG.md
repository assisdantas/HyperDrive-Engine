# Histórico de alterações

As mudanças que podem exigir ajuste em aplicações existentes estão em **Atenção ao atualizar**.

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
