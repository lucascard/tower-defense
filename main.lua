local Game = require("src.game")

local BASE_W = 1280
local BASE_H = 720

local function viewport()
  local ww, wh = love.graphics.getDimensions()
  local scale = math.min(ww / BASE_W, wh / BASE_H)
  local ox = math.floor((ww - BASE_W * scale) / 2)
  local oy = math.floor((wh - BASE_H * scale) / 2)
  return scale, ox, oy
end

local function toGameMouse(x, y)
  local scale, ox, oy = viewport()
  return (x - ox) / scale, (y - oy) / scale
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  Game.load()
end

function love.update(dt)
  Game:update(dt)
end

function love.draw()
  love.graphics.clear(0.02, 0.03, 0.025, 1)
  local scale, ox, oy = viewport()
  love.graphics.push()
  love.graphics.translate(ox, oy)
  love.graphics.scale(scale, scale)
  Game:draw()
  love.graphics.pop()
end

function love.mousepressed(x, y, button)
  local gx, gy = toGameMouse(x, y)
  if gx >= 0 and gx <= BASE_W and gy >= 0 and gy <= BASE_H then
    Game:mousepressed(gx, gy, button)
  end
end

function love.mousemoved(x, y)
  local gx, gy = toGameMouse(x, y)
  Game:mousemoved(gx, gy)
end

function love.keypressed(key)
  if key == "f11" or (key == "return" and (love.keyboard.isDown("lalt") or love.keyboard.isDown("ralt"))) then
    love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
    return
  end
  Game:keypressed(key)
end
