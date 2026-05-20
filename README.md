# Voidline Defense

Tower defense em Lua/Love2D. O jogador escolhe uma classe, posiciona defesas livremente no `Bosque da Fenda` e tenta sobreviver a hordas infinitas do vazio.

## Estado atual

Implementado:

- 1 mapa: `Bosque da Fenda`, com caminho visual mais organico.
- 4 classes jogaveis: Militar, Bruxo, Ninja e Virtual.
- 5 defesas por classe, incluindo 1 farm por classe.
- Posicionamento livre no mapa, sem slots fixos.
- Validacao de construcao por area util, caminho, portal, base, zonas bloqueadas e colisao por raio fisico.
- Preview de construcao com raio fisico e alcance.
- Terrenos especiais:
  - Morro: +20% alcance.
  - Trincheira: +15% dano.
  - Vento: +18% velocidade de ataque.
- Sidebar esquerda com selecao das tropas da classe e tooltip.
- Sidebar direita com inspecao de tropa posicionada, metricas e upgrades.
- Metricas por tropa: dano total, dano da rodada, eliminacoes e ouro gerado.
- Upgrade de nivel ate 3 pela sidebar direita.
- 3 rotas de especializacao para cada tropa ofensiva.
- Cartas de tradeoff apos chefes das rodadas 10, 20, 30 etc.
- Controle de velocidade: 1x, 1.5x, 3x e 5x.
- Planejamento infinito em Facil, Intermediario e Avancado.
- Inferno mantem planejamento com contagem regressiva.
- Chefe de marco causa game over imediato se chegar a base.
- Conta local com XP e level.
- Pausa com tela ocultada.

## Como rodar

Instale Love2D 11.x e rode a pasta do projeto:

```powershell
cd C:\Users\cardo\Documents\soh
love .
```

Script auxiliar:

```powershell
.\run.ps1
```

Se o Love2D nao estiver instalado:

```powershell
.\run.ps1 -InstallLove
```

## Controles

- `Mouse`: selecionar classe/dificuldade, construir, selecionar tropas, comprar upgrades e escolher cartas.
- `1-4` no menu: escolher Militar, Bruxo, Ninja ou Virtual.
- `1-5` na partida: selecionar uma defesa da classe.
- `Space`: iniciar rodada durante o planejamento.
- `B`: voltar ao modo construir.
- `M`: modo mover.
- `X`: modo vender.
- `F1-F4`: velocidade 1x, 1.5x, 3x ou 5x.
- `Tab`: alternar para a proxima velocidade.
- `P` ou `Esc`: pausar/continuar.
- `F11` ou `Alt+Enter`: alternar tela cheia.

## Como jogar

1. Escolha uma classe no menu.
2. Escolha a dificuldade.
3. Na sidebar esquerda, selecione uma defesa.
4. Posicione a defesa em qualquer area valida do mapa.
5. Use terrenos especiais para criar sinergias.
6. Clique em uma tropa posicionada para abrir a sidebar direita.
7. Compre nivel ou escolha uma rota de especializacao.
8. Use farms para gerar ouro ao fim das rodadas.
9. Inicie a rodada com `Space` ou pelo botao.
10. Apos cada chefe de marco, escolha 1 entre 3 cartas de tradeoff.

## Balanceamento e configuracao

Os principais numeros ficam em `src/data.lua`.

### Tropas

Cada tropa fica em `Data.towers`.

Campos mais importantes:

- `damage`: dano base.
- `rate`: intervalo entre ataques em segundos. Menor e mais rapido.
- `range`: alcance.
- `cost`: custo em ouro.
- `footprintRadius`: raio fisico para colisao de posicionamento.
- `projectileSpeed`: velocidade do projetil.
- `splash`: raio de dano em area.
- `slow`, `stun`, `burn`: efeitos especiais.
- `income`: ouro gerado por farms.
- `offensive`: `true` para tropa que ataca, `false` para farm.

Exemplo: para aumentar o dano do Shuriken, edite:

```lua
Data.towers.shuriken.damage = 12
```

Ou altere diretamente o campo `damage` dentro da tabela `shuriken`.

### Dificuldades

Ficam em `Data.difficulties`.

Campos principais:

- `baseHp`: vida maxima da base.
- `startingGold`: ouro inicial.
- `enemyHp`: multiplicador de vida inimiga.
- `enemySpeed`: multiplicador de velocidade inimiga.
- `reward`: multiplicador de ouro recebido.
- `planningTime`: tempo de planejamento quando nao for infinito.
- `infinitePlanning`: `true` para planejamento livre.

Exemplo: para aumentar a vida da base no Inferno, edite:

```lua
Data.difficulties.hell.baseHp = 430
```

### Terrenos

Ficam em `Data.terrains`.

Cada terreno possui:

- `id`, `label`, `description`.
- `shape`, `x`, `y`, `rx`, `ry` ou `r`.
- `mods`: multiplicadores aplicados a tropas posicionadas ali.

Exemplo: para aumentar o bonus do Morro para +30% alcance:

```lua
mods = { range = 1.30 }
bonusText = "+30% alcance"
```

### Upgrades

Rotas ficam em `Data.upgrades`.

Cada rota possui:

- `id`
- `name`
- `description`
- `cost`
- `effect`
- `mods`

Exemplo: para baratear a rota `Cadencia Extrema` do Shuriken, edite:

```lua
Data.upgrades.shuriken[1].cost = 64
```

Ou altere o `cost` dentro da rota correspondente.

### Cartas

Cartas ficam em `Data.tradeoffCards`.

Toda carta deve manter:

- `advantage`: vantagem clara.
- `drawback`: desvantagem clara.
- `modifiers`: efeitos globais da run.

Exemplo: para reduzir o bonus de `Arsenal Pesado`, edite:

```lua
modifiers = { damage = 1.20, attackSpeed = 0.85 }
```

## Arquivos principais

- `main.lua`: callbacks do Love2D, fullscreen e conversao de mouse para viewport.
- `conf.lua`: configuracao da janela.
- `src/game.lua`: regras, estado, desenho e interacao.
- `src/data.lua`: balanceamento, mapa, terrenos, cartas e upgrades.
- `src/utils.lua`: funcoes auxiliares.
- `NOVAS_IDEIAS.md`: backlog e decisoes de design.
