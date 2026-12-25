-- Driver: the lit windows on the real screen (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/lights.lua
--
-- Kanto's towns inside Emerald, from a checkout of gpicart/adv-across-the-sea
-- beside this one:
--
--   ADV_REGION=kanto tools/driver.sh ../adv-day/adv_day/tests/drivers/lights.lua ../adv-day/adv_day
--
-- Goes to every town at night and compares the screen with LIGHTS
-- on and off: windows must be lit, and nothing may get darker.  Then the
-- same by day, with COLORS off, indoors, with the engine's TILT and in the
-- rain, and with a person in front of a door, and
-- the Power Plant stays dark.  Also times a frame.  Leaves its pictures in SHOT_DIR.  Prints PASS/FAIL lines
-- and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
-- Kanto inside Emerald (see below).
local JOINED = os.getenv("ADV_REGION") == "kanto"
local PREFIX = not JOINED and ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION] or "FR_"
local KANTO = PREFIX == "FR_"
if JOINED then VERSION = "joined" end
-- A place with windows on the screen, and how many pixels of the 240x160
-- must be lit at least.
local PLACES = {
  { "LITTLEROOT_TOWN", 10, 10, 60 }, { "OLDALE_TOWN", 9, 9, 60 }, { "PETALBURG_CITY", 19, 18, 60 },
  { "RUSTBORO_CITY", 11, 17, 100 }, { "RUSTBORO_CITY", 20, 20, 60 }, { "DEWFORD_TOWN", 8, 18, 100 },
  { "SLATEPORT_CITY", 27, 14, 60 }, { "SLATEPORT_CITY", 10, 14, 60 }, { "MAUVILLE_CITY", 22, 6, 60 },
  { "VERDANTURF_TOWN", 4, 9, 60 }, { "FALLARBOR_TOWN", 8, 9, 100 }, { "LAVARIDGE_TOWN", 9, 8, 60 },
  { "FORTREE_CITY", 5, 8, 60 }, { "LILYCOVE_CITY", 27, 8, 100 }, { "MOSSDEEP_CITY", 64, 15, 300 },
  { "MOSSDEEP_CITY", 28, 18, 60 }, { "SOOTOPOLIS_CITY", 43, 33, 60 }, { "PACIFIDLOG_TOWN", 8, 17, 60 },
  { "EVER_GRANDE_CITY", 18, 7, 300 }, { "ROUTE119", 6, 33, 300 },
}
if VERSION == "emerald" then
  PLACES[#PLACES + 1] = { "BATTLE_FRONTIER_OUTSIDE_WEST", 19, 19, 1000 }
  PLACES[#PLACES + 1] = { "BATTLE_FRONTIER_OUTSIDE_EAST", 16, 17, 300 }
end
if KANTO then
  PLACES = {
    { "PALLET_TOWN", 12, 8, 300 }, { "VIRIDIAN_CITY", 27, 21, 100 }, { "PEWTER_CITY", 17, 8, 100 },
    { "CERULEAN_CITY", 22, 21, 100 }, { "VERMILION_CITY", 15, 8, 100 }, { "LAVENDER_TOWN", 10, 13, 100 },
    { "LAVENDER_TOWN", 18, 4, 100 },
    { "CELADON_CITY", 15, 15, 1000 }, { "CELADON_CITY", 34, 23, 300 }, { "FUCHSIA_CITY", 24, 33, 100 },
    { "SAFFRON_CITY", 34, 32, 1000 }, { "SAFFRON_CITY", 23, 29, 300 }, { "CINNABAR_ISLAND", 14, 13, 300 },
    { "INDIGO_PLATEAU_EXTERIOR", 11, 9, 100 }, { "ROUTE_22", 8, 7, 100 }, { "ROUTE_7", 19, 14, 100 },
    { "SEVII_ONE_ISLAND", 14, 7, 100 }, { "TWO_ISLAND", 38, 10, 100 }, { "THREE_ISLAND", 12, 12, 60 },
    { "FOUR_ISLAND", 12, 22, 60 }, { "FIVE_ISLAND", 18, 8, 100 }, { "SIX_ISLAND", 11, 12, 100 },
    { "SEVEN_ISLAND", 12, 11, 100 }, { "SEVEN_ISLAND_TRAINER_TOWER", 58, 9, 100 },
  }
end
-- A Pokemon Center: the player stands before its door.
local DOOR = KANTO and { "CERULEAN_CITY", 22, 20 } or { "RUSTBORO_CITY", 16, 39 }

-- One Island is the only map whose id does not start as the others.
local function idOf(place) return place[1]:find("^SEVII_") and place[1] or PREFIX .. place[1] end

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

  local function shot(name)
    local path = ("%s/%s-lights-%s.png"):format(SHOTS, VERSION, name)
    U.still(game, path)
    local file = assert(io.open(path, "rb"))
    local image = love.image.newImageData(love.filesystem.newFileData(file:read("*a"), "shot.png"))
    file:close()
    return image
  end

  local function brightness(image, x, y)
    local r, g, b = image:getPixel(x, y)
    return r + g + b
  end

  local function shotWith(value, name)
    day.setOption("lights", value)
    U.wait(1)
    return shot(name)
  end

  -- How many game pixels are clearly lighter, and how many darker, with
  -- LIGHTS on than with it off a frame before and a frame after: a step or
  -- a wave does not count.
  local function difference(name)
    local before, on = shotWith("off", name .. "-off"), shotWith("on", name)
    local later = shotWith("off", name .. "-off")
    day.setOption("lights", "on")
    local scale = on:getHeight() / 192
    local lighter, darker = 0, 0
    for y = scale / 2, on:getHeight() - 1, scale do
      for x = scale / 2, on:getWidth() - 1, scale do
        local now, a, b = brightness(on, x, y), brightness(before, x, y), brightness(later, x, y)
        if now > math.max(a, b) + 0.3 then lighter = lighter + 1 end
        if now < math.min(a, b) - 0.3 then darker = darker + 1 end
      end
    end
    return lighter, darker
  end

  local function go(id, x, y)
    require("src.core.game3.warp").request(Runtime._mod, game, id, x, y, "down", {})
    untilTrue(function() return Map.current == id end, 300)
    U.wait(270)
  end

  local function start()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    day = game.mods and game.mods.exports and game.mods.exports.adv_day
    if not check(day ~= nil, "adv_day loaded") then return end
    -- The player's own light has its own driver.
    day.setOption("myLight", "off")
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field reached") then
      return
    end
    U.wait(120)
    return true
  end

  local function none(name, what)
    local lighter, darker = difference(name)
    check(lighter < 40 and darker < 40, ("no lights %s: %d, %d"):format(what, lighter, darker))
  end

  local function towns()
    day.setTime(22)
    for _, place in ipairs(PLACES) do
      go(idOf(place), place[2], place[3])
      local lighter, darker = difference(place[1]:lower() .. place[2])
      check(lighter >= place[4], ("%s %d,%d lights up: %d"):format(place[1], place[2], place[3], lighter))
      check(darker < 60, ("%s %d,%d does not darken: %d"):format(place[1], place[2], place[3], darker))
    end
  end

  -- The hours, the options and the weather, all in one place.
  local function hours()
    go(idOf(DOOR), DOOR[2], DOOR[3])
    difference("door")
    day.setTime(19)
    check(difference("evening") > 60, "lit in the evening")
    day.setTime(12)
    none("noon", "at noon")
    day.setTime(22)
    day.setOption("colors", "off")
    none("colors-off", "with COLORS off")
    day.setOption("colors", "on")
    local Tilt = require("src.render.Tilt")
    Tilt.setLevel(2)
    U.wait(90)
    check(difference("tilt") > 60, "lit with TILT")
    Tilt.setLevel(0)
    U.wait(90)
    local Weather = require("src.core.game3.weather")
    Weather.apply(Weather.RAIN, { seamless = false })
    U.wait(200)
    check(difference("rain") > 60, "lit in the rain")
    Weather.apply(Weather.NONE, { seamless = false })
  end

  -- What the lights add to the drawing of a frame.
  local function time()
    local FieldWeather = require("src.core.game3.field_weather")
    local canvas = love.graphics.newCanvas(240, 160)
    local player = require("src.core.game3.player")
    local x, y = (player.cellX or 16) * 16 - 112, (player.cellY or 39) * 16 - 72
    local function run()
      local from = love.timer.getTime()
      canvas:renderTo(function() for _ = 1, 200 do FieldWeather.draw(x, y, 240, 160) end end)
      return (love.timer.getTime() - from) / 200 * 1000
    end
    local on = run()
    day.setOption("lights", "off")
    local off = run()
    day.setOption("lights", "on")
    check(on - off < 4, ("a frame's lights take %.2f ms"):format(on - off))
  end

  local ok, err = xpcall(function()
    if not start() then return end
    day.setTime(22)
    none("indoors", "indoors")
    towns()
    if KANTO then
      go("FR_ROUTE_10", 7, 42)
      none("power-plant", "at the Power Plant")
    end
    hours()
    time()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
