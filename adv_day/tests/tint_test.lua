-- The colour of each hour and where it goes (src/Tint.lua, src/Sky.lua): run
-- from the repository's root with luajit adv_day/tests/tint_test.lua.
package.path = "./?.lua;" .. package.path
local Parts = require("adv_day.src.Parts")
local Sky = require("adv_day.src.Sky")
local Tint = require("adv_day.src.Tint")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local function at(hour, minute)
  return ("%.3f %.3f %.3f"):format(Tint.at(Parts.STARTS, hour * 3600 + (minute or 0) * 60))
end
local function color(name) return ("%.3f %.3f %.3f"):format(unpack(Tint.COLORS[name])) end

-- Each part has its colour from its start to its last half hour.
for _, part in ipairs(Parts.STARTS) do
  check(at(part.hour) == color(part.name), part.name .. " starts in its colour")
end
check(at(12) == "1.000 1.000 1.000", "noon is the game's own colours")
check(at(17, 30) == color("day") and at(19, 30) == color("evening"), "still their own with half an hour left")
check(at(0) == color("night") and at(3, 30) == color("night"), "after midnight it is still night")

-- The blend: half way at a quarter to, and never a jump.
check(at(17, 45) == "1.000 0.870 0.790", "17:45 is half way to the evening: " .. at(17, 45))
check(at(3, 45) == "0.710 0.700 0.830", "3:45 is half way to the morning: " .. at(3, 45))
local worst, last = 0, { Tint.at(Parts.STARTS, 24 * 3600 - 60) }
for second = 0, 24 * 3600 - 60, 60 do
  local now = { Tint.at(Parts.STARTS, second) }
  for i = 1, 3 do worst = math.max(worst, math.abs(now[i] - last[i])) end
  last = now
end
check(worst < 0.03, ("no jump from a minute to the next: %.3f"):format(worst))

-- Where: a fake engine and a canvas that counts.
local painted, map, claimed, now = 0, { mapType = 1 }, nil, { 0.5, 0.5, 0.5 }
local graphics = setmetatable({
  getCanvas = function() return nil end,
  getDimensions = function() return 240, 160 end,
  rectangle = function() painted = painted + 1 end,
}, { __index = function() return function() end end })
local engine = {
  FieldView = { draw = function() end }, FieldWeather = { draw = function() end },
  Map = { currentDef = function() return map end }, Pipelines = { worldPipeline = function() return claimed end },
}
Sky.install(engine, graphics, function() return unpack(now) end)
local function paints(draw)
  painted = 0
  draw()
  return painted
end
local function weather() engine.FieldWeather.draw(0, 0, 240, 160) end
local function people() engine.FieldView.draw(nil, 240, 160, { actorsOnly = true }) end

for kind, want in pairs({ [1] = 1, [2] = 1, [3] = 1, [4] = 0, [5] = 0, [6] = 1, [8] = 0, [9] = 0 }) do
  map = { mapType = kind }
  check(paints(weather) == want, "map type " .. kind .. " painted " .. want .. " times")
end
map = nil
check(paints(weather) == 0, "no map: nothing")
map = { mapType = 3 }
check(paints(people) == 1, "TILT's people are coloured")
check(paints(function() engine.FieldView.draw(nil, 240, 160) end) == 0, "a whole pass is not coloured twice")
claimed = "voxel"
check(paints(people) == 0, "not when a render mod draws the ground")
now = { 1, 1, 1 }
check(paints(weather) == 0, "by day nothing is drawn")
now = {}
check(paints(weather) == 0, "COLORS off: nothing is drawn")
t.finish()
