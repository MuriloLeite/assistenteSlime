# Slime | Como uma experiência pode mudar a vida de amanhã

**Investigação de arquitetura e protocolo experimental · main · [8f98c5185cfdb8fa831e402d9380afd1d2bb0fd9](https://github.com/MuriloLeite/assistenteSlime/tree/8f98c5185cfdb8fa831e402d9380afd1d2bb0fd9)**

Conferi o remoto por `git ls-remote origin refs/heads/main`, o histórico e a árvore local limpa. Analisei os componentes da raiz e de `cerebro/` ligados ao comportamento. Os planos e as variantes em `proxima-versao/` não são evidência de execução. Não alterei a aplicação, seus dados nem os testes. Usei testes isolados e estados sintéticos, sem abrir o mascote, conversar com Ollama ou observar o computador do usuário. As posições de código abaixo se referem a esse commit.

## 1. Parecer

**O próximo salto é conseguir interromper uma investigação, conservar a pergunta e voltar a ela quando surgir uma oportunidade informativa.** O teste decisivo é retirar uma lembrança específica de uma cópia do Slime e verificar se, diante da mesma oportunidade, a decisão muda de forma explicável. Uma autobiografia inteira que nunca altera essa escolha tem pouco valor cognitivo.

Há três prioridades, nesta ordem.

1. **Corrigir a sequência temporal da evidência.** O treino dos atos recebe informação posterior à decisão, inclusive o próprio alvo. A casa pode atualizar o gosto por uma atividade que perdeu a disputa para outra. Melhorar o otimizador agora pode reforçar ambas as distorções.
2. **Conectar as escalas.** O quarto aprende regularidades, a casa sorteia atividades, o refúgio conduz estudos e o Python mantém projetos. Falta um compromisso que sobreviva a essas fronteiras. A primeira integração deve ligar uma pergunta do quarto à escolha de voltar à mesa.
3. **Medir o preço da autonomia.** Se uma investigação aumenta o sono crítico, faz o Slime insistir com a pessoa ou apenas prolonga sequências de erros, ela fracassou. Descansar, desistir e ficar em silêncio são resultados legítimos.

**Leitura da evidência.** “Código” indica lógica observada, sem garantia de frequência em uso real. “Ensaio” indica execução descrita abaixo. “Inferência” indica uma consequência plausível. As seções de projeto contêm hipóteses e metas de aceitação propostas, sem promessas de ganho. O aparecimento de tradições complexas é especulativo. Nenhum resultado mede consciência.

## 2. O que foi medido

### Rede e trava em 60 dias

Executei `powershell.exe -NoProfile -File tests/Test-Lives.ps1 -Days 60`. O teste passou. Em [SlimeLives.cs](../tests/SlimeLives.cs#L128) há cinco agendas, mudança no dia de índice 30, 32 amostras por meia hora e 52 dias pontuados. A política antiga gera atos. A rede estima resultados sobre esse percurso. O ganho compara perdas da referência e da rede. As colunas agregadas combinam tarefas e não expressam percentuais de bem-estar.

|Perfil|Rede|Com trava|Exemplos sob rede, atos / fala|Erro do modelo de mundo sem → com imaginação|
|---|---:|---:|---:|---:|
|Fixo|−0,1732|+0,0157|0 / 0|0,17797 → 0,17675|
|Noturno|−0,1647|+0,0152|0 / 0|0,18390 → 0,18079|
|Caótico|+0,5306|+0,4663|1.037 / 473|0,20473 → 0,20164|
|Rejeita falas|−0,2640|+0,0154|0 / 0|0,18453 → 0,18239|
|Mudança|+0,1662|+0,2753|0 / 68|0,19082 → 0,18889|

**Resultado do ensaio.** 2/5 contra 5/5. Em quatro perfis a contribuição protegida dos atos foi zero. O ganho pode vir de presença e situação. O teste chama de recuperação a primeira sequência de três dias com ganho protegido positivo após a troca. Foram três dias, o mínimo possível. Isso não demonstra que o Slime refez a própria rotina em três dias. Os pequenos ganhos de imaginação são de previsão no simulador. Falta medir escolhas executadas e comparar várias sementes por perfil.

### Corpo em 30 dias

Executei `powershell.exe -NoProfile -File tests/Test-Effects.ps1 -Days 30`. Passaram as verificações do script. [SlimeEffects.Run](../tests/SlimeEffects.cs#L13) dá a cada semente 864.000 segundos avaliados, com alimentação, carinho, digitação e contextos agendados. As 16 horas de sono por dia ficam fora da pontuação. Crítico significa alguma necessidade acima de 0,8. Pausa conta segundos sem ato ativo, inclusive bloqueios.

|Semente|Crítico em segundos|Sono acima de 0,8|Atos|Interrupções|Pausa|
|---:|---:|---:|---:|---:|---:|
|1|357.475|332.377|56.988|809|64,2%|
|2|373.868|337.565|69.093|909|59,5%|
|3|227.749|176.113|63.310|850|62,0%|
|4|348.479|347.764|52.217|724|67,8%|
|5|210.059|189.443|57.693|751|65,6%|
|6|204.926|196.004|49.791|746|68,3%|

O tempo crítico variou de 23,7% a 43,3%. Sono domina o indicador. O laço chama `Step` acordado durante as oito horas e não executa a ida real à casa. Seria prematuro reduzir a pressão de sono com base nisso. Separar teste de estresse e simulação de vida completa. Aqui sementes mudam tanto mente quanto agenda, portanto a dispersão não isola personalidade.

### Duas sondas independentes em PowerShell 7

**Treino com a resposta na entrada.** Com semente 12, um segundo de avanço, `Decide` e `Event("pet",8)`, obtive ato 5, recompensa 1 e entrada 41 igual a 1. O problema é estrutural.

- [SlimeMind.Reward](../slime-mind.cs#L291) grava LastReward. [SlimeSenses.State](../slime-senses.cs#L87) inclui esse valor em v[41]. [Write-SlimeMoment](../slime-mind.ps1#L289) tira a fotografia atual e, havendo recompensa nova elegível, usa o mesmo valor como alvo e sobrescreve o ato. A quantização de entrada e saída difere, mas preserva o sinal.
- [Batch.Evaluate e Loss](../slime-trainer.cs#L161) usam o estado e o alvo do mesmo índice. No uso ao vivo, [CaptureAct](../slime-gate.cs#L171) guarda a previsão disponível antes da reação. No simulador [Slot](../tests/SlimeLives.cs#L140), o estado também precede a recompensa. O teste não reproduz a montagem da amostra de produção.
- A sonda comprova a coincidência, não o quanto a rede a explora. Zerar só v[41] deixa outras pistas posteriores, como tempo desde o carinho. Separar o instante de previsão do de avaliação é indispensável. Não concluir que as outras três saídas tenham o mesmo vazamento.

**Quarto.** Carreguei os dez objetos reais, rodei 20 sementes de 2.000 escolhas e medi as últimas mil por semente. A caixa surpresa recebeu 2.103 de 20.000 escolhas (10,52%), 459 acertos (21,83%) e **38 marcações de descoberta**. Nos demais objetos houve 17.802 acertos em 17.897 tentativas (99,47%). Replicação local deu os mesmos totais. A caixa tem sorteio entre oito efeitos, depois modificado pelo corpo. A taxa de referência condicional não é necessariamente 1/8.

Em [Do](../slime-quarto.cs#L72), um acerto após histórico não vazio sem acertos recentes pode gerar LastDiscovery. [Step-SlimeQuarto](../slime-quarto.ps1#L51) pode dar XP por isso. Não medi XP real nem demonstrei obsessão pela caixa. Demonstrei que o marcador não exige uma regra que se sustente fora da amostra. Um controle melhor compara o ganho futuro com um preditor que só conhece o corpo e as frequências da caixa.

<details><summary>Reprodução das sondas na raiz, em sessão nova e sem gravação de estado</summary>

```powershell
$ErrorActionPreference='Stop'
Add-Type -Path @('slime-mind.cs','slime-senses.cs','slime-quarto.cs')
$m=[SlimeMind]::new(12);$s=[SlimeSenses]::new();$c=[SlimeContext]::new()
$m.Step(1,10,$false,$false,0);$m.Decide();$m.Event("pet",8); @($s.State($m,$c)[41],$m.LastReward,$m.LastRewardAct)
$objects=Get-Content -Raw slime-quarto.json | ConvertFrom-Json
foreach($seed in 1..20){
$r=[SlimeQuarto]::new($seed)
foreach($o in $objects){[void]$r.Add($o.nome,$o.aparencia,$o.efeitos)}
$box=0;$hit=0;$disc=0;$other=0
foreach($t in 1..2000){$a=$r.Choose();$i=[int][math]::Floor($a/4);[void]$r.Do($i,$a%4);if($t -gt 1000){if($i -eq 9){$box++;$hit+=[int]$r.LastHit;$disc+=[int]$r.LastDiscovery}else{$other+=[int]$r.LastHit}}}
"$seed $box $hit $disc $other"
}
```

As colunas após os três números da primeira sonda são semente, escolhas da caixa, acertos da caixa, descobertas da caixa e acertos restantes. O índice 9 depende da ordem atual do JSON.
</details>

## 3. Anatomia da decisão atual

### Corpo, contexto e vontade

**Percepção.** [Update-SlimeMind](../slime-mind.ps1#L223) liga relógio, sensores, refúgio e mente. [SlimeSenses.State](../slime-senses.cs#L72) produz 48 entradas com ciclos horários, corpo, humor, categoria de janela e digitação condicionadas às permissões, energia e eventos recentes. [Sense](../slime-mind.cs#L905) aprende presença e ocupação em meias horas separando dia útil e fim de semana. Com três observações, Here ≥ 0,6 indica presença habitual e Busy ≥ 0,4 indica concentração. Há antecipação de retorno. O contexto escondido é tratado separadamente em [Update-SlimeContext](../slime-context.ps1#L322).

**Regulação.** [Step](../slime-mind.cs#L251) recebe fome normalizada. [SlimeRoutine.Hunger](../slime-routine.cs#L155) combina minutos e esforço. Fadiga e medo decaem, sono acumula pressão S e usa relógio e ausência para transições. Tédio e curiosidade crescem mais devagar na ausência. Carência cresce acordado. Humor converge ao temperamento afetado pela fome. Há várias escalas, de segundos para medo a cerca de 30 dias de constante de decaimento de Q e Wt. A simulação distingue tempo vivido de suspensão em Grow. Acordar após horas não equivale a ter realizado centenas de experiências.

**Escolha.** [Rank](../slime-mind.cs#L470) combina redução esperada de necessidade quadrática ponderada, afinidade, efeito aprendido, valor relativo, humor, custo e recência. Filtra movimentos pelo contexto, intervalos e participação recente acima de 26% quando o total supera seis. [Choose](../slime-mind.cs#L532) sorteia entre os três melhores com temperatura herdada. Sob orientação neural tende ao primeiro, testa o segundo a cada 20 decisões guiadas elegíveis e pode aproveitar simulação curta. [DecideOnce](../slime-mind.cs#L621) ainda intercala cenas, pausas, pendências e gestos. RestFraction usa histórico de efeitos. Nem toda diversidade observada vem de curiosidade.

**Personalidade.** Genome modula ritmos, peso social, aprendizado e exploração. Liking dá bônus nominais a poucos atos. CharacterDay e DriftTrait limitam a mudança a ±5 em relação ao início mensal. Eventos agradáveis ou bruscos influem em Character, Rank e MaySpeak. Grow também ajusta Drift lentamente. Feel usa duração e intervalo de quatro estados. Humor já afeta utilidade, mas a avaliação “falhou por minha estratégia ou porque fui interrompido?” ainda não é uma explicação reutilizada de forma geral. Dois indivíduos podem divergir por Q, associação, lugar e história. É preciso controlar acaso e exposição para demonstrar o efeito.

**Consequências.** [Begin](../slime-mind.cs#L577) copia necessidades e contexto e aplica vários ganhos tabelados imediatamente, excetuando fome, sono, certos pedidos de afeto e saltos físicos. [FinishEffect e EffectAdjustment](../slime-mind.cs#L405) mantêm médias por ato e três contextos, contam interrupções à parte, usam até 80% de confiança e excluem fome e sono do ajuste. Parte do “alívio observado” reencontra a própria tabela somada à passagem do tempo. A aterrissagem física, as refeições e o descanso são melhores laboratórios para testar aprendizado independente.

[Value e Teach](../slime-mind.cs#L855) usam Q mais produto de pesos contextuais, erro de recompensa, normalização e saturação. Reward credita o último ato por até 60 s, com peso exponencial. É uma regressão incremental de retorno imediato que lembra um bandido contextual. Não há nessa atualização um alvo de Bellman para encadear o valor de chegar à casa, realizar o teste e lembrar amanhã. A reação a uma fala já tem uma proteção melhor em [ReactToSpeech](../slime-mind.cs#L1007), com ID, prazo e tipo de resposta.

### Lugares, casa e memória

- [Invoke-SlimeWill](../slime-mind.ps1#L184) transforma a escolha em execução. [Start-SlimeWill](../slime-context.ps1#L165) retorna quando há mente. Portanto os limiares de Get-SlimeWill são contingência sem mente. Set-SlimeWillPlan cria passos com validade de dois minutos. [SlimeRoutine.Plan e Land](../slime-routine.cs#L76) tratam destino, custo e ganho. ChooseFood e Eat tratam frutas. PickPlace usa 16 células de tela, distintas dos três destinos do refúgio.
- [Show-SlimeHome](../slime-home.ps1#L526) é chamado ao esconder o corpo em [slime.ps1](../slime.ps1#L1941). [Update-SlimeHome](../slime-home.ps1#L482) mantém a casa mesmo com cena invisível enquanto existe homeView. A cada 90 s escolhe lazer entre seis opções com peso exp(2,5 × gosto) e fator 0,2 para repetição. Get-SlimeHomePlan prioriza noite, alimentação, sono e trabalho, com outras regras para clima e lazer. Guardar colheita pode substituir o plano. [Update-SlimeWorkshop](../slime-workshop.ps1#L7) e [SlimeWorkshop.Tick](../slime-workshop.cs#L80) controlam trabalho, estoque, cozinha e laboratório.
- **Dois problemas verificáveis.** A atualização do gosto usa view.free anterior antes de testar o que realmente foi executado. A cama recebe sonolência atual, brincar recebe 1 por surpresa ou 0,2 sem ela. Além disso, quadros contam como tempo de trabalho e de brincadeira. Com 100 ou 250 ms por quadro, 60 quadros levam nominalmente 6 ou 15 s. A visibilidade pode determinar a quantidade de experiências por minuto. Isso é um efeito da implementação, sem justificativa cognitiva.
- [SlimeQuarto](../slime-quarto.cs#L44) combina frequências suavizadas do objeto, verbo e corpo com aparência e estado corporal. Aprende efeitos, generaliza e usa progresso de acertos em janela de 12, valência recente e 10% de sorteio uniforme, sem repetir imediatamente o par. A história de progresso agrega corpos diferentes, embora o preditor os distinga. As notas guardam objeto, verbo, palpite e resultado, sem corpo inicial. Há uma distinção importante entre saber prever e poder explicar em que condição se aprendeu.
- [SlimeGoals.Observe](../slime-goals.cs#L115) já cria estudos de sete dias para cinco perguntas sobre sono, curiosidade, esforço, fome e fadiga. Três perdas, piora sequencial ou refeições repetidas com alternativa melhor podem disparar comparação. Duas confirmações sustentam adoção, duas perdas posteriores podem revogá-la. Há veto e reversão. [SlimeStories](../slime-stories.cs#L7) mantém lista limitada a 24 entradas, consulta viagens e refeições por medidas e registra mudanças. [SlimeRefuge.LearnHabit](../slime-refuge.cs#L210) já extrai tradição de descanso de evidência repetida e distingue origem familiar. Generalizar esses mecanismos é mais promissor que instalar uma segunda memória concorrente.
- [SlimeMind.Save/Parse](../slime-mind.cs#L678) preservam valores e efeitos, inclusive gestos pelo nome. [SlimeMoments](../slime-senses.cs#L103) registra 64 bytes por amostra em arquivos diários, a cada dez segundos ou evento. Thin, após 180 dias, retém um em seis e os recompensados. Isso favorece episódios com sinal explícito e pode perder controles silenciosos. [slime-world.ps1](../slime-world.ps1#L23) contém homeTaste e quarto. [Banco](../cerebro/banco.py#L63) mantém outra camada local em SQLite. Não encontrei uma chave única da intenção até a consequência entre esses percursos.

### Instinto, imaginação e autoridade

1. [SlimeNet](../slime-instinct.cs#L6) é uma GRU local de 48 entradas, 64 unidades e 39 saídas. São 24.231 pesos pela fórmula do arquivo. Saídas 0–23 estimam recompensa de atos, 24 estima incômodo, 25–36 a situação seguinte e 37–38 saída ou retorno. Slots 12–23 são movimentos substituíveis. Os 14 gestos adicionais, incluindo casa e explorar, ficam além do alcance direto dessa regressão. A orientação pode influenciá-los indiretamente por competição.
2. [SlimeTrainer.Split, Run e Batch](../slime-trainer.cs#L32) separam sequências, exemplos recentes e antigos, retropropagam no tempo e combinam erro quadrático do ato observado, perda binária de reação e perdas de situação e transição com peso 0,5. A ausência de recompensa não vira zero nessa perda. [SlimeNight.Work](../slime-night.cs#L286) reserva os sete dias registrados mais recentes, invalida exemplos de movimentos trocados e compara candidato com original. Tick exige alimentação externa e 600 s ociosos. O trabalho é cancelável, em thread de prioridade inferior, com limite de dez minutos. CheckCandidate aceita empate ou melhora agregada e, após três perdas, tenta restaurar versão anterior. Adjust e AdjustHeads possibilitam ajuste curto das saídas com até oito momentos, sujeito a intervalo e orçamento próprios. Não confundir esse caminho com a validação noturna.
3. **Instalar e conceder influência são etapas distintas.** [SlimeGate.Head.Close](../slime-gate.cs#L14) soma perda antiga menos nova por cabeça. Sete dias com evidência favorável em sequência e pelo menos 30 exemplos ativam aquela cabeça. Três dias desfavoráveis desativam. Dias sem exemplos são neutros, empates com dados quebram a série. SlimeInstinct.Hint exige prontidão e autorização. Sem previsão, Rank usa Value. A cabeça de atos substitui uma parcela da utilidade. Situação e presença modulam expectativa, fala modula risco. [SlimeReview](../slime-review.cs#L31) acompanha uso e pode sinalizar estagnação após 42 dias registrados sem aplicação. Seu sinal earned indica aplicação, não benefício longitudinal comprovado.
4. [SlimeWorldModel](../slime-dream.cs#L7) reúne cinco regressões de 72 entradas, 70 unidades ocultas e 49 saídas. Combina estado e ato para prever estado seguinte e valor. Discordância entre modelos e erro posterior são diferentes. [CompareSequences](../slime-dream.cs#L165) testa dois passos distintos entre dois ou três candidatos, pondera o segundo por 0,6, desiste com discordância acima de 0,10 e exige vantagem superior a 0,05 para trocar o primeiro. A sugestão dura até dois segundos e depende da ordem ainda válida e da cabeça de atos. ValidateImagination compara erro futuro em dados reais. O conjunto não representa objetos, estoque e uma pergunta persistente no vetor de 48 posições.
5. [Update-SlimeCuriosity](../slime-brain.ps1#L271) usa Forecast e NoticeNovelty. A incerteza pode elevar curiosidade em no máximo 0,005 por chamada. Os estudos de retorno e salto que enviam dados ao Python têm requisitos adicionais. Uma soma global não preserva qual objeto reduziria aquela dúvida. A frequência de eventos também pode mudar o estímulo por minuto.

### Linguagem e funcionamento degradado

[Start-SlimeBrain e Send-Brain](../slime-brain.ps1#L11) iniciam Python e usam SlimeChannel. Sem canal, o envio retorna. O ciclo C#/PowerShell conserva corpo, necessidades, escolha, rotina, quarto, estudos corporais, gravação e instinto quando disponíveis. Não confundir “sem Python” com “sem mente”, nem “sem Ollama” com “sem Python”. Sem Python, projetos SQLite e conversa desse processo ficam indisponíveis. Sem Ollama, o código Python independente da geração ainda pode operar. Não validei uma queda real da interface.

[local.py](../cerebro/local.py#L14) define qwen3.5:4b, conversar e ConversaLocal. [espontaneo.pensar](../cerebro/espontaneo.py#L90) já influencia comportamento ao propor até quatro passos de um catálogo e uma propensão a falar. Para inteiro zero, o sorteio ainda permite **tentar** escrever em 1/8 dos casos. A frase pode ser filtrada depois. [Receive-SlimeImpulse](../slime-context.ps1#L420) rejeita respostas tardias ou em momento ocupado, filtra passos e atribui um plano. [Test-SlimeSpeech](../slime-mind.ps1#L69), MaySpeak e [Add-SlimeIntention](../slime-intentions.ps1#L3) têm funções distintas de entrega, risco e fila. [Get-SlimeWillingness](../slime-context.ps1#L296) já permite recusa por sono, fome e humor, com aumento de 0,35 por insistência recente.

[Projetos.propor e avancar](../cerebro/projetos.py#L14) admitem até três projetos próprios ativos nessa via, com prazo de 14 dias e busca de resposta na memória. [Curiosidade.observar](../cerebro/curiosidade.py#L40), [Experimentos](../cerebro/experimentos.py#L6) e [Capitulos](../cerebro/capitulos.py#L5) oferecem investigação e registro adicionais. A integração em [__main__.py](../cerebro/__main__.py#L104) não equivale a um gerenciador local de metas compartilhado com o quarto. A melhoria central é preservar autoria, prazo, evidência e direito de recusa no núcleo local.

**Relação com os planos.** [Pendências](pendencias.md), [ideias](ideias-vida-artificial.md) e [implementação anterior](implementacao-vida-artificial.md) já defendem autonomia local, evidência e continuidade. Trechos de estado histórico estão defasados diante da main. Preservaria a direção e anteciparia a auditoria temporal, a independência do relógio visual e o teste de remoção de memória. A exploração proposta aqui fica limitada ao simulador e aos sinais já autorizados.

## 4. O que aproveitar da pesquisa

Custos relativos são estimativas de integração no Slime. Nenhum desses trabalhos valida por si só a transferência ao mascote.

|Linha|Ideia aplicável|Limite e decisão|
|---|---|---|
|Memória episódica do Soar|Consultar o passado por pistas e restrições temporais. [Manual do Soar](https://soar.eecs.umich.edu/soar_manual/07_EpisodicMemory/)|Índices pequenos por objeto e contexto, custo médio. Importar a arquitetura completa duplicaria a mente.|
|ACT-R|Usar frequência e recência para competir pela recuperação. [Material da equipe ACT-R](https://act-r.psy.cmu.edu/wordpress/wp-content/themes/ACT-R/workshops/2001/talks/act-r2001.pdf)|Custo baixo para uma aproximação. Recuperar sempre o mesmo caso cria confirmação artificial.|
|Sistemas complementares|Separar registro rápido de integração lenta entre experiências. [McClelland, McNaughton e O’Reilly](https://pubmed.ncbi.nlm.nih.gov/7624455/)|Custo médio. A analogia não estabelece equivalência biológica.|
|Reforço homeostático|Usar mudança de distância do equilíbrio como parte do valor. [Keramati e Gutkin](https://elifesciences.org/articles/04811)|Baixo, Drive já é próximo. Isoladamente pode premiar criar o problema e depois resolvê-lo.|
|Árvores de comportamento|Compor execução reativa, falha e interrupção de passos. [Colledanchise e Ögren](https://arxiv.org/abs/1709.00084)|Baixo para condições e recuperação. Uma árvore de toda a vida congelaria prioridades.|
|Aprendizado hierárquico|Uma opção tem condição de início, política interna e término. [Sutton, Precup e Singh](https://ics.uci.edu/~dechter/courses/ics-295/winter-2018/papers/Sutton-Precup-Singh-AIJ99.pdf)|Médio para opções finitas. Descoberta neural irrestrita de habilidades custa muito e dificulta inspeção.|
|Robótica do desenvolvimento|Escolher nichos onde a previsão melhora com prática. [Playground Experiment](https://www.pyoudeyer.com/SS305OudeyerP-Y.pdf)|Baixo, estende Progress. Janelas pequenas e mudanças de contexto confundem progresso.|
|Novidade por erro de preditor|Separar bônus exploratório de recompensa externa. [Burda et al.](https://arxiv.org/abs/1810.12894)|Rede adicional tem custo e pode premiar detalhes irrelevantes. Primeiro comparar com contagens por chave.|
|Modelos do mundo|Aprender dinâmica e avaliar possibilidades internas. [Ha e Schmidhuber](https://arxiv.org/abs/1803.10122)|Já existe modelo curto. Planejar longamente nele amplifica erro. Usar regras de viabilidade para a casa.|
|Inferência ativa|Comparar resultados desejáveis e informação útil sob crenças incertas. [pymdp](https://arxiv.org/abs/2201.03904)|Usar a distinção conceitual. Inferência conjunta sobre corpo, objetos e pessoa teria alto custo de modelagem.|
|Aprendizado contínuo|Reapresentar pequena amostra antiga durante aprendizado novo. [Chaudhry et al.](https://arxiv.org/abs/1902.10486)|Médio, aproveitar Split. Dados removidos ou de movimentos substituídos jamais voltam.|
|Avaliação contrafactual|Combinar preditor e probabilidade de exposição para estimar políticas alternativas. [Dudík, Langford e Li](https://arxiv.org/abs/1103.4601)|Médio a alto. Sem cobertura e probabilidades válidas, declarar desconhecido.|
|Vida artificial corporificada|Testar conjuntamente corpo, ambiente e controle. [Karl Sims](https://www.karlsims.com/evolved-virtual-creatures.html)|Bom desenho experimental. Evolução populacional contínua seria cara e ameaçaria a identidade do indivíduo.|
|Agentes generativos|Experiências recuperadas podem apoiar reflexão e planos. [Park et al.](https://arxiv.org/abs/2304.03442)|Útil para síntese opcional. Texto plausível não serve de observação independente.|

## 5. Arquitetura proposta

Todos os nomes em português no diagrama designam **responsabilidades propostas**, sem afirmar que existam classes correspondentes. O núcleo C# decide. PowerShell/WPF coleta, executa e desenha. Python 3.11+ oferece serviços opcionais. Manter compatibilidade com Add-Type do Windows PowerShell 5.1, usando classes simples, arrays e formatos versionados.

```text
Permissões, foco, pausa e comandos ──► filtro de entrada e veto antes da execução
                │
Sensores + corpo + casa ─► percepção datada ─► interpretação + atenção
                                                   ▲         │
         episódios reais ─► crenças e hábitos ──────┘         ▼
         traços lentos + humor + necessidades ──► motivos e perguntas
                                                           │
                                projetos suspensos ──► escolha provisória
                                                           │
                             predição local ◄── alternativas viáveis + esperar
                                     │                     │
                              risco e confiança ──► compromisso de um passo
                                                           │
                        WPF / rotina / quarto ◄──── execução permitida
                                     │
                   resultado ou interrupção com ID ──► erro e atribuição
                                     │                         │
                              memória de episódio ◄──── aprendizado local
                                     │
                           consolidação e revisão ociosa
                                     └──► próxima oportunidade

   resumo permitido ─► Python / Qwen ─► proposta com origem e validade ─► filtro
```

### Contrato e ciclo completo

1. **Percepção.** Ao mudar uma situação relevante, fixar hora UTC, tempo ativo monotônico, origem, disponibilidade dos sensores, estado corporal, objeto e versão do ambiente. Desconhecido é diferente de ausente. Evitar uma linha por quadro.
2. **Interpretação.** Buscar no máximo três lembranças por pistas e uma evidência contrária quando existir. Distinguir perigo físico simulado, surpresa explicável pelo corpo, alteração externa e oportunidade social. Fadiga reduz o esforço aceitável. Frustração com alto controle favorece trocar estratégia, com baixo controle favorece esperar.
3. **Motivação.** Cada fonte oferece um resultado desejado, motivo, custo de adiamento e condição de término. Uma pergunta nasce quando uma diferença mensurável se repete e há comparação viável. Um interesse duradouro pode sobreviver ao fim daquela pergunta se houver outras perguntas úteis no mesmo domínio.
4. **Escolha.** Aplicar vetos primeiro. Preservar as urgências do corpo e gerar uma lista curta de alternativas, incluindo retomar, explorar, descansar ou encerrar. A primeira classificação usa estimativas baratas. Não sortear ações proibidas para depois descartá-las.
5. **Previsão.** Para as melhores opções, congelar previsões por resultado e horizonte, incerteza, política, alternativas, probabilidade real de seleção quando conhecida e lembranças utilizadas. Reclassificar uma vez. Para o quarto, usar a distribuição do quarto. A GRU não entende automaticamente o objeto.
6. **Ação.** Revalidar permissões e condições. Confirmar início real. A intenção descartada fica sem efeito no aprendizado de preferência. Persistir o próximo passo lógico e não coordenadas ou quadros intermediários.
7. **Resultado.** Encerrar exatamente uma vez com concluído, parcial, interrompido, inviável ou desconhecido. Associar o que ocorreu antes da interrupção. Separar medição imediata, resultado após 60 s e consequência na próxima oportunidade comparável. Suspensão censura horizontes que não foram vistos.
8. **Aprendizado.** Calcular erro por canal, atualizar a estimativa de resultado, a viabilidade e, se houver evidência, o valor da estratégia. Uma previsão contrafactual nunca ingressa como observação. Mudança de estratégia após fracasso deve ter custo e prazo.
9. **Memória.** Conservar os episódios que distinguem hipóteses ou mudaram uma decisão. Consolidar padrões recorrentes com amostras, dispersão, exceções e origem. Na próxima escolha registrar também o vencedor sem a lembrança, sem executar essa alternativa. Assim é possível auditar o efeito da memória.

### Um cálculo possível

Usar o Rank atual como controle. Nos primeiros ensaios aplicar apenas ao lazer doméstico uma função com canais normalizados por oportunidade, sem somar novamente ganhos já presentes no Rank.

```text
valor = alívio sustentado + avanço verificável + informação esperada
      + valor social contextual + continuidade limitada
      − esforço − risco de dano − saturação − custo de perder outra oportunidade

alívio sustentado = desconforto previsto se esperar − desconforto após a ação
progresso = perda média antiga − perda média recente em casos comparáveis
```

O contrafactual de espera é uma estimativa com incerteza. Usar o simulador corporal ou pausas equivalentes para estimá-lo. A função de desconforto pode começar como soma de W[k] × X[k]². Não compensar uma violação de permissão ou privação grave com curiosidade. Conservar os canais separados até a decisão. Ganho de projeto exige uma transição de evidência, não apenas tempo gasto.

**Exemplo numérico hipotético.** Em escala comum, um gesto alivia 0,18 agora e só 0,02 em um minuto, custa 0,03 e tem saturação 0,04. Com pesos ¼ e ¾ para os dois horizontes, vale −0,01. Uma comparação no quarto alivia 0,04 nos dois, acrescenta 0,12 de informação e custa 0,06, valendo 0,10. Esperar vale zero em relação à própria referência. Depois de aprender, a informação cai para 0,01 e o teste vale −0,01. Esperar vence. Esses pesos servem para demonstrar a decisão, não para fixar a personalidade.

**Escalas.** Segundos para corpo e atenção, minutos para tentativa e saciedade, dias para projetos, semanas para hábitos e meses para identidade. Reavaliar projetos em mudança de contexto, fim de ação ou prazo, jamais no laço de desenho. No máximo um projeto em execução e dois suspensos no piloto. A cada reinício reconciliar o último evento concluído com o projeto. Uma refeição já consumida não pode ser repetida para reconstruir o histórico.

## 6. Dezoito oportunidades priorizadas

Os pontos de integração citados existem. Os novos registros, cálculos e protocolos descritos são propostas. P, M e G indicam esforço pequeno (um componente), médio (integração com persistência ou duas camadas) e grande (mudança transversal e validação longitudinal). Custos são de ordem de grandeza, não medições. A ordem representa dependências e valor de informação.

### 01 · Aprender a partir do instante correto — implementação, G

**Problema.** O último evento da janela pode substituir o ato e revelar seu resultado. **Mudança visível esperada.** O Slime evita antecipar carinho com base em sinais que só aparecem depois dele.

**Implementação.** Em slime-mind.cs, Begin e Reward, associar um identificador crescente por sessão e copiar a entrada anterior ao ato, com idade da previsão usada. Em slime-mind.ps1, Write-SlimeMoment, e slime-senses.cs, SlimeMoment e SlimeMoments, manter a série temporal legada e um registro complementar de decisões e resultados. Em slime-trainer.cs, Batch.Loss e Evaluate, aplicar o alvo no índice da decisão. Reproduzir a mesma sequência recorrente no treino e na inferência, inclusive resets. Revisar também SlimeNet.AdjustHeads em slime-night.cs e o alinhamento de Train em slime-dream.cs.

**Custo e risco.** Uma cópia de 48 valores por decisão, fila limitada e gravação em lote. Não deslocar cegamente um índice quando os intervalos variam. Treinar a cabeça nova em paralelo, sem usar atos antigos ambíguos como rótulos limpos. Teste de invariância ao trocar somente o prêmio futuro.

### 02 · Pagar pelo que foi feito na casa — implementação, M

**Problema.** free pode dizer brincar enquanto what diz dormir. **Efeito.** Dormir por necessidade deixa de fortalecer ou punir brinquedos nunca alcançados.

**Implementação.** Em slime-home.ps1, Update-SlimeHome, Get-SlimeHomePlan, Get-SlimeHomeRelief e Step-SlimeHomeTaste, abrir a tentativa na chegada ao local. Acumular tempo efetivo e resultados por atividade. Fechar ao mudar de plano, sair da casa ou atingir o horizonte. Para cama usar recuperação, para bancada progresso real e para computador diferenciar indisponibilidade de busca improdutiva. Ligar a SlimeWorkshop.Tick em slime-workshop.cs e Step-SlimeQuarto em slime-quarto.ps1.

**Custo e risco.** O(1) por transição. Separar a preferência pela atividade da vantagem de uma obrigação. Forçar 90 s de trabalho sobre lazer pré-selecionado e exigir gosto inalterado.

### 03 · Retirar o relógio cognitivo da animação — implementação, M

**Problema.** Contadores play, eating e worked dependem da frequência do timer. **Efeito.** O mesmo Slime tem oportunidades equivalentes com a aba aberta ou fechada enquanto está em casa.

**Implementação.** Separar tempo ativo e quadro visual em slime-home.ps1, New-SlimeHome e Update-SlimeHome, slime-quarto.ps1, Step-SlimeQuarto, e slime-workshop.ps1, Update-SlimeWorkshop. Converter marcos em tempo lógico, com evento único de aplicação. Comparar por semente injetável no teste. Descartar dívida de simulação após suspensão.

**Custo e risco.** O(1). Evitar dezenas de refeições atrasadas e preservar movimento reduzido. Validar 100 ms, 250 ms e atrasos irregulares com o mesmo relógio lógico.

### 04 · Distinguir bem-estar de alívio instantâneo — arquitetura, M

**Problema.** Begin aplica ganhos tabelados. FinishEffect pode reaprender a tabela, e Reward premia o ato mais recente. **Efeito.** Uma distração perde prioridade se o tédio retorna imediatamente ou se cobra fadiga depois.

**Implementação.** Em slime-mind.cs, Drive, Begin, FinishEffect, EffectAdjustment e RestFraction, registrar o efeito esperado pela física e o residual observado. Em slime-routine.cs, Land e Eat, e slime-refuge.cs, Finish, medir recuperação por tempo e saldo posterior. Comparar com espera de mesma condição inicial. Conservar resultado social, necessidade, informação e progresso em campos distintos. Testar primeiro onde o resultado depende do ambiente.

**Custo e risco.** O(7) por horizonte. Censurar o retorno se uma segunda ação dominante interferiu. O agente pode maximizar diferenças criando desconforto, por isso medir também a área absoluta de privação.

### 05 · Dar crédito a uma estratégia e interpretar interrupções — arquitetura, M

**Problema.** Uma interrupção por reunião e uma queda por rota ruim podem produzir a mesma penalidade. Um carinho próximo de um ato pode ser coincidência. **Efeito.** O Slime adia uma rota em reunião e troca de rota após falhas próprias.

**Implementação.** Em slime-mind.ps1, Send-SlimeState e Send-SlimeEvent, slime-mind.cs, Event, Reward, Teach e FinishEffect, e slime-routine.cs, Cancel e Land, classificar causa observada e registrar desconhecida quando ambígua. Atualizar separadamente chance de completar e qualidade condicional à conclusão. Propagar parte do retorno apenas aos passos necessários do mesmo projeto, com desconto pela duração e orçamento total de crédito. Usar o padrão de SpeechId para vínculos explícitos.

**Custo e risco.** Rastro de até três passos no piloto. Evitar pagar o mesmo carinho à fala, ao salto e ao projeto integralmente. Um passo concluído antes de interrupção externa pode manter evidência parcial.

### 06 · Curiosidade pelo que ainda se pode aprender — arquitetura, M

**Problema.** Progresso binário oscila e a casa recompensa surpresa. **Efeito.** O Slime volta ao gelo quando uma condição muda e se afasta de uma caixa que só produz ruído.

**Implementação.** Em slime-quarto.cs, Score, Predict, Progress, Choose e Do, registrar probabilidades anteriores ao teste e perda quadrática multiclasse. Separar par e corpo, recuando à média do par com poucos dados. Estimar novidade por 1/√(1+n), progresso comparável e incerteza redutível por divergência entre contagens específicas e gerais validada fora da amostra. Reduzir interesse após erro persistentemente alto sem progresso. Reservar sondagens raras após alteração do ambiente. Em slime-quarto.ps1 e slime-home.ps1 desvincular LastDiscovery, XP e gosto de um único acerto.

**Custo e risco.** Hoje 40 pares e oito resultados, cálculo apenas na escolha. A incerteza de amostra pequena pode parecer impossibilidade. Não abandonar definitivamente um fenômeno raro. Testar contra caixa, objeto constante e objeto cujo efeito muda.

### 07 · Descobrir perguntas por contraste — arquitetura, M

**Problema.** As cinco questões de SlimeGoals são úteis, mas o quarto não cria estudos análogos a partir de exceções. **Efeito.** Depois de ter dois resultados diferentes ao tocar o mesmo objeto, o Slime investiga o que mudou.

**Implementação.** Em slime-quarto.cs, Features, Own, Do e Notes, guardar corpo anterior, versão, palpite e resultado. Em slime-goals.cs, Observe e Advance, reaproveitar o ciclo de estudo em uma coleção separada das cinco posições de Need. Gerar hipótese quando o mesmo par divergir entre contextos. Comparar o preditor simples com um que distingue **uma** condição. Priorizar diferenças repetíveis, úteis e baratas. Testar primeiro em dados reservados e só depois buscar um contraste seguro.

**Custo e risco.** Inspecionar os últimos 32 casos do par. Poucos dados e muitos atributos geram coincidências. Limitar hipóteses simultâneas, incluir casos contrários e retirar confiança quando falhar a replicação. O mundo continua definido pelo simulador. O que emerge é a relação descoberta.

### 08 · Projetos próprios retomáveis — arquitetura, G

**Problema.** Estudos locais, projetos em SQLite e planos curtos têm prazos e representações independentes. **Efeito.** Amanhã, ao surgir uma oportunidade, o Slime volta à questão de ontem sem repetir uma etapa já resolvida.

**Implementação.** Integrar slime-goals.cs, SlimeGoals.Save, Load, Change e Advance, slime-stories.cs, SlimeStories.Add, slime-world.ps1 e cerebro/projetos.py, Projetos.avancar. Propor registro local com ID, origem, pergunta estruturada, evidência favorável e contrária, próximo teste, pré-condição, custo máximo, prazo, revisão, estado e condição de abandono. Python recebe referência opcional e devolve sugestões, sem cópia autoritativa. Curto prazo é obter uma observação, médio é resolver a pergunta, longo é manter competência ou interesse enquanto houver progresso.

**Custo e risco.** Três registros ativos ou suspensos. Medir tanto prazo civil quanto oportunidades elegíveis. Ausência do usuário não cria dívida. Veto é terminal até nova autorização. Reinício entre execução e gravação não pode duplicar o efeito.

### 09 · Planejar com opções e replanejar só o necessário — arquitetura, G

**Problema.** A imaginação curta exclui diretamente os gestos de casa. Em outro caminho, Receive-SlimeImpulse pode atribuir novo plano. **Efeito.** O Slime continua o projeto depois de comer ou muda o próximo teste se perdeu a condição corporal necessária.

**Implementação.** Em slime-mind.cs, Rank, Choose e PrepareSequence, oferecer bônus limitado à primeira ação viável de um projeto. Em slime-context.ps1, Set-SlimeWillPlan, Step-SlimePlan e Receive-SlimeImpulse, preservar o dono do plano. Em slime-home.ps1, Get-SlimeHomePlan e Select-SlimeHomeActivity, considerar a pergunta apenas no lazer elegível. Cada opção define início, passo, condição de sucesso, prazo e saída segura. Para a casa usar um modelo discreto pequeno de recursos e condições. Manter SlimeWorldModel.CompareSequences no domínio conhecido.

**Custo e risco.** Até três opções e dois passos no piloto, sem busca por quadro. Falha repetida invalida o próximo passo. Necessidades graves interrompem sem multa. Registrar quando uma sugestão do modelo perder a disputa.

### 10 · Memória associativa com contraditório — arquitetura, M

**Problema.** SlimeStories.Find e PreviousTrips recuperam evidência especializada. As notas do quarto e a história do refúgio não compartilham pistas. **Efeito.** Uma lembrança de frustração pode mudar a abordagem e uma exceção pode evitar aversão generalizada.

**Implementação.** Em slime-stories.cs, Observe, Find, Change e Recall, slime-refuge.cs, Recall e PreviousRests, e slime-quarto.cs, Notes, criar índice por objeto, lugar, agente local, estado e finalidade. Ordenar por correspondência, recência, importância emocional limitada e utilidade demonstrada. Recuperar um contraexemplo. Identificar evento observado, informação herdada, inferência e simulação. Pontuar a escolha com e sem recuperação.

**Custo e risco.** Índice limitado com até 32 candidatos e três recordações principais. Recordar não conta como nova prova. Evitar duplicar o mesmo retorno na média e no bônus de lembrança, usando memória apenas para corrigir a estimativa contextual.

### 11 · Identidade de longo prazo e esquecimento seletivo — arquitetura, G

**Problema.** Retenção por ordem e redução periódica podem apagar raridades ou privilegiar prêmios. **Efeito.** O Slime conserva a origem de uma preferência por meses e ainda a revisa quando o ambiente muda.

**Implementação.** Em slime-senses.cs, SlimeMoments.Thin, slime-stories.cs, Save, Load e Forget, slime-night.cs, Work, cerebro/capitulos.py, Capitulos.atualizar, e slime-soul.cs, SlimeSoul.Export e Prepare, separar episódio recente, regularidade semântica e marco autobiográfico. Consolidar após evidência repetida em dias distintos. Reter primeiro caso, mudança, exceção e amostra neutra. Uma revisão pode criar um resumo “antes/agora” com referências. Desvalorizar com tempo e mudança de ambiente. Expurgo explícito remove índices, resumos, projetos e exemplos dependentes, respeitando também cópias restauráveis.

**Custo e risco.** Piloto de 512 episódios resumidos por indivíduo, 64 marcos e agregados limitados, fora do laço visual. Evitar recordações inventadas após apagar a fonte e esquecer experiências raras de segurança. Manter veto administrativo separado da memória.

### 12 · Temperamento que muda decisões sob incerteza — arquitetura, M

**Problema.** Afinidades nominais e efeitos diretos de eventos deixam pouco espaço para distinguir risco, controle e persistência. **Efeito.** Dois Slimes inicialmente idênticos passam a reagir de forma diferente ao mesmo obstáculo, conforme o que antes conseguiram resolver.

**Implementação.** Em slime-mind.cs, CharacterDay, DriftTrait, Grow, Feel, Rank e Liking, preservar o temperamento como referência. Atualizar lentamente a confiança em superar obstáculos **por domínio**, comparando tentativas persistentes com mudança de abordagem. Usar esse histórico para modular desconto de risco, perseverança e exploração. Frustração resulta de erro negativo recorrente em uma meta valorizada. Se há alternativa controlável, tentar outra via. Sem controle, pausar. Um evento isolado não reescreve a identidade.

**Custo e risco.** Médias regularizadas por domínio. Conservar limites mensais e evitar reforçar timidez por falta de exposição. Ensaiar troca de histórias com mesma semente e escolhas equivalentes antes da intervenção.

### 13 · Hábitos, saturação e interesses recorrentes — arquitetura, M

**Problema.** Limite de repetição por ato e penalidade por última atividade não detectam ciclos A–B–A–B nem distinguem prática útil de compulsão. **Efeito.** Um interesse ocupa vários dias, esfria ao perder rendimento e reaparece quando algo muda.

**Implementação.** Em slime-mind.cs, Rank e RestFraction, slime-home.ps1, Select-SlimeHomeActivity, e slime-refuge.cs, LearnHabit e UpdateHabit, aprender pares pista → sequência curta com ganho líquido acima da alternativa em dias distintos. Separar familiaridade do interesse. A primeira barateia iniciar um hábito, o segundo precisa de progresso ou satisfação durável. Aplicar saciedade por família de resultados e recuperar gradualmente após pausa. Desvalorizar o resultado no teste para verificar se o hábito se extingue.

**Custo e risco.** Contadores limitados de pares e trincas. Não penalizar comer ou descansar quando essenciais. Uma pequena obsessão aceitável aumenta retornos voluntários, sem deslocar necessidades ou ultrapassar orçamento.

### 14 · Atenção e detecção de mudanças — arquitetura, M

**Problema.** Rotinas de meia hora e sinais de novidade misturam mudança persistente, dia atípico e sensor ausente. **Efeito.** O Slime revê a expectativa de encontro após mudança de turno e espera evidência antes de alterar um hábito.

**Implementação.** Em slime-mind.cs, Sense, Usual e NoticeNovelty, slime-senses.cs, State, slime-brain.ps1, Update-SlimeCuriosity, e cerebro/curiosidade.py, Curiosidade.observar, comparar médias rápida e lenta do erro por faixa elegível. Exigir persistência em dias independentes, suspender inferências se o sinal faltar e abrir novo contexto provisório. Atender primeiro a um evento que possa mudar uma decisão. Preservar a rotina antiga para reversão.

**Custo e risco.** Duas médias e suporte por faixa. Fim de semana, horário de verão e aplicativo escondido são controles necessários. Não deduzir motivos privados para ausências nem ampliar coleta.

### 15 · Vínculo, recusa e silêncio deliberado — arquitetura, M

**Problema.** Talk agrega reações, insistência aumenta aceitação e valor zero em pensar ainda permite tentativa. **Efeito.** O Slime procura companhia por gesto habitual, pode recusar brincadeira e não precisa narrar tudo.

**Implementação.** Em slime-mind.cs, MaySpeak, DeliveredSpeech e ReactToSpeech, slime-context.ps1, Get-SlimeWillingness, Invoke-SlimeSuggestion e Receive-SlimeImpulse, slime-mind.ps1, Test-SlimeSpeech, e cerebro/espontaneo.py, pensar, estimar receptividade por modalidade, contexto e parceria local consentida. Sem resposta é desconhecido. Priorizar gesto discreto e limitar tentativas por janela. Comparar interrupção do projeto com valor da brincadeira. Exigir assunto novo e útil antes de consultar Qwen. Zero veta fala espontânea. Foco, silêncio e controles do programa nunca entram nessa negociação.

**Custo e risco.** Tabela pequena, menos chamadas potenciais. Não premiar insistência, maximizar atenção, produzir culpa ou confundir pouca interação com abandono. Na falta de companhia, autorregulação e atividades individuais continuam disponíveis.

### 16 · Tradições entre indivíduos com proveniência — hipótese exploratória, G

**Problema.** Já há tradição de sono e refeições familiares, com regras específicas. Compartilhar um resultado não prova que os dois aprenderam uma preferência. **Efeito.** Um costume pode sobreviver à separação, ser recusado pelo outro e desaparecer quando deixa de funcionar.

**Implementação.** Em slime-refuge.cs, SplitFamily, TickTwin, LearnHabit, UpdateHabit e JoinFamily, slime-routine.cs, FamilyMeal e MergeMeals, slime-twin.ps1, Update-Twin, e slime-mind.cs, Split e Join, registrar propostas, respostas e resultados por participante e geração. Observação alheia dá prioridade a testar, nunca crédito de experiência própria. Promover tradição após adesão repetida e benefício de ambos, com saída unilateral. Começar por refeições ou repouso já representados.

**Custo e risco.** Um registro limitado por dupla e ocasião. Se o segundo agente não tiver escolha independente naquele domínio, chamar o efeito de transmissão familiar. Comparar com dois indivíduos sob a mesma agenda, sem troca.

### 17 · Reflexão e experimentação causal local — arquitetura, G

**Problema.** Uma sequência pior pode ser regressão à média, mudança do corpo ou contexto. **Efeito.** O Slime percebe que uma estratégia falha só quando cansado e testa uma alternativa comparável.

**Implementação.** Em slime-review.cs, SlimeReview.Observe e Markdown, slime-goals.cs, Observe, slime-routine.cs, Plan, slime-night.cs, Work, e cerebro/experimentos.py, Experimentos.registrar e concluir, rever erros por situação, ciclos sem progresso e metas frequentemente abortadas. Produzir no máximo uma pergunta nova por revisão. Alternar A/B e B/A entre opções virtuais equivalentes e seguras. Registrar probabilidade e contexto. Reservar oportunidades futuras para confirmação. Não experimentar sobre a atenção humana. Resultados de observação geram hipóteses.

**Custo e risco.** Lote ocioso sobre resumos. Exigir efeito mínimo e replicação. Uma alternativa não executada não é fato. Se só uma opção foi permitida, não há contraste causal. Qwen pode explicar a pergunta com IDs de evidência, sem validar a resposta.

### 18 · Medir a influência real da rede e da política — implementação e avaliação, G

**Problema.** Ganho agregado de previsão pode coexistir com nenhum uso da cabeça de atos. O ensaio atual mantém a política antiga no comando. **Efeito.** A rede influencia situações em que de fato melhora a vida, com retorno ao mecanismo anterior nas demais.

**Implementação.** Em slime-gate.cs, SlimeGate.Score, Head.Close e SlimeInstinct.Hint, slime-review.cs, Record, slime-night.cs, CheckCandidate, tests/SlimeLives.cs, Slot e Run, comparar por cabeça, contexto, cobertura e resultado comportamental. Registrar previsão disponível, aplicada e decisiva separadamente. Avaliar política candidata em cópias independentes do mesmo mundo, com agenda externa pareada. Preservar a trava atual até evidência superior. Testar margem mínima de ganho e recuo por deriva em sombra.

**Custo e risco.** Contadores baratos em produção. Simulações duplicadas ficam fora do aplicativo. Amostras raras geram falsa confiança. Não liberar uma cabeça por ganho de outra nem desligar uma capacidade útil por falta de dados sem distinguir inatividade de derrota.

## 7. Dez comportamentos que distinguem a proposta do sistema atual

São previsões de projeto, não relatos de comportamentos observados. Cada caso inclui uma forma de refutação.

1. **Voltar ao gelo por vários dias.** No primeiro dia, lamber gelo com corpo seco produz frio. Após um evento que o deixou quente, o mesmo ato produz umidade, regra existente em Do. O preditor simples erra e o condicionado ao corpo passa a explicar mais. A pergunta persiste com a condição faltante. No segundo dia a fome interrompe a ida à mesa. No terceiro, se estiver quente por uma causa independente e puder alcançar o objeto antes de o estado expirar, testa de novo. Não provoca queimadura para criar o contexto. Se a diferença se confirmar fora da amostra, encerra o estudo. Apagar a pergunta deve reduzir o retorno especificamente informativo, mantendo a habilidade de prever.
2. **Inventar um hábito.** Depois de vários períodos de exploração custosa, alongar-se antes de outra saída coincide com menor fadiga posterior. O sistema compara episódios com igual fadiga e tempo livre, incluindo repouso de mesma duração. Se houver vantagem repetível, a pista “voltei cansado” favorece alongar. Se esperar for equivalente, a sequência não merece promoção. Mudar o custo e observar extinção testa se o hábito continua sensível ao resultado.
3. **Enjoar sem proibir repetição.** O vaga-lume ainda brilha quando apertado. O acerto já era quase certo e o tédio volta em um minuto. A estimativa de avanço cai e a saturação cobre também empurrar para obter o mesmo brilho. Uma nova hipótese sobre cola pode vencer. Se nenhuma opção superar espera, descansa. Reintroduzir uma condição realmente nova deve recuperar interesse mais que simplesmente reiniciar o aplicativo.
4. **Rever uma frustração.** Dois saltos incompletos por digitação ensinam indisponibilidade momentânea. Um percurso concluído, caro e pouco informativo ensina custo da rota. Na próxima janela livre, o primeiro caso permite nova tentativa, o segundo favorece um destino próximo. Inverter apenas as causas nos registros deve inverter a estratégia, preservando o humor inicial.
5. **Preferir um canto.** Após repousos com pressões iniciais parecidas, um local recupera mais por minuto. SlimeRefuge conserva o resultado e a configuração de luz. A lembrança compete com custo de chegar e com uma alternativa. Mover a iluminação testa se a preferência acompanha o lugar ou a condição. Se o efeito desaparecer, o sistema reabre o estudo e não apaga toda a biografia do lugar.
6. **Procurar companhia.** Havia encontros breves bem recebidos em uma faixa horária. Algumas oportunidades observáveis passaram sem encontro. Ao detectar retorno autorizado, a memória favorece aceno sobre fala. Se houver foco, a oportunidade é adiada. Sem resposta, nenhuma punição pessoal e nenhum segundo pedido naquela janela. Uma ausência enquanto escondido não alimenta saudade.
7. **Preferir o próprio projeto.** Surge convite opcional quando falta uma observação e a condição do corpo dura poucos atos. O custo de abandonar o teste supera o valor esperado da brincadeira. O Slime desvia o olhar, termina ou perde a oportunidade e depois reavalia. Repetir o convite com o estudo concluído deve aumentar aceitação. Fechar, silenciar e revogar acesso têm efeito imediato em ambos os casos.
8. **Perceber uma rotina diferente.** O turno muda. A previsão antiga começa a errar em dias com sensores disponíveis. A média rápida se distancia da lenta, o sistema reduz confiança e observa passivamente a nova faixa. O retorno de um padrão antigo pode reativá-lo. Um feriado isolado ou uma semana com sensor desligado não deve gerar a mesma conclusão. O Slime não inventa o motivo da mudança.
9. **Criar uma tradição familiar.** Os dois têm uma ocasião de refeição compartilhada. O primeiro propõe uma fruta associada a boa recuperação. O segundo testa em condição apropriada e registra a própria saciedade. Se ambos voltarem a escolher a combinação quando há alternativas, surge um costume daquela dupla. Separar os dois preserva evidência individual. Trocar a dupla deve reduzir a preferência social específica. Se ela persistir igualmente em todos, a explicação mais simples é gosto pela fruta.
10. **Escolher silêncio.** O contexto permitiria falar, há orçamento e baixo risco, mas a única lembrança recuperada já foi compartilhada e nenhuma mudança merece relato. A utilidade de dizer algo fica abaixo de esperar. O ciclo encerra sem chamada ao modelo. Registrar “sem assunto novo” separadamente de “bloqueado”, “modelo indisponível” e “falha de entrega”. Inserir uma descoberta relevante em uma cópia idêntica testa sensibilidade, sem obrigar a fala.

## 8. Plano técnico reversível

Os arquivos citados são os alvos principais por fase. As subseções numeradas acima detalham seus métodos. Cada estrutura nova fica desligável. A versão anterior continua podendo ler seus próprios arquivos. Os limiares abaixo são metas iniciais de engenharia a registrar antes de comparar versões.

|Fase e dependência|Objetivo, estruturas novas e mudanças|Testes e critério de saída|Reversão|
|---|---|---|---|
|0 · antes de mudar escolhas|Reproduzir a linha de base e instrumentar em sombra. tests/SlimeLives.cs e SlimeEffects.cs recebem relógio e sementes independentes. slime-review.cs agrega motivos, oportunidades e decisões alteradas.|Repetir os ensaios deste documento. Em 10 mil decisões, ligar a telemetria não muda nenhuma escolha para mesma semente e relógio. Medir custo com e sem registro.|Desativar coleta. Não consumir aleatoriedade da política.|
|1 · depende de 0, itens 01–03|Criar registros de decisão e desfecho, tempo ativo e confirmação de execução em slime-mind.cs/.ps1, slime-senses.cs, slime-trainer.cs, slime-night.cs, slime-dream.cs, slime-home.ps1, slime-quarto.ps1 e slime-workshop.ps1. Preservar formato v1.|Estender Test-Train, Test-Home, Test-Quarto e Test-Senses. Zero rótulos anteriores à decisão, zero gosto por lazer não executado e zero efeitos duplicados. Mesmos eventos lógicos sob relógios equivalentes. A entrada prévia independe da recompensa futura.|Ignorar arquivo complementar. Restaurar pesos anteriores e reavaliar a cabeça afetada. Não misturar exemplos incompatíveis.|
|2 · depende de 1, itens 04–06|Introduzir canais de retorno, censura, causa e estimativa de progresso em slime-mind.cs, slime-routine.cs, slime-refuge.cs, slime-quarto.cs e slime-home.ps1. Manter fórmula antiga em comparação.|Test-Effects, Test-Quarto e Test-Impact. Reduzir ao menos 50% das falsas confirmações em controle aleatório sem reduzir mais de 5 pontos percentuais a identificação de regras reais. Não piorar tempo crítico além da margem global.|Desligar cada canal de influência separadamente e continuar registrando resultados.|
|3 · depende de 2, itens 07–10|Piloto de uma pergunta do quarto, índice de episódios e opção retomável. Estender slime-goals.cs, slime-stories.cs, slime-quarto.cs, slime-context.ps1, slime-mind.cs, slime-home.ps1 e slime-world.ps1. Nenhuma dependência de Python.|Test-Home, Test-Quarto, Test-Mind e Test-Refuge, mais reinícios entre etapas. Retomar ≥80% das perguntas ainda úteis nas três próximas oportunidades elegíveis. Nenhum veto desrespeitado e nenhuma reaplicação de observação.|Desativar bônus de projeto, preservar registros para inspeção e restaurar sorteio doméstico.|
|4 · depende de 3, itens 11–14|Consolidar episódios, crenças, hábitos e contextos com proveniência em slime-stories.cs, slime-mind.cs, slime-refuge.cs, slime-senses.cs, slime-night.cs, slime-soul.cs e integração opcional de cerebro/capitulos.py.|Test-Soul, Test-Night, Test-Refuge e simulações de 180/365 dias. Zero referência ativa a dado apagado. Identificar a melhor alternativa em ≥80% dos cenários identificáveis. Reverter preferência após inversão em até dez oportunidades na mediana.|Desligar recuperação nova. Reconstruir índices só de fontes ainda autorizadas. Não restaurar conteúdo que o usuário apagou.|
|5 · depende de 3 e 4, itens 15–16|Introduzir histórico por modalidade, motivo de silêncio e evidência por indivíduo em slime-context.ps1, slime-mind.ps1/.cs, slime-twin.ps1, slime-routine.cs, slime-refuge.cs, slime-intentions.ps1 e cerebro/espontaneo.py.|Test-Context, Test-Lineage, Test-Brain e tests/cerebro/test_espontaneo.py. Zero chamadas espontâneas em cenários sem conteúdo elegível. Zero insistência após veto. Tradição deve superar controle sem comunicação e admitir dissolução.|Retirar influência social nova e conservar controles explícitos. Manter identidades separadas.|
|6 · usa dados de 1–5, itens 17–18|Revisão periódica e avaliação por tarefa em slime-review.cs, slime-gate.cs, slime-night.cs, slime-trainer.cs, tests/SlimeLives.cs e, opcionalmente, cerebro/experimentos.py. Acrescentar comparador de políticas e registro de hipóteses.|Test-Gate, Test-Review, Test-Dream, Test-Lives e Test-Night. Benefício comportamental pareado com intervalo de 95% acima de zero no alvo primário, respeitando limites de segurança, desempenho e privação. Sem evidência, manter em sombra.|Desativar revisão ativa, restaurar modelo validado e retornar à trava original. Não cancelar escolhas do usuário.|

### Persistência, privacidade e recursos

- **Dono único.** C# é dono da decisão física e do projeto corporal. Python guarda seu conhecimento textual opcional. Trocar IDs opacos, resumo mínimo, versão e validade. Tratar mensagens atrasadas ou repetidas como eventos já conhecidos. Não exigir transação distribuída.
- **Arquivos.** Um registro complementar local versionado por indivíduo, mais fotografia compacta com último ID aplicado. Gravar temporário, validar e trocar atomicamente, seguindo a ideia de SlimeNight.WriteAtomic. Ensaio de falha antes e depois da troca, truncamento, volta de relógio e importação antiga. Campos desconhecidos não autorizam ação. Não reutilizar IDs de movimentos trocados.
- **Esquecimento.** Diferenciar expiração de dados, esquecimento cognitivo e solicitação de eliminação. Na última, invalidar exemplos e derivados, bloquear reimportação automática e reavaliar modelos treinados com dados afetados. Apagar um índice não remove informação já incorporada em pesos. Se não for possível garantir separação, invalidar e retreinar a partir do conjunto permitido.
- **Privacidade.** Sem texto de janela, teclas, áudio ou nomes pessoais no novo registro. Guardar categorias e disponibilidade com consentimento. Sem reconhecimento biométrico ou inferência de identidade entre contas. Tratar conteúdo externo e sugestões do Qwen como dados. Nenhum projeto amplia permissão, aciona rede externa ou executa código por vontade própria. Revalidar ao executar e ao emitir. Manter Portao.decidir em cerebro/portao.py para os caminhos que o utilizam.
- **Processamento.** Nada de SQLite, treinamento ou consultas a Ollama por quadro. Prealocar buffers pequenos, limitar a fila e descartar diagnósticos opcionais antes de comprometer resultados essenciais. Se houver pressão, adiar consolidação. Preservar ociosidade, alimentação externa, cancelamento e prioridade baixa do SlimeNight. Uma tarefa de 45 ms, mesmo limitada, pode atravessar vários quadros. Medir o ajuste curto no despachante antes de ampliá-lo.
- **Orçamento proposto.** p95 adicional ≤1 ms por decisão no thread visual, p99 de quadro sem piora superior a 5%, ≤8 MiB extras de memória residente do núcleo após aquecimento e teto inicial de 16 MiB de dados novos compactados por indivíduo. Medir CPU contra o limite de 14,7% de um núcleo indicado em [pendências](pendencias.md), com gasto do Ollama separado e também total. Um momento legado de 64 bytes a cada dez segundos já equivale a 552.960 bytes/dia se ligado 24 h, antes dos eventos. Evitar duplicar toda essa série. Nenhum orçamento foi demonstrado nesta investigação.

## 9. Como tentar provar que a proposta está errada

### Desenho de simulação

1. Congelar a main e reproduzir Test-Lives e Test-Effects. Adicionar um simulador de integração que percorra o caminho real de montagem da amostra, transições de casa, sono, quarto, entregas e falhas. Manter os testes atuais rápidos. Separar relógio simulado de hora local e do desenho WPF.
2. Usar no piloto 30 trios de sementes por cenário, com geradores independentes para indivíduo, ambiente e política. Emparelhar mundo e eventos exógenos por horário, inclusive quando uma política consome mais sorteios. Para respostas dependentes de ação, usar a mesma função de resposta e ruído associado à oportunidade. Não impor carinho artificial idêntico quando um Slime sequer acenou.
3. Comparar A atual, B apenas correções temporais, C adiciona curiosidade calibrada, D adiciona memória e projeto, E adiciona hábitos e reflexão. Remover um componente por vez a partir de E. Incluir controle com memórias embaralhadas entre contextos e outro com projeto salvo, mas sem influência. Congelar o critério antes do conjunto final.
4. Rodar 30 dias para regressão, 60 para mudança e reversão, 180 para retenção e 365 em subconjunto para saturação, corrupção e identidade. Usar simulação por eventos para períodos longos, validando equivalência em trechos de tempo fino. Treino integral só em subconjunto previamente escolhido. Reservar um cenário e sementes inéditas para decisão final.
5. Cenários mínimos incluem pessoa previsível, noturna, caótica, avessa a falas, duas semanas ausente, mudança de turno e retorno, foco longo, permissões revogadas, sensor ausente, casa oculta, falta de estoque, objeto ruidoso, lei que muda, gêmeo com gosto oposto, reinício em cada etapa, bateria e Python/Ollama desligados juntos e separadamente.
6. Estimar diferenças pareadas por indivíduo e cenário com intervalo de 95% por reamostragem de sementes, nunca tratar quadros consecutivos como observações independentes. Publicar mediana, caudas e pior perfil. Usar as 30 sementes como piloto de variância e ampliar se o intervalo não separar a margem prática. Falta de potência é inconclusiva.

### Painel de métricas

|Dimensão|Medição e leitura|
|---|---|
|Diversidade|Entropia normalizada por contexto e opções elegíveis, cobertura de famílias e sequências distintas por hora ativa. Mostrar separadamente atos e duração. Sorteio aleatório é controle.|
|Repetição improdutiva|Fração do tempo em padrões de período 1–3 repetidos três vezes sem ganho sustentado, informação ou necessidade crítica. Reportar também maior ciclo.|
|Persistência|Projetos retomados em até três oportunidades / suspensos ainda viáveis. Separar concluídos com evidência, abandonados com motivo, vencidos e sem oportunidade.|
|Previsão|Erro quadrático de recompensa, Brier para incômodo e presença, perda logarítmica para situação e efeitos do quarto. Mostrar calibração, suporte, cobertura e vantagem sobre referência por cabeça e horizonte.|
|Adaptação|Oportunidades até abandonar estratégia dominada e recuperar desempenho após inversão. Contar alarmes falsos em ambiente estável, recidiva e recuperação quando a regra antiga volta.|
|Preferência|Proporção de escolhas da melhor alternativa sob testes de custo igual e perda acumulada frente ao melhor resultado esperado conhecido no simulador. Verificar transferência a contexto novo.|
|Hábitos|Probabilidade de sequência dada a pista menos frequência sem a pista. Medir tempo de aquisição, manutenção após pausa e extinção por desvalorização.|
|Necessidades|Área acima de 0,8 por dimensão e tempo com qualquer necessidade crítica, por hora ativa e por dia. Exibir pior decil. Não esconder sono sob média de curiosidade.|
|Interação|Incômodos explícitos por 100 entregas espontâneas, respostas positivas, ausência de resposta e volume por hora elegível. Separar pedido, gesto e fala. Medir respeito a veto em todos os caminhos.|
|Autonomia|Decisões iniciadas localmente sem comando / oportunidades elegíveis, com origem local, Python, usuário ou contingência. Contar esperar uma vez por janela e medir ações essenciais concluídas sem ajuda.|
|Silêncio e descanso|Tempo voluntário em espera em estados estáveis, decisões silenciosas com fala permitida, duração de bloqueios e falhas à parte. Medir latência para sair do repouso quando surge necessidade.|
|Identidade|Distância entre distribuições de escolhas sob situações padronizadas após histórias divergentes, descontada a distância entre réplicas com história idêntica. Inverter histórias e remover memória específica.|
|Descoberta|Hipóteses confirmadas em experiências futuras / hipóteses promovidas. Medir falsos positivos na caixa e tempo até descobrir relação real condicionada ao corpo.|
|Sem linguagem|Comparar tempo crítico, projetos concluídos, escolhas locais, travamentos e chamadas indevidas em execução normal, sem Ollama e sem Python. Não exigir igualdade de diálogo.|
|Custo|CPU por núcleo, memória, bytes por dia, p95/p99 de decisão e quadro, tempo de cancelamento do treino e quantidade de chamadas ao modelo.|

**Condições globais propostas.** Zero violações de permissão, zero experiências imaginadas gravadas como reais, zero efeitos duplicados. O limite superior do intervalo da piora do tempo crítico deve ficar abaixo de 1 ponto percentual por perfil. Sem Python ou modelo, preservar pelo menos 95% da taxa de conclusão das tarefas exclusivamente locais em cenários equivalentes. Uma versão que só aumenta variedade ou quantidade de atos não passa. Uma versão que apenas dorme também falha se perde oportunidades essenciais.

### Primeira entrega recomendada

Depois das correções de evidência, fazer um único experimento integrado com os objetos existentes. Pergunta gerada por contraste, uma oportunidade interrompida, reinício, retomada e término por evidência ou inutilidade. Usar gelo e caixa surpresa como controles positivo e negativo. Comparar com a mesma mente sem acesso à pergunta e manter Ollama desligado. O resultado mais convincente seria o Slime **voltar quando há algo a descobrir, mudar de ideia quando erra e parar quando já sabe o suficiente**. Se o efeito desaparecer ao corrigir a frequência do timer ou for igual com as memórias embaralhadas, rejeitar a hipótese de continuidade e investigar antes de adicionar outra camada.
