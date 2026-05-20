local Utils = {}

function Utils.clamp(value, low, high)
  if value < low then
    return low
  end
  if value > high then
    return high
  end
  return value
end

function Utils.dist(ax, ay, bx, by)
  local dx = bx - ax
  local dy = by - ay
  return math.sqrt(dx * dx + dy * dy)
end

function Utils.lerp(a, b, t)
  return a + (b - a) * t
end

function Utils.pointInRect(px, py, rect)
  return px >= rect.x and px <= rect.x + rect.w and py >= rect.y and py <= rect.y + rect.h
end

function Utils.pointInCircle(px, py, cx, cy, radius)
  return Utils.dist(px, py, cx, cy) <= radius
end

function Utils.pointInEllipse(px, py, cx, cy, rx, ry)
  if rx <= 0 or ry <= 0 then
    return false
  end
  local dx = (px - cx) / rx
  local dy = (py - cy) / ry
  return dx * dx + dy * dy <= 1
end

function Utils.distPointToSegment(px, py, ax, ay, bx, by)
  local vx = bx - ax
  local vy = by - ay
  local wx = px - ax
  local wy = py - ay
  local lenSq = vx * vx + vy * vy
  if lenSq <= 0 then
    return Utils.dist(px, py, ax, ay)
  end
  local t = (wx * vx + wy * vy) / lenSq
  t = Utils.clamp(t, 0, 1)
  local cx = ax + vx * t
  local cy = ay + vy * t
  return Utils.dist(px, py, cx, cy)
end

function Utils.copyList(list)
  local result = {}
  for i = 1, #list do
    result[i] = list[i]
  end
  return result
end

function Utils.round(value)
  return math.floor(value + 0.5)
end

function Utils.color(hex, alpha)
  hex = hex:gsub("#", "")
  local r = tonumber(hex:sub(1, 2), 16) / 255
  local g = tonumber(hex:sub(3, 4), 16) / 255
  local b = tonumber(hex:sub(5, 6), 16) / 255
  return r, g, b, alpha or 1
end

function Utils.setColor(hex, alpha)
  love.graphics.setColor(Utils.color(hex, alpha))
end

function Utils.drawText(text, x, y, size, color, align, width)
  local font = love.graphics.newFont(size)
  love.graphics.setFont(font)
  if color then
    Utils.setColor(color)
  end
  if width then
    love.graphics.printf(text, x, y, width, align or "left")
  else
    love.graphics.print(text, x, y)
  end
end

function Utils.formatNumber(value)
  return tostring(math.floor(value + 0.5))
end

return Utils
