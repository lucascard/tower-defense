local Data = require("src.data")
local Utils = require("src.utils")

local Game = {}

local W = Data.layout.width
local H = Data.layout.height
local UI_Y = Data.layout.worldBottom
local MAX_LEVEL = Data.rules.maxTowerLevel

local function money(value)
  return "$" .. tostring(math.floor((value or 0) + 0.5))
end

local function attacksPerSecond(rate)
  if not rate or rate <= 0 then
    return "0.00/s"
  end
  return string.format("%.2f/s", 1 / rate)
end

local function atan2(y, x)
  if math.atan2 then
    return math.atan2(y, x)
  end
  if x > 0 then
    return math.atan(y / x)
  elseif x < 0 and y >= 0 then
    return math.atan(y / x) + math.pi
  elseif x < 0 and y < 0 then
    return math.atan(y / x) - math.pi
  elseif x == 0 and y > 0 then
    return math.pi / 2
  elseif x == 0 and y < 0 then
    return -math.pi / 2
  end
  return 0
end

local function findRoute(typeId, routeId)
  for _, route in ipairs(Data.upgrades[typeId] or {}) do
    if route.id == routeId then
      return route
    end
  end
  return nil
end

local function shapeContains(shape, x, y, extra)
  extra = extra or 0
  if shape.shape == "circle" then
    return Utils.pointInCircle(x, y, shape.x, shape.y, (shape.r or 0) + extra)
  end
  if shape.shape == "ellipse" then
    return Utils.pointInEllipse(x, y, shape.x, shape.y, (shape.rx or 0) + extra, (shape.ry or 0) + extra)
  end
  if shape.shape == "rect" then
    return x >= shape.x - extra and x <= shape.x + shape.w + extra and y >= shape.y - extra and y <= shape.y + shape.h + extra
  end
  return false
end

function Game.load()
  love.math.setRandomSeed(os.time())
  Game.fonts = {
    tiny = love.graphics.newFont(10),
    small = love.graphics.newFont(12),
    body = love.graphics.newFont(14),
    medium = love.graphics.newFont(18),
    title = love.graphics.newFont(30),
    huge = love.graphics.newFont(48),
  }
  Game:prepareMap()
  Game.decor = Game:makeDecor()
  Game.account = Game:loadAccount()
  Game.selectedClassKey = "military"
  Game.screen = "menu"
  Game.paused = false
  Game.messageLog = {}
  Game.mouseX = -1000
  Game.mouseY = -1000
  Game.visualTime = 0
end

function Game:prepareMap()
  local path = Data.map.path
  self.pathSegments = {}
  self.pathLength = 0
  for i = 1, #path - 1 do
    local a = path[i]
    local b = path[i + 1]
    local length = Utils.dist(a.x, a.y, b.x, b.y)
    self.pathLength = self.pathLength + length
    self.pathSegments[i] = {
      ax = a.x,
      ay = a.y,
      bx = b.x,
      by = b.y,
      length = length,
      start = self.pathLength - length,
      finish = self.pathLength,
    }
  end

  self.pathDrawPoints = {}
  self.pathLine = {}
  local function catmull(p0, p1, p2, p3, t)
    local t2 = t * t
    local t3 = t2 * t
    local x = 0.5 * ((2 * p1.x) + (-p0.x + p2.x) * t + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 + (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3)
    local y = 0.5 * ((2 * p1.y) + (-p0.y + p2.y) * t + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 + (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3)
    return { x = x, y = y }
  end
  for i = 1, #path - 1 do
    local p0 = path[math.max(1, i - 1)]
    local p1 = path[i]
    local p2 = path[i + 1]
    local p3 = path[math.min(#path, i + 2)]
    for step = 0, 8 do
      local p = catmull(p0, p1, p2, p3, step / 8)
      table.insert(self.pathDrawPoints, p)
      table.insert(self.pathLine, p.x)
      table.insert(self.pathLine, p.y)
    end
  end
end

function Game:makeDecor()
  local decor = {}
  local bounds = Data.layout.buildBounds
  for i = 1, 95 do
    local x = love.math.random(bounds.x, bounds.x + bounds.w)
    local y = love.math.random(72, UI_Y - 26)
    decor[i] = {
      x = x,
      y = y,
      size = love.math.random(7, 18),
      kind = love.math.random() > 0.36 and "pine" or "rock",
      shade = love.math.random(),
    }
  end
  return decor
end

function Game:loadAccount()
  local account = { xp = 0 }
  if love.filesystem.getInfo("account.txt") then
    local raw = love.filesystem.read("account.txt")
    account.xp = tonumber(raw) or 0
  end
  account.level = self:accountLevel(account.xp)
  account.nextLevelXp = self:nextLevelXp(account.level)
  return account
end

function Game:saveAccount()
  if self.account then
    love.filesystem.write("account.txt", tostring(math.floor(self.account.xp)))
  end
end

function Game:accountLevel(xp)
  return math.max(1, math.floor((xp or 0) / 500) + 1)
end

function Game:nextLevelXp(level)
  return level * 500
end

function Game:awardAccountXp()
  if self.xpAwarded then
    return
  end
  self.xpAwarded = true
  local gained = math.floor((self.score or 0) / 24 + (self.kills or 0) * 2 + math.max(0, self.wave - 1) * 22)
  self.xpGained = math.max(10, gained)
  self.account.xp = self.account.xp + self.xpGained
  self.account.level = self:accountLevel(self.account.xp)
  self.account.nextLevelXp = self:nextLevelXp(self.account.level)
  self:saveAccount()
end

function Game:defaultGlobalMods()
  return {
    damage = 1,
    attackSpeed = 1,
    range = 1,
    gold = 1,
    farmGold = 1,
    enemySpeed = 1,
    effectDuration = 1,
    magicDamage = 1,
    singleTargetDamage = 1,
    areaRadius = 1,
    bossDamage = 1,
  }
end

function Game:newRun(difficultyKey)
  local diff = Data.difficulties[difficultyKey]
  self.classKey = self.selectedClassKey or "military"
  self.class = Data.classes[self.classKey]
  self.towerOrder = self.class.towers
  self.screen = "planning"
  self.difficultyKey = difficultyKey
  self.difficulty = diff
  self.paused = false
  self.wave = 1
  self.gold = diff.startingGold
  self.score = 0
  self.kills = 0
  self.totalSpent = 0
  self.maxBaseHp = diff.baseHp
  self.baseHp = diff.baseHp
  self.planningTimer = diff.planningTime or 0
  self.roundStartBaseHp = self.baseHp
  self.perfectRound = true
  self.selectedTower = self.towerOrder[1]
  self.action = "build"
  self.moveFrom = nil
  self.selectedPlacedTowerId = nil
  self.speedIndex = 1
  self.enemies = {}
  self.towers = {}
  self.projectiles = {}
  self.effects = {}
  self.spawnQueue = {}
  self.spawnTimer = 0
  self.spawnInterval = 0.85
  self.nextEnemyId = 1
  self.nextTowerId = 1
  self.nextProjectileId = 1
  self.xpAwarded = false
  self.xpGained = 0
  self.messageLog = {}
  self.activeCards = {}
  self.cardChoices = nil
  self.globalMods = self:defaultGlobalMods()
  self.bossAlertTimer = 0
  self.gameOverReason = nil
  self.visualTime = 0
  self:addMessage("Classe " .. self.class.label .. " selecionada. Space inicia a rodada.")
end

function Game:update(dt)
  if self.screen == "menu" or self.screen == "gameover" then
    self:updateEffects(math.min(dt, 0.05))
    return
  end

  if self.paused then
    return
  end

  dt = math.min(dt, 0.05)
  if self.screen == "card" then
    self:updateEffects(dt)
    return
  end

  local speed = Data.speedOptions[self.speedIndex] or 1
  local simDt = dt * speed
  self.visualTime = (self.visualTime or 0) + simDt
  self.bossAlertTimer = math.max(0, (self.bossAlertTimer or 0) - simDt)

  if self.screen == "planning" then
    if not self.difficulty.infinitePlanning then
      self.planningTimer = self.planningTimer - simDt
      if self.planningTimer <= 0 then
        self:startWave()
      end
    end
  elseif self.screen == "wave" then
    self:updateSpawning(simDt)
    self:updateEnemies(simDt)
    self:updateTowers(simDt)
    self:updateProjectiles(simDt)
    self:cleanupEnemies()
    self:checkWaveEnd()
  end

  self:updateEffects(simDt)
end

function Game:addMessage(text)
  table.insert(self.messageLog, 1, text)
  while #self.messageLog > 4 do
    table.remove(self.messageLog)
  end
end

function Game:positionAt(distance)
  if distance <= 0 then
    local p = Data.map.path[1]
    return p.x, p.y
  end
  if distance >= self.pathLength then
    local p = Data.map.path[#Data.map.path]
    return p.x, p.y
  end
  for _, seg in ipairs(self.pathSegments) do
    if distance <= seg.finish then
      local t = (distance - seg.start) / seg.length
      return Utils.lerp(seg.ax, seg.bx, t), Utils.lerp(seg.ay, seg.by, t)
    end
  end
  local p = Data.map.path[#Data.map.path]
  return p.x, p.y
end

function Game:waveScale()
  return 1 + (self.wave - 1) * 0.115 + math.floor(self.wave / 10) * 0.18
end

function Game:makeWave()
  local list = {}
  local baseCount = 8 + self.wave * 2
  local function add(typeId, count)
    for _ = 1, count do
      table.insert(list, typeId)
    end
  end

  add("crawler", baseCount)
  if self.wave >= 2 then
    add("shade", math.floor(2 + self.wave * 0.55))
  end
  if self.wave >= 4 then
    add("splitter", math.floor(1 + self.wave * 0.35))
  end
  if self.wave >= 6 then
    add("devourer", math.floor(self.wave * 0.22))
  end
  if self.wave % 5 == 0 then
    add("herald", 2 + math.floor(self.wave / 10))
  end

  for i = #list, 2, -1 do
    local j = love.math.random(1, i)
    list[i], list[j] = list[j], list[i]
  end

  if self.wave % 10 == 0 then
    table.insert(list, "boss")
  end

  return list
end

function Game:startWave()
  if self.screen ~= "planning" then
    return
  end
  self.screen = "wave"
  self.spawnQueue = self:makeWave()
  self.spawnInterval = math.max(Data.rules.spawnIntervalMin, Data.rules.spawnIntervalBase - self.wave * 0.018)
  self.spawnTimer = 0.15
  self.roundStartBaseHp = self.baseHp
  self.perfectRound = true
  self.moveFrom = nil
  self.action = "build"
  for _, tower in ipairs(self.towers) do
    tower.damageRound = 0
  end
  if self.wave % 10 == 0 then
    self.bossAlertTimer = 4.2
    self:addMessage("CHEFE DO VAZIO SE APROXIMA.")
  else
    self:addMessage("Rodada " .. self.wave .. " iniciada.")
  end
end

function Game:endWave()
  local completedWave = self.wave
  local farmIncome = self:collectFarmIncome()
  local mult = self.difficulty.multiplier
  local roundScore = math.floor((90 + completedWave * 38) * mult)
  local integrityScore = math.floor((self.baseHp / self.maxBaseHp) * (45 + completedWave * 4) * mult)
  local perfectScore = 0
  if self.perfectRound then
    perfectScore = math.floor((120 + completedWave * 18) * mult)
  end
  local roundGold = math.floor((28 + completedWave * 3) * self.difficulty.reward * self.globalMods.gold)
  self.score = self.score + roundScore + integrityScore + perfectScore
  self.gold = self.gold + roundGold + farmIncome
  self.wave = self.wave + 1
  self.planningTimer = self.difficulty.planningTime or 0
  self.projectiles = {}

  local msg = "Rodada vencida: +" .. roundScore .. " pts"
  if perfectScore > 0 then
    msg = msg .. ", perfeito +" .. perfectScore
  end
  if farmIncome > 0 then
    msg = msg .. ", farm +" .. money(farmIncome)
  end
  self:addMessage(msg)

  if completedWave % 10 == 0 then
    self.screen = "card"
    self.cardChoices = self:chooseTradeoffCards()
    self:addMessage("Escolha uma carta de tradeoff para continuar.")
  else
    self.screen = "planning"
  end
end

function Game:collectFarmIncome()
  local income = 0
  for _, tower in ipairs(self.towers) do
    local def = Data.towers[tower.typeId]
    if def.income then
      local value = def.income * tower.level
      if self.difficultyKey == "easy" then
        value = value * 1.25
      elseif self.difficultyKey == "hell" then
        value = value * 0.82
      end
      value = value * self.globalMods.farmGold * self.globalMods.gold
      value = math.floor(value)
      tower.goldGenerated = tower.goldGenerated + value
      income = income + value
      self:addEffect(tower.x, tower.y - 30, "+" .. money(value), "#d8b8ff", 1.0)
    end
  end
  return income
end

function Game:updateSpawning(dt)
  if #self.spawnQueue == 0 then
    return
  end
  self.spawnTimer = self.spawnTimer - dt
  if self.spawnTimer <= 0 then
    local typeId = table.remove(self.spawnQueue, 1)
    self:spawnEnemy(typeId, 0)
    self.spawnTimer = self.spawnInterval
  end
end

function Game:spawnEnemy(typeId, distance)
  local def = Data.enemies[typeId]
  local x, y = self:positionAt(distance or 0)
  local hpScale = self.difficulty.enemyHp * self:waveScale()
  if def.boss then
    hpScale = hpScale * (1.1 + self.wave * 0.08)
  end
  local enemy = {
    id = self.nextEnemyId,
    typeId = typeId,
    name = def.name,
    x = x,
    y = y,
    dist = distance or 0,
    hp = def.hp * hpScale,
    maxHp = def.hp * hpScale,
    speed = def.speed,
    reward = def.reward,
    score = def.score,
    damage = def.damage,
    radius = def.radius or 18,
    burnTime = 0,
    burnDps = 0,
    burnSourceId = nil,
    slowTime = 0,
    stunTime = 0,
    milestoneBoss = def.boss and self.wave % 10 == 0,
    dead = false,
    leaked = false,
  }
  self.nextEnemyId = self.nextEnemyId + 1
  table.insert(self.enemies, enemy)
  if enemy.milestoneBoss then
    self.bossAlertTimer = 4.2
  end
end

function Game:updateEnemies(dt)
  for _, enemy in ipairs(self.enemies) do
    if not enemy.dead then
      if enemy.burnTime > 0 then
        enemy.burnTime = enemy.burnTime - dt
        self:damageEnemy(enemy, enemy.burnDps * dt, self:findTowerById(enemy.burnSourceId), {})
      end
      if not enemy.dead then
        if enemy.slowTime > 0 then
          enemy.slowTime = enemy.slowTime - dt
        end
        if enemy.stunTime > 0 then
          enemy.stunTime = enemy.stunTime - dt
        end
        local speed = enemy.speed * self.difficulty.enemySpeed * self.globalMods.enemySpeed * (1 + (self.wave - 1) * 0.012)
        if enemy.slowTime > 0 then
          speed = speed * 0.55
        end
        if enemy.stunTime > 0 then
          speed = 0
        end
        if self:nearHerald(enemy) then
          speed = speed * 1.16
        end
        enemy.dist = enemy.dist + speed * dt
        enemy.x, enemy.y = self:positionAt(enemy.dist)
        if enemy.dist >= self.pathLength then
          self:enemyReachedBase(enemy)
        end
      end
    end
  end
end

function Game:nearHerald(enemy)
  for _, other in ipairs(self.enemies) do
    if other ~= enemy and not other.dead and (other.typeId == "herald" or other.typeId == "boss") then
      if Utils.dist(enemy.x, enemy.y, other.x, other.y) <= 125 then
        return true
      end
    end
  end
  return false
end

function Game:enemyReachedBase(enemy)
  enemy.dead = true
  enemy.leaked = true
  self.perfectRound = false
  if enemy.milestoneBoss then
    self:addBurst(Data.map.base.x - 34, Data.map.base.y, "#d775ff", 72)
    self:gameOver("O chefe do vazio chegou a base.")
    return
  end

  self.baseHp = math.max(0, self.baseHp - enemy.damage)
  self:addEffect(Data.map.base.x - 38, Data.map.base.y - 52, "-" .. tostring(enemy.damage), "#ff7d76", 1.1)
  self:addBurst(Data.map.base.x - 42, Data.map.base.y, "#bb5cff", 36)
  if self.baseHp <= 0 then
    self:gameOver("Base destruida.")
  end
end

function Game:updateTowers(dt)
  for _, tower in ipairs(self.towers) do
    tower.cooldown = math.max(0, (tower.cooldown or 0) - dt)
    tower.pulse = math.max(0, (tower.pulse or 0) - dt)
    tower.anim = (tower.anim or 0) + dt
    local def = Data.towers[tower.typeId]
    if def.offensive and tower.cooldown <= 0 then
      local target = self:findTarget(tower)
      if target then
        self:attack(tower, target)
      end
    end
  end
end

function Game:applyStatMods(stats, mods)
  if not mods then
    return
  end
  if mods.damage then
    stats.damage = stats.damage * mods.damage
  end
  if mods.range then
    stats.range = stats.range * mods.range
  end
  if mods.attackSpeed then
    stats.rate = stats.rate / mods.attackSpeed
  end
  if mods.splash and stats.splash > 0 then
    stats.splash = stats.splash * mods.splash
  end
  if mods.splashAdd then
    stats.splash = stats.splash + mods.splashAdd
  end
  if mods.burnAdd then
    stats.burn = stats.burn + mods.burnAdd
  end
  if mods.slowAdd then
    stats.slow = stats.slow + mods.slowAdd
  end
  if mods.stunAdd then
    stats.stun = stats.stun + mods.stunAdd
  end
  if mods.chainAdd then
    stats.chain = stats.chain + mods.chainAdd
  end
  if mods.execute then
    stats.execute = math.max(stats.execute or 0, mods.execute)
  end
  if mods.bossDamage then
    stats.bossDamage = stats.bossDamage * mods.bossDamage
  end
  if mods.special then
    stats.special = mods.special
  end
end

function Game:towerStats(tower)
  local def = Data.towers[tower.typeId]
  local level = tower.level
  local stats = {
    range = def.range or 0,
    damage = def.damage or 0,
    rate = def.rate or 0,
    splash = def.splash or 0,
    burn = def.burn or 0,
    chain = def.chain or 0,
    slow = def.slow or 0,
    stun = def.stun or 0,
    income = def.income or 0,
    bossDamage = 1,
    execute = 0,
    special = nil,
    effectDuration = self.globalMods.effectDuration,
  }

  if def.offensive then
    stats.damage = stats.damage * (1 + (level - 1) * 0.56)
    stats.range = stats.range * (1 + (level - 1) * 0.08)
    stats.rate = stats.rate * math.max(0.58, 1 - (level - 1) * 0.1)
  else
    stats.income = stats.income * level
  end

  if self.difficultyKey == "normal" and stats.rate > 0 then
    stats.rate = stats.rate * 0.9
  end

  local terrain = Data.terrainById[tower.terrainId or ""]
  if terrain then
    self:applyStatMods(stats, terrain.mods)
  end

  local route = findRoute(tower.typeId, tower.upgradeRoute)
  if route then
    self:applyStatMods(stats, route.mods)
  end

  if def.offensive then
    self:applyStatMods(stats, {
      damage = self.globalMods.damage,
      range = self.globalMods.range,
      attackSpeed = self.globalMods.attackSpeed,
    })
    if def.class == "Bruxo" then
      stats.damage = stats.damage * self.globalMods.magicDamage
    end
    if stats.splash <= 0 and stats.chain <= 0 then
      stats.damage = stats.damage * self.globalMods.singleTargetDamage
    end
    if stats.splash > 0 then
      stats.splash = stats.splash * self.globalMods.areaRadius
    end
    stats.bossDamage = stats.bossDamage * self.globalMods.bossDamage
    stats.rate = math.max(0.08, stats.rate)
  end

  return stats
end

function Game:findTarget(tower)
  local stats = self:towerStats(tower)
  local best = nil
  local bestDist = -1
  for _, enemy in ipairs(self.enemies) do
    if not enemy.dead then
      local d = Utils.dist(tower.x, tower.y, enemy.x, enemy.y)
      if d <= stats.range and enemy.dist > bestDist then
        best = enemy
        bestDist = enemy.dist
      end
    end
  end
  return best
end

function Game:attackDamage(stats, enemy)
  local damage = stats.damage
  if enemy.typeId == "boss" or enemy.milestoneBoss then
    damage = damage * stats.bossDamage
  end
  if stats.execute and stats.execute > 0 and enemy.hp / enemy.maxHp <= stats.execute then
    damage = damage * 2
  end
  return damage
end

function Game:attack(tower, target)
  local def = Data.towers[tower.typeId]
  local stats = self:towerStats(tower)
  tower.cooldown = stats.rate
  tower.pulse = 0.2

  if def.attackKind == "lightning" or def.attackKind == "glitch" then
    self:chainAttack(tower, target, stats, tower.x, tower.y, def.attackKind)
    return
  end

  if def.attackKind == "sniper" or def.attackKind == "laser" then
    local color = def.attackKind == "laser" and "#8dfff1" or "#f4ffda"
    self:addLineEffect(tower.x, tower.y, target.x, target.y, color, 0.14, def.attackKind == "laser" and 5 or 3)
    self:damageEnemy(target, self:attackDamage(stats, target), tower, self:statusOpts(stats))
    self:addBurst(target.x, target.y, def.accent, def.attackKind == "laser" and 18 or 12)
    return
  end

  if def.attackKind == "slash" then
    self:slashAttack(tower, target, stats)
    return
  end

  local projectile = {
    id = self.nextProjectileId,
    typeId = tower.typeId,
    kind = def.attackKind or "bullet",
    x = tower.x,
    y = tower.y,
    targetId = target.id,
    sourceTowerId = tower.id,
    speed = def.projectileSpeed or 620,
    damage = stats.damage,
    splash = stats.splash,
    burn = stats.burn,
    slow = stats.slow,
    stun = stats.stun,
    effectDuration = stats.effectDuration,
    chain = stats.special == "storm_familiar" and math.max(2, stats.chain) or 0,
    bossDamage = stats.bossDamage,
    execute = stats.execute,
    color = def.accent,
    radius = def.projectileRadius or 5,
    angle = 0,
    spin = 0,
  }
  self.nextProjectileId = self.nextProjectileId + 1
  table.insert(self.projectiles, projectile)
end

function Game:statusOpts(stats)
  return {
    burn = stats.burn,
    slow = stats.slow,
    stun = stats.stun,
    effectDuration = stats.effectDuration,
  }
end

function Game:slashAttack(tower, target, stats)
  local def = Data.towers[tower.typeId]
  local radius = stats.splash or 0
  if radius > 0 then
    for _, enemy in ipairs(self.enemies) do
      if not enemy.dead and Utils.dist(target.x, target.y, enemy.x, enemy.y) <= radius then
        local falloff = 1 - Utils.dist(target.x, target.y, enemy.x, enemy.y) / (radius * 1.5)
        self:damageEnemy(enemy, self:attackDamage(stats, enemy) * math.max(0.35, falloff), tower, self:statusOpts(stats))
      end
    end
  else
    self:damageEnemy(target, self:attackDamage(stats, target), tower, self:statusOpts(stats))
  end
  local angle = atan2(target.y - tower.y, target.x - tower.x)
  self:addArcEffect(target.x, target.y, def.accent, math.max(30, radius + 10), angle - 1.1, angle + 1.1, 0.18)
end

function Game:chainAttack(tower, firstTarget, stats, startX, startY, kind)
  local hit = {}
  local current = firstTarget
  local ox, oy = startX, startY
  local count = math.max(1, stats.chain)
  for i = 1, count do
    if not current or current.dead then
      break
    end
    table.insert(hit, current)
    self:damageEnemy(current, self:attackDamage(stats, current) * (1 - (i - 1) * 0.14), tower, self:statusOpts(stats))
    local color = kind == "glitch" and "#eadbff" or "#b7f2ff"
    self:addLineEffect(ox, oy, current.x, current.y, color, 0.16, i == 1 and 4 or 3)
    self:addParticles(current.x, current.y, color, 4, 38, 0.32)

    ox, oy = current.x, current.y
    local nextTarget = nil
    local best = 9999
    for _, enemy in ipairs(self.enemies) do
      if not enemy.dead then
        local already = false
        for _, seen in ipairs(hit) do
          if seen == enemy then
            already = true
            break
          end
        end
        if not already then
          local d = Utils.dist(current.x, current.y, enemy.x, enemy.y)
          if d <= 96 and d < best then
            nextTarget = enemy
            best = d
          end
        end
      end
    end
    current = nextTarget
  end
end

function Game:updateProjectiles(dt)
  for _, projectile in ipairs(self.projectiles) do
    projectile.spin = (projectile.spin or 0) + dt * 12
    local target = self:findEnemyById(projectile.targetId)
    if not target or target.dead then
      projectile.done = true
    else
      local dx = target.x - projectile.x
      local dy = target.y - projectile.y
      local dist = math.sqrt(dx * dx + dy * dy)
      projectile.angle = atan2(dy, dx)
      if dist <= math.max(1, projectile.speed * dt) then
        projectile.x = target.x
        projectile.y = target.y
        projectile.done = true
        self:projectileHit(projectile, target)
      elseif dist > 0 then
        projectile.x = projectile.x + dx / dist * projectile.speed * dt
        projectile.y = projectile.y + dy / dist * projectile.speed * dt
      end
    end
  end

  local alive = {}
  for _, projectile in ipairs(self.projectiles) do
    if not projectile.done then
      table.insert(alive, projectile)
    end
  end
  self.projectiles = alive
end

function Game:projectileDamage(projectile, enemy)
  local damage = projectile.damage
  if enemy.typeId == "boss" or enemy.milestoneBoss then
    damage = damage * (projectile.bossDamage or 1)
  end
  if projectile.execute and projectile.execute > 0 and enemy.hp / enemy.maxHp <= projectile.execute then
    damage = damage * 2
  end
  return damage
end

function Game:projectileHit(projectile, target)
  local source = self:findTowerById(projectile.sourceTowerId)
  local color = projectile.color or "#f2f5e8"
  if projectile.splash and projectile.splash > 0 then
    local burstColor = projectile.kind == "ice" and "#b7efff" or projectile.kind == "fire" and "#ff9b4a" or projectile.kind == "rocket" and "#ffb35f" or projectile.kind == "smoke" and "#dde4c7" or color
    self:addBurst(target.x, target.y, burstColor, projectile.splash)
    self:addParticles(target.x, target.y, burstColor, projectile.kind == "rocket" and 14 or 8, projectile.splash, 0.42)
    for _, enemy in ipairs(self.enemies) do
      if not enemy.dead then
        local d = Utils.dist(target.x, target.y, enemy.x, enemy.y)
        if d <= projectile.splash then
          local falloff = 1 - d / (projectile.splash * 1.45)
          self:damageEnemy(enemy, self:projectileDamage(projectile, enemy) * math.max(0.28, falloff), source, {
            burn = projectile.burn,
            slow = projectile.slow,
            stun = projectile.stun,
            effectDuration = projectile.effectDuration,
          })
        end
      end
    end
  else
    self:damageEnemy(target, self:projectileDamage(projectile, target), source, {
      burn = projectile.burn,
      slow = projectile.slow,
      stun = projectile.stun,
      effectDuration = projectile.effectDuration,
    })
    self:addBurst(target.x, target.y, color, 16)
    self:addParticles(target.x, target.y, color, 5, 24, 0.28)
  end

  if projectile.chain and projectile.chain > 0 and source then
    local stats = self:towerStats(source)
    stats.chain = projectile.chain
    self:chainAttack(source, target, stats, target.x, target.y, "lightning")
  end
end

function Game:findEnemyById(id)
  for _, enemy in ipairs(self.enemies) do
    if enemy.id == id then
      return enemy
    end
  end
  return nil
end

function Game:findTowerById(id)
  if not id then
    return nil
  end
  for _, tower in ipairs(self.towers) do
    if tower.id == id then
      return tower
    end
  end
  return nil
end

function Game:selectedPlacedTower()
  return self:findTowerById(self.selectedPlacedTowerId)
end

function Game:damageEnemy(enemy, damage, sourceTower, opts)
  if enemy.dead or damage <= 0 then
    return
  end
  local dealt = math.min(enemy.hp, damage)
  enemy.hp = enemy.hp - damage
  if sourceTower then
    sourceTower.damageTotal = sourceTower.damageTotal + dealt
    sourceTower.damageRound = sourceTower.damageRound + dealt
  end
  local durationMult = (opts and opts.effectDuration) or 1
  if opts and opts.burn and opts.burn > 0 then
    enemy.burnTime = math.max(enemy.burnTime, 2.5 * durationMult)
    enemy.burnDps = math.max(enemy.burnDps, opts.burn)
    enemy.burnSourceId = sourceTower and sourceTower.id or enemy.burnSourceId
  end
  if opts and opts.slow and opts.slow > 0 then
    enemy.slowTime = math.max(enemy.slowTime, opts.slow * durationMult)
  end
  if opts and opts.stun and opts.stun > 0 then
    enemy.stunTime = math.max(enemy.stunTime, opts.stun * durationMult)
  end
  if enemy.hp <= 0 then
    self:killEnemy(enemy, sourceTower)
  end
end

function Game:killEnemy(enemy, sourceTower)
  if enemy.dead then
    return
  end
  local def = Data.enemies[enemy.typeId]
  enemy.dead = true
  self.kills = self.kills + 1
  if sourceTower then
    sourceTower.kills = sourceTower.kills + 1
  end
  local reward = math.floor(enemy.reward * self.difficulty.reward * self.globalMods.gold)
  local score = math.floor(enemy.score * self.difficulty.multiplier)
  self.gold = self.gold + reward
  self.score = self.score + score
  self:addEffect(enemy.x, enemy.y - 18, "+" .. score, "#f5d76e", 0.7)
  self:addBurst(enemy.x, enemy.y, def.color, def.boss and 58 or 24)

  if def.splits and enemy.dist < self.pathLength - 42 then
    self:spawnEnemy("crawler", math.max(0, enemy.dist - 12))
    self:spawnEnemy("crawler", math.max(0, enemy.dist - 24))
  end
end

function Game:cleanupEnemies()
  local alive = {}
  for _, enemy in ipairs(self.enemies) do
    if not enemy.dead then
      table.insert(alive, enemy)
    end
  end
  self.enemies = alive
end

function Game:checkWaveEnd()
  if self.screen == "wave" and #self.spawnQueue == 0 and #self.enemies == 0 then
    self:endWave()
  end
end

function Game:gameOver(reason)
  self.screen = "gameover"
  self.gameOverReason = reason or "Base invadida."
  local survivalBonus = math.floor((self.wave - 1) * 120 * self.difficulty.multiplier)
  self.score = self.score + survivalBonus
  self:awardAccountXp()
  self:addMessage("Base perdida. Bonus survival +" .. survivalBonus .. " pts.")
end

function Game:terrainAt(x, y)
  for _, terrain in ipairs(Data.terrains) do
    if shapeContains(terrain, x, y, 0) then
      return terrain.id
    end
  end
  return nil
end

function Game:onPath(x, y, radius)
  for _, seg in ipairs(self.pathSegments) do
    if Utils.distPointToSegment(x, y, seg.ax, seg.ay, seg.bx, seg.by) <= Data.rules.pathBlockRadius + radius then
      return true
    end
  end
  return false
end

function Game:placementInfo(x, y, typeId, ignoreTowerId)
  local def = Data.towers[typeId]
  local radius = (def and def.footprintRadius) or Data.rules.defaultFootprintRadius
  local bounds = Data.layout.buildBounds
  if x - radius < bounds.x or x + radius > bounds.x + bounds.w or y - radius < bounds.y or y + radius > bounds.y + bounds.h then
    return { valid = false, reason = "Fora da area util", terrainId = nil }
  end
  if self:onPath(x, y, radius) then
    return { valid = false, reason = "Muito perto do caminho", terrainId = nil }
  end
  if Utils.dist(x, y, Data.map.base.x, Data.map.base.y) <= Data.rules.baseBlockRadius + radius then
    return { valid = false, reason = "Area da base bloqueada", terrainId = nil }
  end
  if Utils.dist(x, y, Data.map.portal.x, Data.map.portal.y) <= Data.rules.portalBlockRadius + radius then
    return { valid = false, reason = "Portal bloqueado", terrainId = nil }
  end
  for _, zone in ipairs(Data.map.blockedZones or {}) do
    if shapeContains(zone, x, y, radius) then
      return { valid = false, reason = zone.label .. " bloqueia", terrainId = nil }
    end
  end
  for _, tower in ipairs(self.towers) do
    if tower.id ~= ignoreTowerId then
      local otherDef = Data.towers[tower.typeId]
      local otherRadius = otherDef.footprintRadius or Data.rules.defaultFootprintRadius
      if Utils.dist(x, y, tower.x, tower.y) < radius + otherRadius + 2 then
        return { valid = false, reason = "Colide com outra tropa", terrainId = nil }
      end
    end
  end
  return { valid = true, reason = "Valido", terrainId = self:terrainAt(x, y) }
end

function Game:createTower(typeId, x, y)
  local def = Data.towers[typeId]
  local info = self:placementInfo(x, y, typeId)
  local tower = {
    id = self.nextTowerId,
    typeId = typeId,
    x = x,
    y = y,
    level = 1,
    cooldown = 0,
    pulse = 0.35,
    anim = 0,
    terrainId = info.terrainId,
    upgradeRoute = nil,
    totalCost = def.cost,
    damageTotal = 0,
    damageRound = 0,
    kills = 0,
    goldGenerated = 0,
  }
  self.nextTowerId = self.nextTowerId + 1
  table.insert(self.towers, tower)
  self.selectedPlacedTowerId = tower.id
  return tower
end

function Game:placeTower(x, y)
  if self.screen ~= "planning" then
    self:addMessage("Construcao so e permitida no planejamento.")
    return
  end
  local typeId = self.selectedTower
  local def = Data.towers[typeId]
  if not def then
    return
  end
  if self.gold < def.cost then
    self:addMessage("Ouro insuficiente para " .. def.name .. ".")
    return
  end
  local info = self:placementInfo(x, y, typeId)
  if not info.valid then
    self:addMessage("Posicao invalida: " .. info.reason .. ".")
    return
  end
  self.gold = self.gold - def.cost
  self.totalSpent = self.totalSpent + def.cost
  local tower = self:createTower(typeId, x, y)
  local terrain = Data.terrainById[tower.terrainId or ""]
  self:addMessage(def.name .. " posicionado" .. (terrain and " no " .. terrain.label or "") .. ".")
end

function Game:sellTower(tower)
  if self.screen ~= "planning" then
    self:addMessage("Venda so e permitida no planejamento.")
    return
  end
  if not tower then
    self:addMessage("Nenhuma tropa selecionada.")
    return
  end
  local refund = math.floor(tower.totalCost * Data.rules.sellRefund)
  local name = Data.towers[tower.typeId].name
  self.gold = self.gold + refund
  for i, item in ipairs(self.towers) do
    if item.id == tower.id then
      table.remove(self.towers, i)
      break
    end
  end
  if self.selectedPlacedTowerId == tower.id then
    self.selectedPlacedTowerId = nil
  end
  self.moveFrom = nil
  self:addMessage(name .. " vendido por " .. money(refund) .. ".")
end

function Game:startMove(tower)
  if self.screen ~= "planning" then
    self:addMessage("Movimento so e permitido no planejamento.")
    return
  end
  if not tower then
    self:addMessage("Escolha uma tropa para mover.")
    return
  end
  self.action = "move"
  self.moveFrom = tower.id
  self.selectedPlacedTowerId = tower.id
  self:addMessage("Escolha uma nova posicao valida.")
end

function Game:moveTowerTo(x, y)
  local tower = self:findTowerById(self.moveFrom)
  if not tower then
    self.moveFrom = nil
    return
  end
  local info = self:placementInfo(x, y, tower.typeId, tower.id)
  if not info.valid then
    self:addMessage("Destino invalido: " .. info.reason .. ".")
    return
  end
  tower.x = x
  tower.y = y
  tower.terrainId = info.terrainId
  tower.pulse = 0.35
  self.moveFrom = nil
  self.action = "build"
  self:addMessage("Tropa reposicionada.")
end

function Game:towerAt(x, y)
  for i = #self.towers, 1, -1 do
    local tower = self.towers[i]
    local def = Data.towers[tower.typeId]
    local radius = (def.footprintRadius or Data.rules.defaultFootprintRadius) + 8
    if Utils.pointInCircle(x, y, tower.x, tower.y, radius) then
      return tower
    end
  end
  return nil
end

function Game:upgradeLevel(tower)
  if self.screen ~= "planning" then
    self:addMessage("Upgrades so sao comprados no planejamento.")
    return
  end
  if not tower then
    return
  end
  local def = Data.towers[tower.typeId]
  if tower.level >= MAX_LEVEL then
    self:addMessage(def.name .. " ja esta no nivel maximo.")
    return
  end
  local cost = math.floor(def.cost * tower.level * Data.rules.levelUpgradeCostMultiplier)
  if self.gold < cost then
    self:addMessage("Ouro insuficiente para nivel " .. tostring(tower.level + 1) .. ".")
    return
  end
  self.gold = self.gold - cost
  self.totalSpent = self.totalSpent + cost
  tower.level = tower.level + 1
  tower.totalCost = tower.totalCost + cost
  tower.pulse = 0.5
  self:addMessage(def.name .. " melhorado para nivel " .. tower.level .. ".")
end

function Game:buyTowerRoute(tower, routeId)
  if self.screen ~= "planning" then
    self:addMessage("Rotas so sao escolhidas no planejamento.")
    return
  end
  if not tower then
    return
  end
  local def = Data.towers[tower.typeId]
  if not def.offensive then
    self:addMessage("Farms usam apenas nivel; nao possuem rota ofensiva.")
    return
  end
  if tower.upgradeRoute then
    self:addMessage("Esta tropa ja escolheu uma rota.")
    return
  end
  local route = findRoute(tower.typeId, routeId)
  if not route then
    return
  end
  if self.gold < route.cost then
    self:addMessage("Ouro insuficiente para " .. route.name .. ".")
    return
  end
  self.gold = self.gold - route.cost
  self.totalSpent = self.totalSpent + route.cost
  tower.totalCost = tower.totalCost + route.cost
  tower.upgradeRoute = route.id
  tower.pulse = 0.55
  self:addMessage(def.name .. " escolheu a rota " .. route.name .. ".")
end

function Game:chooseTradeoffCards()
  local deck = Utils.copyList(Data.tradeoffCards)
  local choices = {}
  for _ = 1, math.min(3, #deck) do
    local index = love.math.random(1, #deck)
    table.insert(choices, deck[index])
    table.remove(deck, index)
  end
  return choices
end

function Game:applyTradeoffCard(card)
  if not card then
    return
  end
  local mods = card.modifiers or {}
  for key, value in pairs(mods) do
    if key == "baseMax" then
      self.maxBaseHp = self.maxBaseHp + value
      self.baseHp = self.baseHp + value
    elseif self.globalMods[key] then
      self.globalMods[key] = self.globalMods[key] * value
    end
  end
  table.insert(self.activeCards, card)
  self.cardChoices = nil
  self.screen = "planning"
  self.planningTimer = self.difficulty.planningTime or 0
  self:addMessage("Carta escolhida: " .. card.name .. ".")
end

function Game:addEffect(x, y, text, color, life)
  table.insert(self.effects, {
    kind = "text",
    x = x,
    y = y,
    text = text,
    color = color,
    life = life or 0.7,
    maxLife = life or 0.7,
  })
end

function Game:addBurst(x, y, color, radius)
  table.insert(self.effects, {
    kind = "burst",
    x = x,
    y = y,
    color = color,
    radius = radius,
    life = 0.38,
    maxLife = 0.38,
  })
end

function Game:addLineEffect(x1, y1, x2, y2, color, life, width)
  table.insert(self.effects, {
    kind = "line",
    x = x1,
    y = y1,
    x2 = x2,
    y2 = y2,
    width = width or 3,
    color = color,
    life = life,
    maxLife = life,
  })
end

function Game:addArcEffect(x, y, color, radius, a1, a2, life)
  table.insert(self.effects, {
    kind = "arc",
    x = x,
    y = y,
    color = color,
    radius = radius,
    a1 = a1,
    a2 = a2,
    life = life or 0.18,
    maxLife = life or 0.18,
  })
end

function Game:addParticles(x, y, color, count, spread, life)
  local maxSpeed = math.max(24, math.floor(spread or 60))
  for _ = 1, count do
    local angle = love.math.random() * math.pi * 2
    local speed = love.math.random(24, maxSpeed)
    table.insert(self.effects, {
      kind = "particle",
      x = x,
      y = y,
      vx = math.cos(angle) * speed,
      vy = math.sin(angle) * speed,
      radius = love.math.random(2, 5),
      color = color,
      life = life or 0.35,
      maxLife = life or 0.35,
    })
  end
end

function Game:updateEffects(dt)
  local alive = {}
  for _, effect in ipairs(self.effects or {}) do
    effect.life = effect.life - dt
    if effect.kind == "text" then
      effect.y = effect.y - 28 * dt
    elseif effect.kind == "particle" then
      effect.x = effect.x + effect.vx * dt
      effect.y = effect.y + effect.vy * dt
      effect.vx = effect.vx * (1 - math.min(0.9, dt * 3.2))
      effect.vy = effect.vy * (1 - math.min(0.9, dt * 3.2))
    end
    if effect.life > 0 then
      table.insert(alive, effect)
    end
  end
  self.effects = alive
end

function Game:mousemoved(x, y)
  self.mouseX = x
  self.mouseY = y
end

function Game:mousepressed(x, y, button)
  self.mouseX = x
  self.mouseY = y
  if button ~= 1 then
    return
  end
  if self.screen == "menu" then
    self:handleMenuClick(x, y)
    return
  end
  if self.screen == "gameover" then
    self:handleGameOverClick(x, y)
    return
  end
  if self.screen == "card" then
    self:handleCardClick(x, y)
    return
  end
  if self.paused then
    return
  end

  if self:handleLeftSidebarClick(x, y) then
    return
  end
  if self:handleRightSidebarClick(x, y) then
    return
  end
  if self:handleBottomButtonClick(x, y) then
    return
  end

  local tower = self:towerAt(x, y)
  if self.action == "sell" then
    self:sellTower(tower)
  elseif self.action == "move" then
    if self.moveFrom then
      self:moveTowerTo(x, y)
    elseif tower then
      self:startMove(tower)
    else
      self:addMessage("Escolha uma tropa para mover.")
    end
  elseif tower then
    self.selectedPlacedTowerId = tower.id
  else
    self:placeTower(x, y)
  end
end

function Game:keypressed(key)
  if key == "escape" or key == "p" then
    if self.screen ~= "menu" and self.screen ~= "gameover" and self.screen ~= "card" then
      self.paused = not self.paused
    end
    return
  end

  if self.paused then
    return
  end

  if self.screen == "menu" then
    local idx = tonumber(key)
    if idx and Data.classOrder[idx] then
      self.selectedClassKey = Data.classOrder[idx]
    elseif key == "return" or key == "space" then
      self:newRun("normal")
    end
    return
  end

  if self.screen == "gameover" then
    if key == "return" or key == "space" then
      self.screen = "menu"
    end
    return
  end

  if self.screen == "card" then
    local idx = tonumber(key)
    if idx and self.cardChoices and self.cardChoices[idx] then
      self:applyTradeoffCard(self.cardChoices[idx])
    end
    return
  end

  if key == "space" then
    self:startWave()
  elseif key == "m" then
    self.action = "move"
    self.moveFrom = nil
    self:addMessage("Modo mover: clique em uma tropa e depois no destino.")
  elseif key == "x" then
    self.action = "sell"
    self.moveFrom = nil
    self:addMessage("Modo vender: clique em uma tropa durante o planejamento.")
  elseif key == "b" then
    self.action = "build"
    self.moveFrom = nil
  elseif key == "tab" then
    self.speedIndex = self.speedIndex % #Data.speedOptions + 1
  elseif key == "f1" or key == "f2" or key == "f3" or key == "f4" then
    self.speedIndex = tonumber(key:sub(2, 2))
  else
    for _, typeId in ipairs(self.towerOrder or Data.towerOrder) do
      if key == Data.towers[typeId].key then
        self.selectedTower = typeId
        self.action = "build"
        self.moveFrom = nil
      end
    end
  end
end

function Game:handleMenuClick(x, y)
  for _, button in ipairs(self:getClassButtons()) do
    if Utils.pointInRect(x, y, button) then
      self.selectedClassKey = button.key
      return
    end
  end
  for _, button in ipairs(self:getMenuButtons()) do
    if Utils.pointInRect(x, y, button) then
      self:newRun(button.key)
      return
    end
  end
end

function Game:handleGameOverClick(x, y)
  local rect = { x = 522, y = 510, w = 236, h = 48 }
  if Utils.pointInRect(x, y, rect) then
    self.screen = "menu"
  end
end

function Game:handleCardClick(x, y)
  for i, rect in ipairs(self:getCardRects()) do
    if Utils.pointInRect(x, y, rect) and self.cardChoices and self.cardChoices[i] then
      self:applyTradeoffCard(self.cardChoices[i])
      return
    end
  end
end

function Game:handleLeftSidebarClick(x, y)
  for _, button in ipairs(self:getTowerButtons()) do
    if Utils.pointInRect(x, y, button) then
      self.selectedTower = button.typeId
      self.action = "build"
      self.moveFrom = nil
      return true
    end
  end
  return false
end

function Game:handleRightSidebarClick(x, y)
  local tower = self:selectedPlacedTower()
  if not tower then
    return false
  end
  for _, button in ipairs(self:getUpgradeButtons()) do
    if Utils.pointInRect(x, y, button) then
      if button.kind == "level" then
        self:upgradeLevel(tower)
      elseif button.kind == "route" then
        self:buyTowerRoute(tower, button.routeId)
      elseif button.kind == "move" then
        self:startMove(tower)
      elseif button.kind == "sell" then
        self:sellTower(tower)
      end
      return true
    end
  end
  return false
end

function Game:handleBottomButtonClick(x, y)
  for _, button in ipairs(self:getBottomButtons()) do
    if Utils.pointInRect(x, y, button) then
      if button.kind == "build" then
        self.action = "build"
        self.moveFrom = nil
      elseif button.kind == "sell" then
        self.action = "sell"
        self.moveFrom = nil
      elseif button.kind == "move" then
        self.action = "move"
        self.moveFrom = nil
      elseif button.kind == "start" then
        self:startWave()
      elseif button.kind == "speed" then
        self.speedIndex = button.index
      end
      return true
    end
  end
  return false
end

function Game:getClassButtons()
  local buttons = {}
  local x = 96
  local y = 188
  local w = 252
  local h = 78
  for i, key in ipairs(Data.classOrder) do
    table.insert(buttons, {
      x = x + (i - 1) * (w + 16),
      y = y,
      w = w,
      h = h,
      key = key,
    })
  end
  return buttons
end

function Game:getMenuButtons()
  local buttons = {}
  local x = 250
  local y = 320
  local w = 780
  local h = 58
  for i, key in ipairs(Data.difficultyOrder) do
    table.insert(buttons, {
      x = x,
      y = y + (i - 1) * 68,
      w = w,
      h = h,
      key = key,
    })
  end
  return buttons
end

function Game:getTowerButtons()
  local buttons = {}
  local panel = Data.layout.leftPanel
  local y = panel.y + 58
  for i, typeId in ipairs(self.towerOrder or Data.towerOrder) do
    table.insert(buttons, {
      x = panel.x + 10,
      y = y + (i - 1) * 84,
      w = panel.w - 20,
      h = 74,
      kind = "tower",
      typeId = typeId,
    })
  end
  return buttons
end

function Game:getBottomButtons()
  local buttons = {
    { x = 206, y = UI_Y + 18, w = 84, h = 42, kind = "build", label = "Construir" },
    { x = 300, y = UI_Y + 18, w = 74, h = 42, kind = "move", label = "Mover" },
    { x = 384, y = UI_Y + 18, w = 74, h = 42, kind = "sell", label = "Vender" },
    { x = 474, y = UI_Y + 18, w = 142, h = 42, kind = "start", label = self.screen == "planning" and "Iniciar" or "Rodada ativa" },
  }
  local x = 644
  for i, speed in ipairs(Data.speedOptions) do
    table.insert(buttons, { x = x + (i - 1) * 54, y = UI_Y + 18, w = 46, h = 42, kind = "speed", label = tostring(speed) .. "x", index = i })
  end
  return buttons
end

function Game:getUpgradeButtons()
  local tower = self:selectedPlacedTower()
  if not tower then
    return {}
  end
  local panel = Data.layout.rightPanel
  local buttons = {}
  table.insert(buttons, { x = panel.x + 14, y = panel.y + 274, w = 114, h = 34, kind = "move" })
  table.insert(buttons, { x = panel.x + 138, y = panel.y + 274, w = 114, h = 34, kind = "sell" })
  table.insert(buttons, { x = panel.x + 14, y = panel.y + 318, w = panel.w - 28, h = 38, kind = "level" })
  local def = Data.towers[tower.typeId]
  if def.offensive then
    local y = panel.y + 366
    for i, route in ipairs(Data.upgrades[tower.typeId] or {}) do
      table.insert(buttons, {
        x = panel.x + 14,
        y = y + (i - 1) * 42,
        w = panel.w - 28,
        h = 38,
        kind = "route",
        routeId = route.id,
      })
    end
  end
  return buttons
end

function Game:getCardRects()
  local rects = {}
  local w = 286
  local h = 246
  local y = 238
  local startX = (W - (w * 3 + 22 * 2)) / 2
  for i = 1, 3 do
    rects[i] = { x = startX + (i - 1) * (w + 22), y = y, w = w, h = h }
  end
  return rects
end

function Game:draw()
  if self.screen == "menu" then
    self:drawMenu()
    return
  end

  if self.paused then
    self:drawPauseShield()
    return
  end

  self:drawWorld()
  self:drawUI()

  if self.screen == "card" then
    self:drawTradeoffCards()
  elseif self.screen == "gameover" then
    self:drawGameOver()
  end
end

function Game:drawMenu()
  Utils.setColor("#101612")
  love.graphics.rectangle("fill", 0, 0, W, H)
  Utils.setColor("#16221b")
  love.graphics.rectangle("fill", 0, 0, W, H)
  self:drawMenuBackdrop()

  love.graphics.setFont(self.fonts.huge)
  Utils.setColor("#f2f5e8")
  love.graphics.printf("Voidline Defense", 0, 70, W, "center")
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#b9c8b5")
  love.graphics.printf("Escolha uma classe, depois a dificuldade da run.", 0, 126, W, "center")

  love.graphics.setFont(self.fonts.body)
  Utils.setColor("#f1c65b")
  local accountText = "Conta nivel " .. tostring(self.account.level) .. " | XP " .. tostring(math.floor(self.account.xp)) .. "/" .. tostring(self.account.nextLevelXp)
  love.graphics.printf(accountText, 0, 158, W, "center")

  for _, button in ipairs(self:getClassButtons()) do
    local class = Data.classes[button.key]
    local selected = self.selectedClassKey == button.key
    Utils.setColor(selected and "#243528" or "#1b271f", 0.96)
    love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 8, 8)
    Utils.setColor(selected and "#f1c65b" or class.color, 0.88)
    love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 8, 8)
    love.graphics.setFont(self.fonts.medium)
    Utils.setColor("#f2f5e8")
    love.graphics.print(class.key .. ". " .. class.label, button.x + 16, button.y + 12)
    love.graphics.setFont(self.fonts.small)
    Utils.setColor("#b9c8b5")
    love.graphics.printf(class.description, button.x + 16, button.y + 42, button.w - 32, "left")
  end

  for i, button in ipairs(self:getMenuButtons()) do
    local diff = Data.difficulties[button.key]
    local accent = i == 1 and "#7fc37b" or i == 2 and "#64b8d9" or i == 3 and "#f1c65b" or "#e36f64"
    Utils.setColor("#1b271f", 0.96)
    love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 8, 8)
    Utils.setColor(accent, 0.85)
    love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 8, 8)
    love.graphics.setFont(self.fonts.medium)
    Utils.setColor("#f2f5e8")
    love.graphics.print(diff.label, button.x + 20, button.y + 9)
    love.graphics.setFont(self.fonts.body)
    Utils.setColor("#b9c8b5")
    love.graphics.print(diff.description, button.x + 20, button.y + 34)
    Utils.setColor(accent)
    love.graphics.print("x" .. tostring(diff.multiplier) .. " score", button.x + button.w - 128, button.y + 20)
  end

  love.graphics.setFont(self.fonts.body)
  Utils.setColor("#d5decf")
  love.graphics.printf("No menu: 1-4 troca classe. No jogo: 1-5 seleciona defesa, Space inicia, M move, X vende, B constroi, F1-F4 velocidade.", 230, 622, 820, "center")
end

function Game:drawMenuBackdrop()
  for _, tree in ipairs(self.decor) do
    if tree.y < UI_Y then
      self:drawDecor(tree, 0.38)
    end
  end
  Utils.setColor("#2b342c", 0.5)
  love.graphics.setLineStyle("smooth")
  love.graphics.setLineWidth(46)
  self:drawPathPolyline(0, 0)
  love.graphics.setLineWidth(1)
end

function Game:drawWorld()
  Utils.setColor("#172019")
  love.graphics.rectangle("fill", 0, 0, W, H)
  Utils.setColor("#263d29")
  love.graphics.rectangle("fill", 0, 0, W, UI_Y)

  self:drawTerrainAreas()
  for _, tree in ipairs(self.decor) do
    if tree.y < UI_Y - 8 then
      self:drawDecor(tree, 1)
    end
  end
  self:drawBlockedZones()
  self:drawPath()
  self:drawVoidPortal()
  self:drawBase()
  self:drawPlacementPreview()
  self:drawEnemies()
  self:drawTowers()
  self:drawProjectiles()
  self:drawEffects()
end

function Game:drawDecor(tree, alpha)
  if tree.kind == "pine" then
    Utils.setColor(tree.shade > 0.45 and "#1f4223" or "#19351e", alpha)
    love.graphics.polygon("fill", tree.x, tree.y - tree.size, tree.x - tree.size * 0.55, tree.y + tree.size, tree.x + tree.size * 0.55, tree.y + tree.size)
    Utils.setColor("#142014", alpha)
    love.graphics.rectangle("fill", tree.x - 2, tree.y + tree.size * 0.42, 4, tree.size * 0.65)
  else
    Utils.setColor(tree.shade > 0.4 and "#304331" or "#202f22", alpha)
    love.graphics.ellipse("fill", tree.x, tree.y, tree.size, tree.size * 0.48)
  end
end

function Game:drawTerrainAreas()
  for _, terrain in ipairs(Data.terrains) do
    Utils.setColor(terrain.color, 0.24)
    if terrain.shape == "ellipse" then
      love.graphics.ellipse("fill", terrain.x, terrain.y, terrain.rx, terrain.ry)
      Utils.setColor(terrain.accent, 0.58)
      love.graphics.ellipse("line", terrain.x, terrain.y, terrain.rx, terrain.ry)
    elseif terrain.shape == "circle" then
      love.graphics.circle("fill", terrain.x, terrain.y, terrain.r)
      Utils.setColor(terrain.accent, 0.58)
      love.graphics.circle("line", terrain.x, terrain.y, terrain.r)
    end
    love.graphics.setFont(self.fonts.small)
    Utils.setColor("#edf8e4", 0.78)
    love.graphics.printf(terrain.label .. " | " .. terrain.bonusText, terrain.x - 95, terrain.y - 8, 190, "center")
  end
end

function Game:drawBlockedZones()
  for _, zone in ipairs(Data.map.blockedZones or {}) do
    Utils.setColor(zone.color or "#4a3a34", 0.55)
    if zone.shape == "circle" then
      love.graphics.circle("fill", zone.x, zone.y, zone.r)
      Utils.setColor("#1b1410", 0.65)
      love.graphics.circle("line", zone.x, zone.y, zone.r)
    elseif zone.shape == "ellipse" then
      love.graphics.ellipse("fill", zone.x, zone.y, zone.rx, zone.ry)
      Utils.setColor("#1b1410", 0.65)
      love.graphics.ellipse("line", zone.x, zone.y, zone.rx, zone.ry)
    end
  end
end

function Game:drawPathPolyline(dx, dy)
  dx = dx or 0
  dy = dy or 0
  for i = 1, #self.pathDrawPoints - 1 do
    local a = self.pathDrawPoints[i]
    local b = self.pathDrawPoints[i + 1]
    love.graphics.line(a.x + dx, a.y + dy, b.x + dx, b.y + dy)
  end
end

function Game:drawPath()
  love.graphics.setLineStyle("smooth")
  love.graphics.setLineJoin("miter")
  love.graphics.setLineWidth(76)
  Utils.setColor("#10130e", 0.48)
  self:drawPathPolyline(4, 5)
  for _, p in ipairs(self.pathDrawPoints) do
    love.graphics.circle("fill", p.x + 4, p.y + 5, 38)
  end

  love.graphics.setLineWidth(60)
  Utils.setColor("#6f5b37")
  self:drawPathPolyline(0, 0)
  for _, p in ipairs(self.pathDrawPoints) do
    love.graphics.circle("fill", p.x, p.y, 30)
  end

  love.graphics.setLineWidth(18)
  Utils.setColor("#8b7447", 0.72)
  self:drawPathPolyline(0, 0)

  love.graphics.setLineWidth(3)
  Utils.setColor("#c1a96a", 0.42)
  self:drawPathPolyline(0, 0)
  love.graphics.setLineWidth(1)
end

function Game:drawVoidPortal()
  local spawn = Data.map.portal
  local t = self.visualTime or 0
  Utils.setColor("#0b0713", 0.94)
  love.graphics.circle("fill", spawn.x, spawn.y, 48)
  Utils.setColor("#7b3fd1", 0.72)
  love.graphics.circle("line", spawn.x, spawn.y, 38 + math.sin(t * 3) * 3)
  Utils.setColor("#3f8bd1", 0.55)
  love.graphics.circle("line", spawn.x, spawn.y, 25 + math.cos(t * 4) * 4)
  Utils.setColor("#d7f7ff")
  love.graphics.circle("fill", spawn.x - 12, spawn.y - 5, 4)
  love.graphics.circle("fill", spawn.x + 12, spawn.y - 5, 4)
  love.graphics.setFont(self.fonts.tiny)
  Utils.setColor("#c9b7ff", 0.85)
  love.graphics.printf("Portal", spawn.x - 45, spawn.y + 48, 90, "center")
end

function Game:drawBase()
  local base = Data.map.base
  Utils.setColor("#10130f", 0.65)
  love.graphics.ellipse("fill", base.x - 8, base.y + 46, 58, 18)
  Utils.setColor("#18221c")
  love.graphics.rectangle("fill", base.x - 48, base.y - 80, 90, 160, 8, 8)
  Utils.setColor("#2f4b32")
  love.graphics.rectangle("fill", base.x - 38, base.y - 68, 70, 136, 8, 8)
  Utils.setColor("#88cf79")
  love.graphics.rectangle("fill", base.x - 50, base.y - 34, 96, 17, 4, 4)
  love.graphics.rectangle("fill", base.x - 50, base.y + 18, 96, 17, 4, 4)
  Utils.setColor("#161b16")
  love.graphics.rectangle("fill", base.x - 76, base.y - 8, 50, 16, 3, 3)
  Utils.setColor("#92e083")
  love.graphics.circle("fill", base.x - 82, base.y, 7)
  Utils.setColor("#bff2aa", 0.48)
  love.graphics.circle("line", base.x - 6, base.y, 54 + math.sin((self.visualTime or 0) * 2.5) * 2)
end

function Game:drawPlacementPreview()
  if self.screen ~= "planning" then
    return
  end
  local typeId = self.selectedTower
  local ignoreId = nil
  if self.action == "move" and self.moveFrom then
    local moving = self:findTowerById(self.moveFrom)
    if moving then
      typeId = moving.typeId
      ignoreId = moving.id
    end
  elseif self.action ~= "build" then
    return
  end
  local def = Data.towers[typeId]
  if not def then
    return
  end
  local x, y = self.mouseX or -1000, self.mouseY or -1000
  local info = self:placementInfo(x, y, typeId, ignoreId)
  local color = info.valid and "#82d779" or "#ff7d76"
  local radius = def.footprintRadius or Data.rules.defaultFootprintRadius
  Utils.setColor(color, 0.16)
  love.graphics.circle("fill", x, y, radius)
  Utils.setColor(color, 0.85)
  love.graphics.circle("line", x, y, radius)
  if def.offensive and def.range and def.range > 0 then
    Utils.setColor(color, 0.13)
    love.graphics.circle("fill", x, y, def.range)
    Utils.setColor(color, 0.36)
    love.graphics.circle("line", x, y, def.range)
  end
  Utils.setColor(def.color, 0.55)
  love.graphics.circle("fill", x, y, math.max(10, radius - 6))
  if not info.valid then
    love.graphics.setFont(self.fonts.tiny)
    Utils.setColor("#ffe0df")
    love.graphics.printf(info.reason, x - 60, y + radius + 8, 120, "center")
  end
end

function Game:drawTowers()
  for _, tower in ipairs(self.towers) do
    self:drawTower(tower)
  end
end

function Game:drawTower(tower)
  local def = Data.towers[tower.typeId]
  local x, y = tower.x, tower.y
  local selected = self.selectedPlacedTowerId == tower.id
  local pulse = tower.pulse or 0
  local stats = selected and self:towerStats(tower) or nil

  if selected and def.offensive then
    Utils.setColor("#f1c65b", 0.12)
    love.graphics.circle("fill", x, y, stats.range)
    Utils.setColor("#f1c65b", 0.32)
    love.graphics.circle("line", x, y, stats.range)
  end

  Utils.setColor("#050805", 0.32)
  love.graphics.ellipse("fill", x, y + 18, 26, 8)
  if selected or self.moveFrom == tower.id then
    Utils.setColor(self.moveFrom == tower.id and "#9de2ff" or "#f1c65b", 0.95)
    love.graphics.circle("line", x, y, (def.footprintRadius or 22) + 6 + pulse * 10)
  end

  self:drawTowerBody(def, x, y, pulse, 1)

  love.graphics.setFont(self.fonts.tiny)
  Utils.setColor("#101410", 0.82)
  love.graphics.rectangle("fill", x - 20, y + 24, 40, 16, 4, 4)
  Utils.setColor("#f4f7ee")
  love.graphics.printf("Nv " .. tower.level, x - 20, y + 26, 40, "center")
end

function Game:drawTowerBody(def, x, y, pulse, scale)
  scale = scale or 1
  pulse = pulse or 0
  local s = scale
  if def.style == "military" then
    Utils.setColor("#203823")
    love.graphics.rectangle("fill", x - 15 * s, y - 17 * s, 30 * s, 34 * s, 7 * s, 7 * s)
    Utils.setColor(def.color)
    love.graphics.rectangle("fill", x - 19 * s, y - 8 * s, 38 * s, 15 * s, 4 * s, 4 * s)
    Utils.setColor("#111711")
    love.graphics.rectangle("fill", x + 8 * s, y - 3 * s, 32 * s, 6 * s, 2 * s, 2 * s)
    Utils.setColor(def.accent)
    love.graphics.circle("fill", x + 42 * s, y, (4 + pulse * 12) * s)
  elseif def.style == "heavy" then
    Utils.setColor("#263526")
    love.graphics.rectangle("fill", x - 18 * s, y - 18 * s, 36 * s, 36 * s, 8 * s, 8 * s)
    Utils.setColor(def.color)
    love.graphics.rectangle("fill", x - 21 * s, y - 9 * s, 42 * s, 18 * s, 5 * s, 5 * s)
    Utils.setColor("#101410")
    love.graphics.rectangle("fill", x + 4 * s, y - 7 * s, 43 * s, 14 * s, 4 * s, 4 * s)
    Utils.setColor(def.accent)
    love.graphics.circle("line", x + 50 * s, y, (6 + pulse * 16) * s)
  elseif def.style == "magic" then
    Utils.setColor(def.color)
    love.graphics.polygon("fill", x, y - 24 * s, x - 19 * s, y + 19 * s, x + 19 * s, y + 19 * s)
    Utils.setColor("#351318")
    love.graphics.circle("fill", x, y - 7 * s, 13 * s)
    Utils.setColor(def.accent)
    love.graphics.circle("line", x, y + 2 * s, (24 + pulse * 18) * s)
    love.graphics.line(x + 15 * s, y - 18 * s, x + 28 * s, y - 34 * s)
    love.graphics.circle("fill", x + 30 * s, y - 36 * s, 5 * s)
  elseif def.style == "summoner" then
    Utils.setColor("#261133")
    love.graphics.circle("fill", x, y, 22 * s)
    Utils.setColor(def.color)
    love.graphics.circle("line", x, y, (25 + math.sin((self.visualTime or 0) * 4) * 3 + pulse * 12) * s)
    Utils.setColor(def.accent)
    love.graphics.circle("fill", x - 8 * s, y - 5 * s, 4 * s)
    love.graphics.circle("fill", x + 8 * s, y - 5 * s, 4 * s)
    love.graphics.polygon("fill", x, y + 3 * s, x - 8 * s, y + 14 * s, x + 8 * s, y + 14 * s)
  elseif def.style == "ninja" then
    Utils.setColor("#101410")
    love.graphics.circle("fill", x, y - 2 * s, 20 * s)
    Utils.setColor(def.color)
    love.graphics.polygon("fill", x, y - 26 * s, x - 20 * s, y - 2 * s, x - 10 * s, y + 20 * s, x + 10 * s, y + 20 * s, x + 20 * s, y - 2 * s)
    Utils.setColor(def.accent)
    love.graphics.line(x - 19 * s, y + 10 * s, x + 23 * s, y - 13 * s)
    love.graphics.line(x - 9 * s, y - 10 * s, x + 18 * s, y + 16 * s)
  elseif def.style == "virtual" then
    Utils.setColor("#17242a")
    love.graphics.rectangle("fill", x - 17 * s, y - 17 * s, 34 * s, 34 * s, 6 * s, 6 * s)
    Utils.setColor(def.color)
    love.graphics.rectangle("line", x - 22 * s, y - 22 * s, 44 * s, 44 * s, 6 * s, 6 * s)
    Utils.setColor(def.accent, 0.9)
    love.graphics.line(x - 20 * s, y + 10 * s, x + 20 * s, y - 4 * s)
    love.graphics.line(x - 16 * s, y - 5 * s, x + 18 * s, y + 12 * s)
    love.graphics.circle("fill", x, y - 18 * s, (5 + pulse * 12) * s)
  elseif def.style == "farm" then
    Utils.setColor("#2b2340")
    love.graphics.rectangle("fill", x - 19 * s, y - 14 * s, 38 * s, 32 * s, 6 * s, 6 * s)
    Utils.setColor(def.color)
    love.graphics.polygon("fill", x, y - 28 * s, x - 14 * s, y - 4 * s, x, y + 20 * s, x + 14 * s, y - 4 * s)
    Utils.setColor(def.accent, 0.8)
    love.graphics.circle("line", x, y - 2 * s, (22 + math.sin((self.visualTime or 0) * 3) * 2 + pulse * 10) * s)
  end
end

function Game:drawEnemies()
  table.sort(self.enemies, function(a, b)
    return a.y < b.y
  end)
  for _, enemy in ipairs(self.enemies) do
    self:drawEnemy(enemy)
  end
end

function Game:drawEnemy(enemy)
  local def = Data.enemies[enemy.typeId]
  local x, y = enemy.x, enemy.y
  local size = def.radius or 18
  local wobble = math.sin((self.visualTime or 0) * 5 + enemy.id) * 2

  Utils.setColor("#050408", 0.36)
  love.graphics.ellipse("fill", x, y + size * 0.72, size * 0.95, size * 0.24)
  Utils.setColor(def.color)
  love.graphics.circle("fill", x, y + wobble, size)
  Utils.setColor("#151025", 0.7)
  love.graphics.circle("fill", x - size * 0.28, y - size * 0.12, size * 0.45)
  Utils.setColor("#d7f7ff")
  love.graphics.circle("fill", x - size * 0.26, y - size * 0.14, math.max(2.5, size * 0.12))
  love.graphics.circle("fill", x + size * 0.28, y - size * 0.12, math.max(2.5, size * 0.12))

  if enemy.typeId == "herald" or enemy.typeId == "boss" then
    Utils.setColor("#f3b5ff", 0.45)
    love.graphics.circle("line", x, y, size + 12 + math.sin((self.visualTime or 0) * 4) * 3)
  end

  if enemy.stunTime > 0 then
    Utils.setColor("#ffffff", 0.72)
    love.graphics.circle("line", x, y, size + 9)
  elseif enemy.slowTime > 0 then
    Utils.setColor("#b7efff", 0.62)
    love.graphics.circle("line", x, y, size + 5)
  end
  if enemy.burnTime > 0 then
    Utils.setColor("#ff9b4a", 0.58)
    love.graphics.circle("line", x, y, size + 8)
  end

  local hpPct = Utils.clamp(enemy.hp / enemy.maxHp, 0, 1)
  Utils.setColor("#080908", 0.72)
  love.graphics.rectangle("fill", x - size, y - size - 13, size * 2, 5, 3, 3)
  Utils.setColor(def.boss and "#d775ff" or "#77d6ff")
  love.graphics.rectangle("fill", x - size, y - size - 13, size * 2 * hpPct, 5, 3, 3)
end

function Game:drawProjectiles()
  for _, projectile in ipairs(self.projectiles) do
    Utils.setColor(projectile.color)
    if projectile.kind == "shuriken" then
      love.graphics.push()
      love.graphics.translate(projectile.x, projectile.y)
      love.graphics.rotate(projectile.spin)
      love.graphics.setLineWidth(2)
      love.graphics.line(-projectile.radius, 0, projectile.radius, 0)
      love.graphics.line(0, -projectile.radius, 0, projectile.radius)
      love.graphics.setLineWidth(1)
      love.graphics.pop()
    elseif projectile.kind == "rocket" then
      love.graphics.push()
      love.graphics.translate(projectile.x, projectile.y)
      love.graphics.rotate(projectile.angle)
      Utils.setColor("#161410")
      love.graphics.rectangle("fill", -8, -4, 18, 8, 3, 3)
      Utils.setColor(projectile.color)
      love.graphics.polygon("fill", 10, 0, 2, -6, 2, 6)
      Utils.setColor("#ff9b4a", 0.7)
      love.graphics.circle("fill", -10, 0, 4)
      love.graphics.pop()
    elseif projectile.kind == "fire" or projectile.kind == "firewall" then
      Utils.setColor(projectile.kind == "firewall" and "#ff7d76" or "#ff9b4a", 0.75)
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius + math.sin(projectile.spin) * 2)
      Utils.setColor(projectile.color)
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius * 0.58)
    elseif projectile.kind == "ice" then
      Utils.setColor("#b7efff", 0.68)
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius + 2)
      Utils.setColor("#f2fbff")
      love.graphics.circle("line", projectile.x, projectile.y, projectile.radius + math.sin(projectile.spin) * 2)
    elseif projectile.kind == "familiar" then
      Utils.setColor("#2b1138", 0.9)
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius + 3)
      Utils.setColor(projectile.color)
      love.graphics.polygon("fill", projectile.x, projectile.y - 10, projectile.x - 8, projectile.y + 8, projectile.x + 8, projectile.y + 8)
    elseif projectile.kind == "smoke" then
      Utils.setColor("#dde4c7", 0.55)
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius + math.sin(projectile.spin) * 3)
    else
      love.graphics.circle("fill", projectile.x, projectile.y, projectile.radius)
    end
  end
end

function Game:drawEffects()
  for _, effect in ipairs(self.effects) do
    local alpha = Utils.clamp(effect.life / effect.maxLife, 0, 1)
    if effect.kind == "text" then
      love.graphics.setFont(self.fonts.small)
      Utils.setColor(effect.color, alpha)
      love.graphics.printf(effect.text, effect.x - 42, effect.y, 84, "center")
    elseif effect.kind == "burst" then
      Utils.setColor(effect.color, alpha * 0.65)
      love.graphics.circle("line", effect.x, effect.y, effect.radius * (1.05 - alpha * 0.35))
    elseif effect.kind == "line" then
      Utils.setColor(effect.color, alpha)
      love.graphics.setLineWidth(effect.width or 3)
      love.graphics.line(effect.x, effect.y, effect.x2, effect.y2)
      love.graphics.setLineWidth(1)
    elseif effect.kind == "arc" then
      Utils.setColor(effect.color, alpha)
      love.graphics.setLineWidth(5)
      love.graphics.arc("line", "open", effect.x, effect.y, effect.radius, effect.a1, effect.a2)
      love.graphics.setLineWidth(1)
    elseif effect.kind == "particle" then
      Utils.setColor(effect.color, alpha)
      love.graphics.circle("fill", effect.x, effect.y, effect.radius * alpha)
    end
  end
end

function Game:drawUI()
  self:drawTopHud()
  self:drawLeftSidebar()
  self:drawRightSidebar()
  self:drawBottomControls()
  self:drawMessages()
  self:drawBossBanner()
  self:drawTooltip()
end

function Game:drawTopHud()
  Utils.setColor("#0f1511", 0.88)
  love.graphics.rectangle("fill", 202, 14, 782, 58, 8, 8)
  Utils.setColor("#314234", 0.9)
  love.graphics.rectangle("line", 202, 14, 782, 58, 8, 8)

  love.graphics.setFont(self.fonts.body)
  Utils.setColor("#f2f5e8")
  love.graphics.print("Rodada " .. self.wave .. " | " .. self.difficulty.label .. " | " .. self.class.label, 216, 24)
  Utils.setColor("#f1c65b")
  love.graphics.print("Ouro " .. money(self.gold), 456, 24)
  Utils.setColor("#9fd2ff")
  love.graphics.print("Score " .. tostring(math.floor(self.score)), 576, 24)
  Utils.setColor("#d5decf")
  love.graphics.print("Vel " .. tostring(Data.speedOptions[self.speedIndex]) .. "x", 704, 24)

  local hpPct = Utils.clamp(self.baseHp / self.maxBaseHp, 0, 1)
  Utils.setColor("#101410")
  love.graphics.rectangle("fill", 216, 50, 300, 10, 4, 4)
  Utils.setColor(hpPct > 0.4 and "#82d779" or "#e36f64")
  love.graphics.rectangle("fill", 216, 50, 300 * hpPct, 10, 4, 4)
  Utils.setColor("#d5decf")
  love.graphics.print("Base " .. math.floor(self.baseHp) .. "/" .. self.maxBaseHp, 528, 46)

  local statusText
  if self.screen == "planning" then
    statusText = self.difficulty.infinitePlanning and "Planejamento livre" or "Planejamento: " .. math.max(0, math.ceil(self.planningTimer)) .. "s"
  elseif self.screen == "card" then
    statusText = "Escolha uma carta"
  else
    statusText = "Horda ativa: " .. tostring(#self.enemies) .. " no mapa"
  end
  Utils.setColor("#f2f5e8")
  love.graphics.print(statusText, 704, 46)

  if #self.activeCards > 0 then
    Utils.setColor("#d8b8ff")
    love.graphics.print("Cartas: " .. tostring(#self.activeCards), 870, 24)
  end
end

function Game:drawLeftSidebar()
  local panel = Data.layout.leftPanel
  Utils.setColor("#0f1511", 0.94)
  love.graphics.rectangle("fill", panel.x, panel.y, panel.w, panel.h, 8, 8)
  Utils.setColor(self.class.color, 0.85)
  love.graphics.rectangle("line", panel.x, panel.y, panel.w, panel.h, 8, 8)
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f2f5e8")
  love.graphics.print("Construcao", panel.x + 14, panel.y + 14)
  love.graphics.setFont(self.fonts.small)
  Utils.setColor("#b9c8b5")
  love.graphics.print(self.class.label, panel.x + 14, panel.y + 38)

  for _, button in ipairs(self:getTowerButtons()) do
    self:drawTowerButton(button)
  end
end

function Game:drawTowerButton(button)
  local def = Data.towers[button.typeId]
  local selected = self.action == "build" and self.selectedTower == button.typeId
  local poor = self.gold < def.cost
  local hovered = Utils.pointInRect(self.mouseX or -1000, self.mouseY or -1000, button)
  Utils.setColor(selected and "#273c2a" or hovered and "#223021" or "#1a251d", 1)
  love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 7, 7)
  Utils.setColor(selected and "#f1c65b" or poor and "#e36f64" or "#3c4e40", 0.95)
  love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 7, 7)

  Utils.setColor("#0b0f0c", 0.72)
  love.graphics.circle("fill", button.x + 30, button.y + 36, 24)
  self:drawTowerBody(def, button.x + 30, button.y + 37, 0, 0.55)
  love.graphics.setFont(self.fonts.body)
  Utils.setColor(poor and "#ffb1ad" or "#f4f7ee")
  love.graphics.print(def.name, button.x + 60, button.y + 12)
  love.graphics.setFont(self.fonts.tiny)
  Utils.setColor("#b9c8b5")
  love.graphics.print(def.role, button.x + 60, button.y + 33)
  Utils.setColor(poor and "#ff887d" or "#f1c65b")
  love.graphics.print(money(def.cost), button.x + 60, button.y + 53)
end

function Game:drawRightSidebar()
  local panel = Data.layout.rightPanel
  Utils.setColor("#0f1511", 0.94)
  love.graphics.rectangle("fill", panel.x, panel.y, panel.w, panel.h, 8, 8)
  Utils.setColor("#314234", 0.9)
  love.graphics.rectangle("line", panel.x, panel.y, panel.w, panel.h, 8, 8)

  local tower = self:selectedPlacedTower()
  if not tower then
    self:drawEmptyInspector(panel)
    return
  end

  local def = Data.towers[tower.typeId]
  local stats = self:towerStats(tower)
  local terrain = Data.terrainById[tower.terrainId or ""]
  local route = findRoute(tower.typeId, tower.upgradeRoute)

  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f2f5e8")
  love.graphics.print(def.name, panel.x + 14, panel.y + 14)
  love.graphics.setFont(self.fonts.small)
  Utils.setColor(def.color)
  love.graphics.print(def.class .. " | Nivel " .. tower.level, panel.x + 14, panel.y + 40)
  Utils.setColor("#b9c8b5")
  love.graphics.printf(def.summary, panel.x + 14, panel.y + 62, panel.w - 28, "left")

  local y = panel.y + 102
  love.graphics.setFont(self.fonts.tiny)
  self:drawInspectorLine("Custo base", money(def.cost), panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Rota", route and route.name or "Nao escolhida", panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Terreno", terrain and terrain.label or "Neutro", panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Bonus terreno", terrain and terrain.bonusText or "Nenhum", panel.x + 14, y)
  y = y + 23

  if def.offensive then
    self:drawInspectorLine("Dano", tostring(math.floor(stats.damage + 0.5)), panel.x + 14, y)
    y = y + 17
    self:drawInspectorLine("Vel. ataque", attacksPerSecond(stats.rate), panel.x + 14, y)
    y = y + 17
    self:drawInspectorLine("Alcance", tostring(math.floor(stats.range + 0.5)), panel.x + 14, y)
    y = y + 17
    local effects = {}
    if stats.splash > 0 then
      table.insert(effects, "Area " .. math.floor(stats.splash + 0.5))
    end
    if stats.chain > 0 then
      table.insert(effects, "Corrente " .. stats.chain)
    end
    if stats.slow > 0 then
      table.insert(effects, "Lentidao " .. string.format("%.1fs", stats.slow * stats.effectDuration))
    end
    if stats.stun > 0 then
      table.insert(effects, "Stun " .. string.format("%.1fs", stats.stun * stats.effectDuration))
    end
    if stats.burn > 0 then
      table.insert(effects, "Dano tempo")
    end
    self:drawInspectorLine("Efeitos", #effects > 0 and table.concat(effects, ", ") or "Nenhum", panel.x + 14, y)
  else
    self:drawInspectorLine("Geracao", money(stats.income) .. "/rodada", panel.x + 14, y)
    y = y + 17
    self:drawInspectorLine("Comportamento", "Farm sem ataque", panel.x + 14, y)
  end

  y = panel.y + 220
  self:drawInspectorLine("Dano total", tostring(math.floor(tower.damageTotal + 0.5)), panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Dano rodada", tostring(math.floor(tower.damageRound + 0.5)), panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Eliminacoes", tostring(tower.kills), panel.x + 14, y)
  y = y + 17
  self:drawInspectorLine("Ouro gerado", money(tower.goldGenerated), panel.x + 14, y)

  self:drawUpgradeButtons(tower)
end

function Game:drawInspectorLine(label, value, x, y)
  love.graphics.setFont(self.fonts.tiny)
  Utils.setColor("#8fa18f")
  love.graphics.print(label .. ":", x, y)
  Utils.setColor("#f2f5e8")
  love.graphics.printf(value, x + 78, y, 168, "left")
end

function Game:drawEmptyInspector(panel)
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f2f5e8")
  love.graphics.print("Inspecao", panel.x + 14, panel.y + 14)
  love.graphics.setFont(self.fonts.small)
  Utils.setColor("#b9c8b5")
  love.graphics.printf("Clique em uma tropa posicionada para ver atributos, terreno, rota de upgrade e metricas individuais.", panel.x + 14, panel.y + 48, panel.w - 28, "left")
  local def = Data.towers[self.selectedTower]
  if def then
    Utils.setColor(def.color, 0.18)
    love.graphics.rectangle("fill", panel.x + 14, panel.y + 140, panel.w - 28, 92, 7, 7)
    Utils.setColor(def.color, 0.9)
    love.graphics.rectangle("line", panel.x + 14, panel.y + 140, panel.w - 28, 92, 7, 7)
    love.graphics.setFont(self.fonts.body)
    Utils.setColor("#f2f5e8")
    love.graphics.print("Selecionado: " .. def.name, panel.x + 26, panel.y + 154)
    love.graphics.setFont(self.fonts.small)
    Utils.setColor("#b9c8b5")
    love.graphics.printf(def.summary, panel.x + 26, panel.y + 178, panel.w - 52, "left")
    Utils.setColor("#f1c65b")
    love.graphics.print("Custo " .. money(def.cost), panel.x + 26, panel.y + 210)
  end
end

function Game:drawUpgradeButtons(tower)
  local def = Data.towers[tower.typeId]
  for _, button in ipairs(self:getUpgradeButtons()) do
    if button.kind == "move" or button.kind == "sell" then
      local active = button.kind == "move" and self.action == "move"
      Utils.setColor(active and "#253c47" or "#1a251d", self.screen == "planning" and 1 or 0.48)
      love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 6, 6)
      Utils.setColor(active and "#9de2ff" or "#3c4e40")
      love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 6, 6)
      love.graphics.setFont(self.fonts.small)
      Utils.setColor("#f2f5e8")
      love.graphics.printf(button.kind == "move" and "Mover" or "Vender", button.x, button.y + 9, button.w, "center")
    elseif button.kind == "level" then
      local cost = math.floor(def.cost * tower.level * Data.rules.levelUpgradeCostMultiplier)
      local locked = tower.level >= MAX_LEVEL
      local poor = self.gold < cost
      Utils.setColor(locked and "#202720" or "#1a251d", locked and 0.58 or 1)
      love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 6, 6)
      Utils.setColor(locked and "#536153" or poor and "#e36f64" or "#f1c65b", 0.9)
      love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 6, 6)
      love.graphics.setFont(self.fonts.small)
      Utils.setColor("#f2f5e8")
      local label = locked and "Nivel maximo" or "Melhorar nivel: " .. money(cost)
      love.graphics.printf(label, button.x, button.y + 10, button.w, "center")
    elseif button.kind == "route" then
      local route = findRoute(tower.typeId, button.routeId)
      local chosen = tower.upgradeRoute == route.id
      local locked = tower.upgradeRoute and not chosen
      local poor = self.gold < route.cost
      Utils.setColor(chosen and "#273c2a" or locked and "#202720" or "#1a251d", locked and 0.54 or 1)
      love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 6, 6)
      Utils.setColor(chosen and "#82d779" or locked and "#536153" or poor and "#e36f64" or "#9de2ff", 0.9)
      love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 6, 6)
      love.graphics.setFont(self.fonts.tiny)
      Utils.setColor("#f2f5e8")
      love.graphics.print(route.name, button.x + 8, button.y + 5)
      Utils.setColor("#b9c8b5")
      local text = chosen and "Escolhida" or locked and "Bloqueada" or route.effect .. " | " .. money(route.cost)
      love.graphics.printf(text, button.x + 8, button.y + 20, button.w - 16, "left")
    end
  end
end

function Game:drawBottomControls()
  Utils.setColor("#0f1511", 0.96)
  love.graphics.rectangle("fill", 0, UI_Y, W, H - UI_Y)
  Utils.setColor("#2f3c32")
  love.graphics.line(0, UI_Y, W, UI_Y)

  for _, button in ipairs(self:getBottomButtons()) do
    local active = (button.kind == "build" and self.action == "build") or (button.kind == "move" and self.action == "move") or (button.kind == "sell" and self.action == "sell") or (button.kind == "speed" and self.speedIndex == button.index)
    local disabled = button.kind == "start" and self.screen ~= "planning"
    Utils.setColor(active and "#273c2a" or "#1a251d", disabled and 0.5 or 1)
    love.graphics.rectangle("fill", button.x, button.y, button.w, button.h, 7, 7)
    Utils.setColor(active and "#f1c65b" or "#3c4e40", disabled and 0.55 or 1)
    love.graphics.rectangle("line", button.x, button.y, button.w, button.h, 7, 7)
    love.graphics.setFont(self.fonts.small)
    Utils.setColor("#f2f5e8", disabled and 0.65 or 1)
    love.graphics.printf(button.label, button.x, button.y + 13, button.w, "center")
  end

  love.graphics.setFont(self.fonts.tiny)
  Utils.setColor("#9fb09d")
  love.graphics.print("F1-F4 ou Tab alteram velocidade. Space inicia rodada.", 206, UI_Y + 70)
end

function Game:drawMessages()
  local x = 828
  local y = UI_Y + 18
  local w = 158
  Utils.setColor("#101410", 0.76)
  love.graphics.rectangle("fill", x, y, w, 76, 8, 8)
  love.graphics.setFont(self.fonts.tiny)
  for i = 1, math.min(4, #self.messageLog) do
    Utils.setColor(i == 1 and "#f2f5e8" or "#aebcae")
    love.graphics.printf(self.messageLog[i], x + 8, y + 8 + (i - 1) * 16, w - 16, "left")
  end
end

function Game:drawBossBanner()
  local boss = nil
  for _, enemy in ipairs(self.enemies or {}) do
    if enemy.typeId == "boss" then
      boss = enemy
      break
    end
  end
  if not boss and (self.bossAlertTimer or 0) <= 0 then
    return
  end
  local alpha = boss and 1 or Utils.clamp((self.bossAlertTimer or 0) / 4.2, 0, 1)
  Utils.setColor("#1b071f", 0.72 * alpha)
  love.graphics.rectangle("fill", 360, 88, 560, 58, 8, 8)
  Utils.setColor("#d775ff", 0.9 * alpha)
  love.graphics.rectangle("line", 360, 88, 560, 58, 8, 8)
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f6e7ff", alpha)
  love.graphics.printf("CHEFE DO VAZIO SE APROXIMA", 360, 98, 560, "center")
  if boss then
    local pctHp = Utils.clamp(boss.hp / boss.maxHp, 0, 1)
    Utils.setColor("#09060c", 0.85)
    love.graphics.rectangle("fill", 392, 128, 496, 8, 4, 4)
    Utils.setColor("#d775ff", 0.95)
    love.graphics.rectangle("fill", 392, 128, 496 * pctHp, 8, 4, 4)
  end
end

function Game:drawTooltip()
  for _, button in ipairs(self:getTowerButtons()) do
    if Utils.pointInRect(self.mouseX or -1000, self.mouseY or -1000, button) then
      self:drawTowerTooltip(Data.towers[button.typeId], button.x + button.w + 10, button.y)
      return
    end
  end
end

function Game:drawTowerTooltip(def, x, y)
  local w = 282
  local h = 184
  y = math.min(y, UI_Y - h - 6)
  Utils.setColor("#0c120f", 0.96)
  love.graphics.rectangle("fill", x, y, w, h, 8, 8)
  Utils.setColor(def.color, 0.92)
  love.graphics.rectangle("line", x, y, w, h, 8, 8)
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f2f5e8")
  love.graphics.print(def.name, x + 14, y + 12)
  love.graphics.setFont(self.fonts.small)
  Utils.setColor("#b9c8b5")
  love.graphics.printf(def.summary, x + 14, y + 38, w - 28, "left")
  love.graphics.setFont(self.fonts.tiny)
  local lineY = y + 78
  self:drawTooltipLine("Funcao", def.role, x + 14, lineY)
  lineY = lineY + 17
  self:drawTooltipLine("Custo", money(def.cost), x + 14, lineY)
  lineY = lineY + 17
  self:drawTooltipLine("Dano", tostring(def.damage or 0), x + 14, lineY)
  lineY = lineY + 17
  self:drawTooltipLine("Velocidade", attacksPerSecond(def.rate), x + 14, lineY)
  lineY = lineY + 17
  self:drawTooltipLine("Alcance", tostring(def.range or 0), x + 14, lineY)
  lineY = lineY + 17
  self:drawTooltipLine("Tipo", def.damageType or "Fisico", x + 14, lineY)
  Utils.setColor("#d5decf")
  love.graphics.printf(def.special or "Sem efeito especial.", x + 14, y + 160, w - 28, "left")
end

function Game:drawTooltipLine(label, value, x, y)
  Utils.setColor("#8fa18f")
  love.graphics.print(label .. ":", x, y)
  Utils.setColor("#f2f5e8")
  love.graphics.print(value, x + 78, y)
end

function Game:drawTradeoffCards()
  Utils.setColor("#050705", 0.78)
  love.graphics.rectangle("fill", 0, 0, W, H)
  love.graphics.setFont(self.fonts.title)
  Utils.setColor("#f2f5e8")
  love.graphics.printf("Escolha uma carta de tradeoff", 0, 156, W, "center")
  love.graphics.setFont(self.fonts.body)
  Utils.setColor("#b9c8b5")
  love.graphics.printf("A vantagem e a desvantagem duram ate o fim da run.", 0, 194, W, "center")

  for i, rect in ipairs(self:getCardRects()) do
    local card = self.cardChoices and self.cardChoices[i]
    if card then
      local hover = Utils.pointInRect(self.mouseX or -1000, self.mouseY or -1000, rect)
      Utils.setColor(hover and "#202c25" or "#141d18", 0.98)
      love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h, 8, 8)
      Utils.setColor(hover and "#f1c65b" or "#7d8f7d", 0.95)
      love.graphics.rectangle("line", rect.x, rect.y, rect.w, rect.h, 8, 8)
      love.graphics.setFont(self.fonts.medium)
      Utils.setColor("#f2f5e8")
      love.graphics.printf(card.name, rect.x + 16, rect.y + 18, rect.w - 32, "center")
      love.graphics.setFont(self.fonts.small)
      Utils.setColor("#b9c8b5")
      love.graphics.printf(card.description, rect.x + 18, rect.y + 56, rect.w - 36, "center")
      Utils.setColor("#82d779")
      love.graphics.printf(card.advantage, rect.x + 18, rect.y + 116, rect.w - 36, "left")
      Utils.setColor("#ff887d")
      love.graphics.printf(card.drawback, rect.x + 18, rect.y + 166, rect.w - 36, "left")
      Utils.setColor("#f1c65b")
      love.graphics.printf(tostring(i), rect.x + rect.w - 36, rect.y + rect.h - 34, 20, "center")
    end
  end
end

function Game:drawGameOver()
  Utils.setColor("#050705", 0.82)
  love.graphics.rectangle("fill", 0, 0, W, H)
  love.graphics.setFont(self.fonts.huge)
  Utils.setColor("#ff887d")
  love.graphics.printf("Base invadida", 0, 212, W, "center")
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#f2f5e8")
  love.graphics.printf(self.gameOverReason or "Base perdida.", 0, 276, W, "center")
  love.graphics.printf("Rodadas sobrevividas: " .. tostring(math.max(0, self.wave - 1)), 0, 318, W, "center")
  love.graphics.printf("Pontuacao final: " .. tostring(math.floor(self.score)), 0, 352, W, "center")
  love.graphics.printf("Abates: " .. self.kills .. " | Classe: " .. self.class.label .. " | Dificuldade: " .. self.difficulty.label, 0, 386, W, "center")
  love.graphics.printf("XP da conta: +" .. tostring(self.xpGained or 0) .. " | Nivel " .. tostring(self.account.level), 0, 420, W, "center")

  Utils.setColor("#1e2c22")
  love.graphics.rectangle("fill", 522, 510, 236, 48, 8, 8)
  Utils.setColor("#f1c65b")
  love.graphics.rectangle("line", 522, 510, 236, 48, 8, 8)
  love.graphics.setFont(self.fonts.body)
  Utils.setColor("#f2f5e8")
  love.graphics.printf("Voltar ao menu", 522, 526, 236, "center")
end

function Game:drawPauseShield()
  Utils.setColor("#080b09")
  love.graphics.rectangle("fill", 0, 0, W, H)
  for i = -80, W, 42 do
    Utils.setColor("#142018", 0.75)
    love.graphics.line(i, 0, i + 280, H)
  end
  love.graphics.setFont(self.fonts.huge)
  Utils.setColor("#f2f5e8")
  love.graphics.printf("Pausado", 0, 284, W, "center")
  love.graphics.setFont(self.fonts.medium)
  Utils.setColor("#b9c8b5")
  love.graphics.printf("A tela foi ocultada para evitar leitura tatica. Pressione P ou Esc para voltar.", 0, 348, W, "center")
end

return Game
