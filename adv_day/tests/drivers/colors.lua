-- Driver: the colour of the hour on the real screen (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/colors.lua
--
-- Goes to a town and compares the picture's average colour at noon with the
-- one at each other hour: outdoors, with COLORS off, with the engine's TILT,
-- under a menu, in bad weather and indoors.  Also opens START with the
-- hour, and with the Safari Zone's window above it.  Leaves its pictures in SHOT_DIR.
-- Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local PLACES = {
  emerald = { "EM_RUSTBORO_CITY", 16, 40 },
  ruby = { "RU_RUSTBORO_CITY", 16, 40 },
  sapphire = { "SA_RUSTBORO_CITY", 16, 40 },
  firered = { "FR_CELADON_CITY", 15, 14 },
  leafgreen = { "FR_CELADON_CITY", 15, 14 },
}
local NIGHT, EVENING = { 0.42, 0.48, 0.80 }, { 1.00, 0.74, 0.58 }
local PLAIN = { 1, 1, 1 }

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local U = require("tests.drivers.util")
  local Runtime = require("src.core.game3.runtime")
  local Map = require("src.core.game3.map")
  local day

  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  -- The average colour of the screen at that hour; `inside` { x, y, w, h },
  -- in parts of the screen, narrows it.
  local function average(name, hour, inside)
    day.setTime(hour)
    U.wait(3)
    local path = ("%s/%s-%s.png"):format(SHOTS, VERSION, name)
    U.still(game, path)
    local file = assert(io.open(path, "rb"))
    local image = love.image.newImageData(love.filesystem.newFileData(file:read("*a"), "shot.png"))
    file:close()
    local w, h = image:getDimensions()
    local area, sum, count = inside or { 0, 0, 1, 1 }, { 0, 0, 0 }, 0
    for y = math.floor(area[2] * h), math.floor((area[2] + area[4]) * h) - 1, 3 do
      for x = math.floor(area[1] * w), math.floor((area[1] + area[3]) * w) - 1, 3 do
        local r, g, b = image:getPixel(x, y)
        sum[1], sum[2], sum[3], count = sum[1] + r, sum[2] + g, sum[3] + b, count + 1
      end
    end
    return { sum[1] / count, sum[2] / count, sum[3] / count }
  end

  -- The screen at `hour` is the one at noon times `want`.  People walk and
  -- water moves between the two, so it is not exact.
  local function compare(name, hour, want, inside)
    local noon, now = average(name .. "-noon", 12, inside), average(name, hour, inside)
    local got, near = {}, true
    for i = 1, 3 do
      got[i] = now[i] / noon[i]
      near = near and math.abs(got[i] - want[i]) < 0.03
    end
    check(near, ("%s at %d:00: %.2f %.2f %.2f of noon's"):format(name, hour, got[1], got[2], got[3]))
  end

  local function go(id, x, y)
    require("src.core.game3.warp").request(Runtime._mod, game, id, x, y, "down")
    untilTrue(function() return Map.current == id end, 300)
    U.wait(200)
  end

  local function start()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    day = game.mods and game.mods.exports and game.mods.exports.adv_day
    if not check(day ~= nil, "adv_day loaded") then return end
    -- Only the colour: the lights have their own driver.
    day.setOption("lights", "off")
    day.setOption("myLight", "off")
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    return check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field reached")
  end

  local function indoors()
    U.wait(120)
    local def = Map.currentDef()
    check(tonumber(def and def.mapType) == 8, "the game starts indoors")
    compare("indoors", 23, PLAIN)
  end

  local function outdoors()
    go(unpack(PLACES[VERSION]))
    compare("night", 23, NIGHT)
    compare("evening", 18, EVENING)
    day.setOption("colors", "off")
    compare("colors-off", 23, PLAIN)
    day.setOption("colors", "on")
  end

  -- As in the Safari Zone, without walking there.
  local function safari()
    local StartMenu = require("src.ui.game3.start_menu")
    local data = StartMenu._data
    StartMenu._data = setmetatable({
      extraWindow = function()
        return { left = 1, top = 1, width = 9, height = 4, key = "gText_YesNo", vars = {} }
      end,
    }, { __index = data })
    average("start-safari", 23)
    StartMenu._data = data
  end

  local function menu()
    U.tap(game, "start")
    U.wait(20)
    compare("menu", 23, PLAIN, { 0.78, 0.15, 0.15, 0.30 })
    -- The window's paper is white, whatever is behind it.
    local paper = average("start-hour", 23, { 0.045, 0.105, 0.03, 0.10 })
    check(paper[1] > 0.8 and paper[2] > 0.8, ("the hour's window is there: %.2f"):format(paper[1]))
    safari()
    U.tap(game, "b")
    U.wait(20)
  end

  local function rain()
    local Weather = require("src.core.game3.weather")
    Weather.apply(Weather.RAIN, { seamless = false })
    U.wait(200)
    compare("rain", 23, NIGHT)
    Weather.apply(Weather.NONE, { seamless = false })
    U.wait(120)
  end

  local function tilt()
    local Tilt = require("src.render.Tilt")
    Tilt.setLevel(2)
    U.wait(90)
    compare("tilt", 23, NIGHT)
    Tilt.setLevel(0)
  end

  local ok, err = xpcall(function()
    if not start() then return end
    indoors()
    outdoors()
    menu()
    rain()
    tilt()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
