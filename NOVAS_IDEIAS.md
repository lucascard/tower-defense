# Novas ideias e duvidas do jogo

## Direcao consolidada

O jogo mudou para um tower defense em Lua, pensado para desktop. O jogador defende uma base no final do caminho usando tropas colocadas em slots ao lado da rota. A IA nao tem base; ela funciona como um diretor de hordas, controlando monstros do vazio que invadem o mapa.

O foco inicial ainda deve ser jogador contra IA. Coop multiplayer pode entrar como modo futuro, mas nao deve ser requisito do primeiro corte jogavel.

## Atualizacao de direcao: conta e classe unica

1. O jogador deve ter uma conta local com level.
2. A conta ganha XP jogando partidas.
3. Em cada partida, o jogador escolhe uma classe principal.
4. A partida nao deve misturar todas as classes ao mesmo tempo.
5. Classes principais atuais:
   - Militar.
   - Bruxo.
   - Ninja.
   - Virtual.
6. Cada classe deve ter identidade visual e mecanica propria.
7. A evolucao deve seguir a ideia de arvores/especialidades estilo Bloons TD.
8. O primeiro MVP pode representar essas especialidades como defesas diferentes dentro da classe.

## Classes e especialidades

### Militar

Estilo: armas fisicas, alcance, cadencia e dano direto.

Especialidades iniciais:

- Pistoleiro: barato, rapido, bom para inicio.
- Metralhadora: dano baixo por tiro, cadencia muito alta.
- Bazuca: dano em area contra grupos.
- Sniper: alcance longo e dano alto contra alvo unico.
- Suprimentos: estrutura de farm militar.

### Bruxo

Estilo: magia elemental e invocacoes.

Especialidades iniciais:

- Bruxo de Fogo: explosao e queimadura.
- Bruxo de Gelo: explosao menor e paralisia/lentidao.
- Bruxo de Raio: choque em cadeia.
- Invocador: invoca criaturas instaveis que explodem nos lacaios.
- Ritual: estrutura de farm arcano.

Arvore futura do Invocador:

- Invocador explosivo: tropas suicidas com dano em area.
- Invocador glacial: criaturas que explodem e congelam.
- Invocador de tempestade: criaturas que explodem e espalham choque.

### Ninja

Estilo: velocidade, veneno, golpes proximos, controle e dano explosivo em alvo certo.

Especialidades iniciais:

- Shuriken: ataques muito rapidos.
- Assassino: alto dano em curto alcance.
- Fumaca: controle e lentidao em area.
- Ronin: corte pesado em area pequena.
- Dojo: estrutura de farm ninja.

### Virtual

Estilo: tecnologia digital, drones, raios, bugs, firewall e efeitos em cadeia.

Especialidades iniciais:

- Drone: tiro preciso e constante.
- Firewall: area com dano e queimadura.
- Laser: longo alcance e alto dano.
- Glitch: dano em cadeia com lentidao.
- Minerador: estrutura de farm virtual.

## Requisitos revisados

1. O jogo deve ser desktop e em Lua.
2. O modo principal inicial deve ser 1v1 contra IA, sem base inimiga.
3. A IA pode ter um comandante visual, mas ele nao deve funcionar como base.
4. O jogador tem uma base no final do caminho.
5. O mapa deve ter caminho fixo e slots laterais para posicionar tropas.
6. O jogador pode reposicionar ou vender tropas entre rodadas.
7. Antes de cada rodada existe uma fase de planejamento de 30 segundos.
8. O jogo pode ser pausado, mas a tela deve ficar com blur para nao permitir leitura taticamente vantajosa durante a pausa.
9. Dificuldades iniciais: Facil, Intermediario, Avancado e Inferno.
10. Classes iniciais: Militar, Bruxo, Ninja e Virtual.
11. Cada classe deve ter um estilo de arte bem diferente.
12. Monstros inimigos devem ter identidade de "vazio", nao soldados comuns.
13. O upgrade principal da tropa deve acontecer no proprio boneco.
14. A fusao exige tropas iguais e do mesmo nivel.
15. Nivel maximo normal da tropa: 3.
16. Duas tropas iguais de nivel 3 podem virar um nivel especial, estrela ou elite.
17. O primeiro escopo desejado pode ter 2 mapas e 3 chefes, mas isso talvez seja grande para o primeiro MVP.
18. Rodadas infinitas continuam interessantes, mas nao devem ser o unico modo possivel.
19. Modos alternativos futuros: speedrun, menor dinheiro gasto e desafios de pontuacao.
20. O jogo precisa ter mecanica de farm.
21. O jogador escolhe uma classe por partida.
22. A conta do jogador deve ganhar XP e level.

## Feedback do Jao

1. Mecanica de cartas talvez nao seja tao boa para tower defense.
2. Pontuacao pode ter acrescimo de acordo com dificuldade, buffs e debuffs.
3. Facil pode ter 2 buffs.
4. Intermediario pode ter 1 buff.
5. Avancado pode ter 1 debuff.
6. Inferno pode ter 3 debuffs.
7. Cada classe deve ter um estilo de arte proprio.
8. Coop multiplayer pode ser um modo interessante.
9. Rodadas infinitas nao precisam ser a unica estrutura.
10. Podem existir modos de speedrun.
11. Pode existir modo de gastar menos dinheiro.
12. Precisa existir mecanica de farm.
13. Talvez seja melhor fazer upgrade direto no boneco em vez de depender de carta.
14. A mecanica de cartas ainda pode ser testada, mas nao deve ser tratada como decisao final.

## Decisoes atuais

1. **Base inimiga removida**
   - A IA nao tem base. Ela vence se os monstros do vazio destruirem ou invadirem a base do jogador.

2. **Comandante inimigo visual**
   - Pode existir um comandante do vazio como elemento de UI, narrador de ondas ou fonte de modificadores.
   - Ele nao deve ser um alvo fisico no mapa no primeiro MVP.

3. **Tropas paradas em slots**
   - Como o jogo e tower defense, as tropas devem ficar posicionadas nos slots.
   - Movimento local so faz sentido como animacao visual, nao como mecanica principal.

4. **Cartas como mecanica em teste**
   - A ideia original era deck estilo Clash Royale, com cartas vindo em ordem aleatoria.
   - O feedback novo coloca isso em duvida.
   - Recomendacao: testar duas versoes depois, uma com cartas e outra com loja/roster fixo entre rodadas.

5. **Economia separada da mao**
   - O jogador pode receber opcoes de tropas gratuitamente por rodada.
   - Dinheiro deve servir para farm, melhorias, reroll, cura da base, reposicionamento ou upgrades especiais.

6. **Fusao**
   - Nivel 1 + nivel 1 da mesma tropa vira nivel 2.
   - Nivel 2 + nivel 2 da mesma tropa vira nivel 3.
   - Nivel 3 + nivel 3 da mesma tropa vira nivel estrela ou elite.

7. **Planejamento**
   - Entre rodadas, o jogador tem 30 segundos para posicionar, fundir, vender, reposicionar e comprar melhorias.
   - Durante a rodada, alteracoes devem ser limitadas ou bloqueadas para preservar tensao.

8. **Dificuldade com buffs/debuffs**
   - Facil: jogador escolhe ou recebe 2 buffs.
   - Intermediario: jogador recebe 1 buff.
   - Avancado: jogador recebe 1 debuff.
   - Inferno: jogador recebe 3 debuffs.

9. **Pontuacao**
   - Pontos por rodada sobrevivida.
   - Pontos por monstros derrotados.
   - Bonus por vida restante da base.
   - Bonus por rodada perfeita.
   - Multiplicador por dificuldade.
   - Multiplicador adicional por debuffs ativos.
   - Penalidade ou multiplicador menor quando buffs fortes estiverem ativos.

10. **Mapas e chefes**
    - Meta desejada: 2 mapas e 3 chefes.
    - Recomendacao tecnica: primeiro MVP com 1 mapa e 1 chefe; expandir depois sem refazer sistemas.

## 20 ideias revisadas

1. **Tela inicial com dificuldade e modificadores**
   - O jogador escolhe Facil, Intermediario, Avancado ou Inferno.
   - A tela mostra quais buffs/debuffs entram e qual multiplicador de pontuacao sera aplicado.

2. **Buffs positivos**
   - Base com mais vida.
   - Tropas atacam mais rapido.
   - Comecar com mais ouro.
   - Farm gera mais recurso.
   - Primeiro upgrade custa menos.

3. **Debuffs negativos**
   - Monstros mais rapidos.
   - Base com menos vida.
   - Slots bloqueados no inicio.
   - Farm gera menos recurso.
   - Chefes aparecem mais cedo.

4. **Pontuacao por risco**
   - Facil pontua menos por ter buffs.
   - Inferno pontua muito mais por ter tres debuffs.
   - Rodadas perfeitas em dificuldade alta devem valer bastante.

5. **Mecanica de farm**
   - Criar uma classe ou estrutura de farm, como Coletor, Mina Arcana ou Laboratorio.
   - Farm ocupa slot e nao causa muito dano, criando escolha entre economia e defesa.
   - Farm pode escalar por nivel igual as tropas.

6. **Alternativa a cartas: loja entre rodadas**
   - Em vez de mao de cartas, o jogador ve uma loja aleatoria com 3 a 5 opcoes.
   - Pode comprar, fundir ou ignorar.
   - Isso talvez combine melhor com tower defense.

7. **Alternativa a cartas: roster fixo**
   - O jogador sempre tem acesso as tropas desbloqueadas.
   - O limite passa a ser dinheiro, cooldown ou quantidade de slots.
   - Mais previsivel, menos aleatorio.

8. **Teste A/B de cartas**
   - Versao A: mao aleatoria estilo deck.
   - Versao B: loja aleatoria entre rodadas.
   - Comparar qual e mais divertida antes de fechar a mecanica.

9. **Militar**
   - Visual: armadura tatica, equipamentos modernos, drones pequenos e mira limpa.
   - Estilo: dano confiavel, alcance, cadencia e balistica.

10. **Bruxo**
    - Visual: mantos, runas, cajados, circulos de magia e efeitos elementais.
    - Estilo: controle de grupo, fogo, gelo, raio, dano em area e invocacao.

11. **Ninja**
    - Visual: sombras, laminas, shurikens, mascaras e fumaca.
    - Estilo: velocidade, veneno, controle curto e alto dano em alvo certo.

12. **Virtual**
    - Visual: drones, hologramas, lasers, pixels e interfaces corrompidas.
    - Estilo: dano em cadeia, bugs, firewall, laser e farm digital.

13. **Monstros do vazio**
    - Rastejante: fraco e numeroso.
    - Sombra: rapida e fragil.
    - Devorador: lento e muito resistente.
    - Fragmentado: divide ao morrer.
    - Arauto: buffa monstros proximos.

14. **Chefes**
    - Chefe 1: Colosso do Vazio, muita vida e passos lentos.
    - Chefe 2: Oraculo Partido, invoca sombras.
    - Chefe 3: Coracao da Fenda, cria pulsos que enfraquecem torres.

15. **Rounds infinitos como modo Survival**
    - Modo principal de longevidade.
    - Escala sem limite ate a base cair.
    - Ranking local por dificuldade.

16. **Modo Speedrun**
    - Objetivo: sobreviver ate uma rodada-alvo o mais rapido possivel.
    - Pode ter 20, 30 ou 50 rodadas.
    - Pontuacao considera tempo e vida restante.

17. **Modo Economia**
    - Objetivo: sobreviver gastando o minimo possivel.
    - Bom para criar estrategia e replay.
    - Pontuacao penaliza gasto excessivo.

18. **Recompensas entre rodadas**
    - A cada 3 rodadas, escolher entre 3 recompensas.
    - Exemplos: carta/tropa extra, buff temporario, cura da base, upgrade de classe ou melhoria de farm.

19. **Slots com terreno**
    - Terreno alto melhora militares.
    - Terreno arcano melhora bruxos.
    - Terreno tecnico melhora virtuais.
    - Terreno rochoso melhora ninjas.

20. **Arte evolutiva por nivel**
    - Nivel 1: silhueta simples.
    - Nivel 2: equipamento extra, brilho, armadura ou aura.
    - Nivel 3: visual forte e ataque mais marcante.
    - Nivel estrela: efeito raro, moldura especial e identidade de unidade lendaria.

## Duvidas atualizadas para fechar antes de implementar

1. O MVP deve testar cartas ou ja trocar para loja entre rodadas?
2. O farm deve ser uma tropa/classe, uma estrutura propria, ou uma melhoria passiva?
3. O jogador pode construir durante a rodada ou somente nos 30 segundos de planejamento?
4. O modo inicial deve ser Survival infinito ou uma campanha de quantidade fixa de rounds?
5. O nivel estrela deve ser implementado no MVP ou guardado para depois?
6. O primeiro MVP deve ter 1 mapa/1 chefe ou ja tentar 2 mapas/3 chefes?
7. Buffs/debuffs devem ser escolhidos pelo jogador ou sorteados pela dificuldade?
8. Vender tropa deve devolver quanto do valor: 50%, 75% ou valor cheio durante planejamento?
9. Farm deve aumentar pontuacao, dinheiro, ou os dois?
10. Coop multiplayer fica como requisito futuro ou deve influenciar arquitetura desde agora?

## Recomendacao para a proxima execucao

Eu recomendo o proximo MVP com:

- Lua desktop, preferencialmente Love2D se for aceitavel instalar a engine para desenvolvimento.
- 1 mapa sinuoso com slots.
- 1 base do jogador.
- 4 classes selecionaveis: Militar, Bruxo, Ninja e Virtual.
- 1 estrutura de farm.
- 1 chefe.
- Dificuldade com buffs/debuffs.
- Rodadas infinitas no modo Survival.
- Pontuacao por rodada, abates, vida restante, dificuldade e modificadores.
- Fase de planejamento de 30 segundos.
- Fusao ate nivel 3.
- Nivel estrela planejado, mas talvez fora do primeiro MVP para reduzir risco.
- Cartas tratadas como prototipo opcional, nao como decisao fechada.
