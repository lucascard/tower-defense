# Resumo do projeto Voidline Defense

Este arquivo resume tudo que ja foi discutido e desenvolvido ate agora para ser usado em conversas futuras com ChatGPT/Codex.

## Visao geral

O projeto atual se chama `Voidline Defense`.

Ele e um tower defense em Lua usando Love2D. O jogador defende uma base no final de um caminho contra hordas de monstros do vazio. A IA nao possui base propria; ela funciona como um diretor de hordas que envia inimigos para invadir a base do jogador.

O foco atual e um modo 1v1 contra IA, mas sem base inimiga. Coop multiplayer, speedrun e modo economia ficaram como ideias futuras.

## Estado atual desenvolvido

O projeto deixou de ser um prototipo web e agora e um projeto Love2D.

Arquivos principais:

- `main.lua`: callbacks principais do Love2D, fullscreen e conversao de mouse para viewport.
- `conf.lua`: configuracao da janela.
- `src/game.lua`: regras do jogo, estado, desenho, interacao, ondas, torres, XP e pontuacao.
- `src/data.lua`: dados de classes, torres, monstros, mapa, slots, terreno e dificuldades.
- `src/utils.lua`: funcoes auxiliares.
- `run.ps1`: script para rodar o jogo no Windows.
- `README.md`: instrucoes para rodar e jogar.
- `NOVAS_IDEIAS.md`: documento de design/backlog.

## Como rodar

O jogo precisa do Love2D instalado.

No PowerShell:

```powershell
cd C:\Users\cardo\Documents\soh
.\run.ps1
```

Se o Love2D nao estiver instalado:

```powershell
.\run.ps1 -InstallLove
```

O script tenta instalar o pacote `Love2d.Love2d` via winget.

## Controles

- No menu, `1-4`: escolher classe.
- Clique em uma dificuldade para iniciar.
- Durante a partida, `1-5`: escolher uma defesa da classe atual.
- `Space`: iniciar a rodada antes do fim do planejamento.
- `M`: modo mover.
- `X`: modo vender.
- `B`: voltar para modo construir.
- `P` ou `Esc`: pausar/continuar.
- `F11` ou `Alt+Enter`: alternar tela cheia.
- Mouse: clicar em slots, botoes, classes e dificuldades.

## Fluxo de jogo implementado

1. O jogador escolhe uma classe no menu.
2. O jogador escolhe uma dificuldade.
3. A partida comeca em fase de planejamento.
4. O jogador posiciona defesas em slots laterais ao caminho.
5. Durante o planejamento, o jogador pode vender, mover ou fundir defesas.
6. A rodada inicia automaticamente apos 30 segundos ou manualmente com `Space`.
7. Monstros do vazio percorrem o caminho.
8. Se chegarem ao final, causam dano na base.
9. Se a base chegar a 0, a partida acaba.
10. Ao fim da partida, a conta ganha XP.

## Conta do jogador

Foi implementada uma conta local simples.

- A conta tem XP e level.
- O XP e salvo localmente com `love.filesystem` no arquivo `account.txt` da area de dados do Love2D.
- Ao perder uma partida, o jogador ganha XP baseado em pontuacao, abates e rodadas sobrevividas.
- O level atual aparece no menu.

## Classes implementadas

A direcao atual e: o jogador escolhe uma classe por partida. A partida nao mistura todas as classes ao mesmo tempo.

Classes atuais:

### Militar

Estilo: armas modernas, alcance e dano direto.

Defesas:

- Pistoleiro: barato e rapido.
- Metralhadora: cadencia extrema.
- Bazuca: dano em area.
- Sniper: longo alcance e dano alto.
- Suprimentos: estrutura de farm.

### Bruxo

Estilo: magia elemental e invocacoes.

Defesas:

- Bruxo Fogo: explosao e queimadura.
- Bruxo Gelo: dano em area com lentidao.
- Bruxo Raio: choque em cadeia.
- Invocador: familiar explosivo, primeira versao da ideia de Summoner.
- Ritual: estrutura de farm arcano.

Ideia futura do Invocador:

- Invocador explosivo.
- Invocador glacial.
- Invocador de tempestade.

### Ninja

Estilo: velocidade, controle curto e dano forte em alvo certo.

Defesas:

- Shuriken: ataque muito rapido.
- Assassino: alto dano em curto alcance.
- Fumaca: controle de grupo.
- Ronin: corte pesado.
- Dojo: estrutura de farm.

### Virtual

Estilo: tecnologia digital, drones, laser, firewall e glitches.

Defesas:

- Drone: tiro preciso.
- Firewall: area com dano e queimadura.
- Laser: longo alcance.
- Glitch: dano em cadeia com lentidao.
- Minerador: estrutura de farm.

## Dificuldades implementadas

O jogador escolhe a dificuldade antes da partida.

### Facil

- Tem 2 buffs.
- Hordas mais permissivas.
- Pontuacao menor.

### Intermediario

- Tem 1 buff.
- Ritmo padrao.

### Avancado

- Tem 1 debuff.
- Pontuacao maior.

### Inferno

- Tem 3 debuffs.
- Pontuacao muito maior.
- Mais dificil.

## Pontuacao

A pontuacao considera:

- Monstros derrotados.
- Rodadas sobrevividas.
- Rodada perfeita, sem dano na base.
- Vida restante da base.
- Multiplicador da dificuldade.
- Bonus survival ao fim da partida.

## Farm

Cada classe tem uma estrutura de farm:

- Militar: Suprimentos.
- Bruxo: Ritual.
- Ninja: Dojo.
- Virtual: Minerador.

Farm ocupa slot e gera ouro entre rodadas. Isso cria uma escolha entre defender melhor agora ou investir em economia.

## Fusao e upgrade

As defesas podem ser melhoradas durante o planejamento.

Regra atual:

- Colocar a mesma defesa em cima de uma defesa igual melhora o nivel.
- Nivel maximo atual: 3.
- O nivel estrela foi planejado, mas ainda nao foi implementado.

## Mapa

Existe 1 mapa implementado:

- `Bosque da Fenda`.

Caracteristicas:

- Caminho sinuoso.
- Slots laterais fixos.
- Terrenos diferentes nos slots.
- Base do jogador no final.
- Portal/comandante visual do vazio no inicio.

## Terrenos dos slots

Terrenos implementados:

- Alto: melhora militares.
- Arcano: melhora bruxos.
- Lab: melhora virtuais.
- Rocha: melhora ninjas.

## Inimigos implementados

Monstros do vazio:

- Rastejante: fraco e numeroso.
- Sombra: rapido e fragil.
- Devorador: lento e resistente.
- Fragmentado: divide ao morrer.
- Arauto: fortalece monstros proximos.
- Colosso do Vazio: chefe.

O chefe aparece a cada 10 rodadas.

## Rodadas

O jogo usa rodadas infinitas no modo Survival.

- Cada rodada fica mais dificil.
- A quantidade e variedade dos monstros aumenta.
- A cada 5 rodadas aparecem Arautos.
- A cada 10 rodadas aparece o chefe.

## Pausa e fullscreen

Pausa:

- `P` ou `Esc`.
- A tela fica ocultada com um efeito visual para impedir leitura tatica durante a pausa.

Fullscreen:

- `F11`.
- `Alt+Enter`.
- O jogo mantem proporcao 1280x720 e converte o clique do mouse corretamente.

## Decisoes de design importantes

1. Nao existe base inimiga.
2. A IA e um diretor de hordas.
3. O jogador escolhe uma classe por partida.
4. O jogo nao usa cartas neste corte.
5. O gameplay atual usa roster fixo por classe e construcao por ouro.
6. A conta tem level e XP local.
7. Especialidades estilo Bloons TD sao a direcao futura.
8. O Invocador do Bruxo deve evoluir futuramente para ramos como explosivo, gelo e raio.

## O que ja foi removido

Foi removido o prototipo web inicial em HTML/CSS/JS que tinha:

- 1v1/2v2/coop.
- Duas bases.
- Cartas estilo Clash Royale.

O foco atual e o projeto Love2D.

## Pendencias e proximos passos sugeridos

1. Testar o jogo manualmente dentro do Love2D.
2. Ajustar balanceamento das classes.
3. Implementar arvores de especializacao por defesa.
4. Implementar nivel estrela.
5. Adicionar segundo mapa.
6. Adicionar mais chefes.
7. Criar ranking local por dificuldade.
8. Melhorar artes/animacoes dos personagens.
9. Adicionar tela de perfil da conta.
10. Avaliar coop multiplayer no futuro.

## Validacao feita

Foi feita validacao de sintaxe com `luaparse`.

O ambiente do Codex nao tinha `love` no PATH em alguns momentos, entao nem todos os testes foram executados diretamente pela janela do Love2D. O usuario chegou a executar o jogo localmente e reportou um erro de callback, que foi corrigido em `main.lua` trocando chamadas `Game.update(dt)` por `Game:update(dt)` e equivalentes.
