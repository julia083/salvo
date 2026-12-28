# Guia de habilidades dos personagens

## O que existe hoje

O projeto já tem pontos de extensão para habilidades, mas ainda não tem os poderes de Bobby, Silver e Luppy descritos no `README.md`.

- O jogador principal é uma instância do controlador `addons/proto_controller/proto_controller.gd`, colocado em `jogadores/jogador_principal` na cena `scenes/main.tscn`.
- `AreaInteracao` recebe a ação `interagir` (ESPAÇO) e decide pegar/entregar bandeiras, descongelar aliados ou congelar oponentes. Essa ordem já é parte do comportamento atual.
- `Congelamento` é um componente filho dos personagens. Ele concentra estado congelado, imunidade após resgate, efeitos visuais e os sinais `congelado`/`descongelado`.
- `ControleCongelamento` é um autoload que administra tentativas e recarga global para congelar por toque.
- Os auxiliares têm lógica própria em `scripts/jogador_aux_1.gd` e `scripts/jogador_aux_2.gd`. Os bots usam `bot_busca_bandeira.gd`, `bot_congelador.gd`, `bot_coletor_resgatador.gd` e `bot_3.gd`.
- Os bots já têm o componente `AtaqueCongelamento` na cena. Ele procura alvos periodicamente e usa `ControleCongelamento`.

Use essa base para implementar habilidades como componentes separados. Cada habilidade deve validar se pode ativar, executar seu efeito, controlar duração/recarga e atualizar apresentação/feedback. Mantenha as regras compartilhadas (congelar, descongelar, bandeiras e time) nos sistemas existentes.

## 1. Habilidades jogáveis para `jogador_principal`

### Resumo

Adicione uma entrada de controle separada para poder, um componente de habilidade reutilizável no jogador e uma habilidade por personagem selecionado. A ativação deve ser ignorada quando o jogador estiver congelado, durante uma animação/ação incompatível ou enquanto a habilidade estiver em recarga. Comece com um único poder e conecte interface e efeitos depois que o ciclo de ativação estiver funcionando.

### Passo a passo

1. **Defina as regras do poder.** Para cada habilidade, anote efeito, alcance, duração, recarga, alvos válidos, interação com bandeira e o que acontece se o usuário for congelado. Exemplos do README: escudo bloqueia um toque por 4 s; dash move 5 m; granada descongela em raio de 4 m. Trate esses números como parâmetros ajustáveis.

2. **Crie uma ação de input dedicada.** Em `project.godot`, adicione uma ação como `habilidade` com uma tecla (por exemplo, `Q`). Não reutilize `interagir`: `AreaInteracao._unhandled_input()` já consome essa ação para bandeiras e toques. Se quiser seleção entre vários poderes, adicione outra ação para alternar habilidade.

3. **Crie um componente `HabilidadePersonagem`.** Faça um script filho do `CharacterBody3D` do jogador, com propriedades exportadas para recarga/duração e estado como `em_recarga`/`tempo_restante`. Pode expor um método `tentar_ativar()` e um sinal de estado/recarga para interface e efeitos. O componente deve procurar o pai, validar `congelado`, validar recarga e então chamar a habilidade concreta.

4. **Conecte o input no controlador do jogador.** No `_unhandled_input(event)` de `addons/proto_controller/proto_controller.gd`, adicione o tratamento de `habilidade` após a proteção de jogo pausado e antes de retornar. Busque o componente filho `HabilidadePersonagem` e chame `tentar_ativar()`. Marque o evento como tratado quando a ação for aceita. Assim o controle não fica misturado com movimento e a `AreaInteracao` permanece responsável pelo ESPAÇO.

5. **Implemente o poder como efeito curto e isolado.** O componente pode delegar a um script específico ou a métodos separados. Faça a validação antes do efeito e coloque a habilidade em recarga só quando a ativação realmente começar. Para efeitos temporários, use `Timer` ou um contador no `_process`; finalize sempre o estado ao expirar.

6. **Aplique os efeitos nos sistemas que já existem.**
   - **Escudo:** acrescente um estado de bloqueio de próximo congelamento no componente do jogador (ou um método no `Congelamento`, se a proteção também precisar valer contra todos os ataques). Em `Congelamento.congelar()` ou no ponto comum de validação do alvo, consuma o bloqueio e cancele aquele congelamento. Evite apenas aumentar `tempo_imunidade`, pois essa variável atualmente representa a imunidade temporária após descongelar.
   - **Dash:** altere a velocidade/`velocity` no controlador por um intervalo curto. Use a direção horizontal do jogador/câmera, limite o deslocamento e mantenha colisões via `move_and_slide()`. Defina explicitamente se carregar bandeira é permitido e como termina o dash se congelado.
   - **Granada descongelante:** instancie um efeito/projétil com `Area3D` e `CollisionShape3D` configurados para o raio. Ao explodir, percorra os personagens atingidos, confira equipe via grupo `time_a`/`time_b` ou `Equipe`, e chame `Congelamento.descongelar()` nos aliados. O README registra que ela também pode descongelar inimigos; escolha e documente essa regra antes de lançar o efeito.

7. **Adicione o componente à cena certa.** Em `scenes/main.tscn`, coloque `HabilidadePersonagem` como filho de `jogadores/jogador_principal`. Se diferentes personagens jogáveis tiverem cargas distintas, exporte um recurso/configuração ou atributo no componente em vez de criar condicionais pelo nome do nó.

8. **Dê retorno ao jogador.** Mostre nome/ícone, recarga restante e estado ativo em UI. Use animação/efeito visual e áudio que já combinem com o estilo do projeto. Os estados do componente devem ser a fonte dos dados da interface.

9. **Verifique os casos de borda no jogo.** Confira ativação normal, tecla repetida, recarga, jogador congelado, alvo inexistente, transição de cena, morte/remoção de nó e porte de bandeira. Confira também se as ações de pegar/soltar/congelar no ESPAÇO continuam funcionando.

## 2. Habilidades automáticas

### Resumo

Habilidades automáticas são avaliadas pela IA, não por input. Separe o efeito da decisão de quando ativá-lo: cada auxiliar/bot decide com base em seu estado e contexto, e então chama o mesmo componente/serviço de habilidade utilizado pelo restante do jogo. Use intervalo de avaliação, prioridade e recarga para evitar ativação a cada frame ou conflito com resgate, bandeira e animações.

### Passo a passo

1. **Defina um contrato comum para as habilidades.** O componente pode oferecer `pode_ativar(contexto)` e `ativar(contexto)`, retornando sucesso/falha. O contexto pode informar alvo, posição, lado do campo e motivo. As habilidades verificam seus requisitos e reportam sucesso; a IA fica responsável por decidir o momento.

2. **Compartilhe regras já existentes.** Para congelar use `ControleCongelamento.iniciar_tentativa()` e `finalizar_tentativa()`/`cancelar_tentativa()`. Para libertar use `Congelamento.descongelar()`. Para bandeiras use as rotinas existentes de captura/reserva/entrega. Isso conserva recargas e estado visual em sincronia.

3. **Impeça disputas com ações em curso.** Respeite `congelado`, `_acao_em_andamento`, imunidade e estados da bandeira. Ao começar animação, marque a ação como ocupada; ao concluir ou cancelar, limpe a marca. Revalide alvo, time e território no momento em que o efeito realmente acontece, como já faz `bot_congelador.gd`.

4. **Controle frequência e prioridades.** Não faça buscas caras de todos os alvos sem necessidade em todo frame. Avalie em intervalo curto ou somente quando houver mudança relevante. Ordene decisões (por exemplo, escapar de perigo, resgatar aliado, usar poder, perseguir/coletar, patrulhar) e permita uma ação por vez.

5. **Coloque parâmetros no Inspector.** Exponha alcance, intervalo de avaliação, recarga, duração e limiar de perigo com `@export`. Assim é possível balancear cada personagem na cena sem alterar o algoritmo.

## 2.1 Habilidades para os auxiliares e para os bots

### Resumo

Os auxiliares são aliados automatizados em `jogadores/`; os bots são personagens automatizados em `bots/`. Há comportamento parcialmente duplicado entre esses scripts, mas também uma base compartilhada: `jogador_aux_2.gd`, `bot_2.gd` e `animaçaoperson.gd` herdam de `bot_busca_bandeira.gd`; `bot_congelador.gd` já implementa congelamento automático. Para escalar habilidades, acrescente componentes às cenas e faça os controladores chamarem esses componentes nos pontos de decisão, evitando copiar o efeito em cada script.

### Passo a passo

1. **Faça uma tabela de papéis e gatilhos.** Por personagem, liste equipe, comportamento atual, habilidade, condição de ativação e prioridade. Exemplos adequados ao código atual: auxiliar resgatador usa uma habilidade de resgate quando encontra aliado congelado; bot defensor usa escudo quando um invasor entra no alcance; coletor usa dash quando retorna com bandeira e há perigo próximo.

2. **Identifique qual controlador realmente governa cada instância.** Confira `scenes/main.tscn`: `jogador_aux_1` usa seu script próprio; `jogador_aux_2` herda de `bot_busca_bandeira.gd`; `bot1` usa `animaçaoperson.gd` (que herda de `bot_coletor_resgatador.gd`); `bot2` usa `bot_2.gd`; `bot3` usa `bot_3.gd`. Adicione decisões no controlador correspondente ou num componente comum, sem presumir que todos os bots usam o mesmo script.

3. **Adicione um componente à cena de cada papel.** Instancie o nó de habilidade como filho de cada personagem em `scenes/main.tscn`, semelhante aos nós `Congelamento` e `AtaqueCongelamento`. Configure propriedades diferentes no Inspector para aliados e bots, se necessário. Não coloque o componente apenas no jogador principal esperando que a IA o encontre.

4. **Insira a decisão nos ciclos atuais da IA.** Nos auxiliares, considere os ramos que escolhem entre resgatar, perseguir e patrulhar (`jogador_aux_1.gd`) e entre resgatar/transportar bandeira (`jogador_aux_2.gd`). Nos bots, integre com a máquina de estados de `bot_busca_bandeira.gd` (`BUSCANDO`/`RETORNANDO`), com `bot_congelador.gd` para ataque e com as escolhas de alvo de `bot_3.gd`. Antes de mover ou iniciar animação, verifique se a habilidade deve tomar prioridade.

5. **Mantenha a resolução do efeito compartilhada.** A IA escolhe o alvo/condição; o componente valida e executa. Por exemplo, um auxiliar que resgata pode manter o comportamento atual de localizar aliado e, ao chegar na distância, chamar uma habilidade de resgate; o efeito final continua chamando `descongelar()`. Um bot que congela pode continuar usando o fluxo de `ControleCongelamento`, com parâmetros próprios de alcance e recarga.

6. **Faça a IA perceber estado e falha.** Se a habilidade está em recarga, não bloqueie o comportamento normal: tente a próxima decisão de menor prioridade. Se o alvo desapareceu ou deixou de ser válido durante uma animação, cancele com segurança e libere o estado de ação. Se o poder falhar, não consuma a recarga, salvo se isso for uma regra intencional.

7. **Balanceie auxiliares e bots separadamente.** Exponha recargas e critérios por instância. Auxiliares devem apoiar objetivos do time do jogador; bots devem defender/atacar e resgatar no time adversário. Use grupos de time e as configurações da cena, não apenas nomes fixos como `bot1` ou `jogador_aux_2`, para filtrar alvos.

8. **Acompanhe a telemetria visual e o comportamento.** Mostre no personagem o estado de habilidade disponível/em recarga/ativa; em depuração, registre somente mudanças de estado e motivos de ativação. Isso ajuda a ajustar a IA sem inundar o console com mensagens a cada frame.

9. **Revise a documentação de personagens.** Quando o poder estiver implementado, atualize a tabela do `README.md` com o controle, duração, recarga, regras de alvo e limitações que correspondem ao jogo. Até lá, identifique Bobby, Silver e Luppy como proposta, não como recurso já disponível.
