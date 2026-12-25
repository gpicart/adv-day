-- Driver: the light the player carries, on the real screen (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/my_light.lua
--
-- On a route at night, with GLOW it is lighter on every side of the player;
-- with TORCH, only on the side they look at.  None by day, indoors, with
-- COLORS off or OFF.  Leaves its pictures in SHOT_DIR.  Prints PASS/FAIL
-- lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local PLACE = ({
  emerald = { "EM_ROUTE102", 22, 9 }, ruby = { "RU_ROUTE102", 22, 9 }, sapphire = { "SA_ROUTE102", 22, 9 },
  firered = { "FR_VIRIDIAN_CITY", 24, 20 }, leafgreen = { "FR_VIRIDIAN_CITY", 24, 20 },
})[VERSION]
-- Squares of 24 pixels, 34 from the player, on each side.
local SIDES = { up = { 0, -34 }, down = { 0, 34 }, left = { -34, 0 }, right = { 34, 0 } }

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
  local Player = require("src.core.game3.player")
  local day

  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end

  -- The average light of each side of the player.
  local function sides(name)
    U.wait(1)
    local path = ("%s/%s-mylight-%s.png"):format(SHOTS, VERSION, name)
    U.still(game, path)
    local file = assert(io.open(path, "rb"))
    local image = love.image.newImageData(love.filesystem.newFileData(file:read("*a"), "shot.png"))
    file:close()
    local scale, out = image:getHeight() / 192, {}
    for side, at in pairs(SIDES) do
      local sum = 0
      for y = -12, 11 do
        for x = -12, 11 do
          local r, g, b = image:getPixel(image:getWidth() / 2 + (at[1] + x) * scale, (96 + at[2] + y) * scale)
          sum = sum + r + g + b
        end
      end
      out[side] = sum / (24 * 24 * 3)
    end
    return out
  end

  -- The sides that `mode` makes lighter, in order.
  local function lit(mode, name)
    day.setOption("myLight", "off")
    local before = sides(name .. "-off")
    day.setOption("myLight", mode)
    local after, out = sides(name), {}
    for _, side in ipairs({ "up", "down", "left", "right" }) do
      if after[side] > before[side] * 1.08 then out[#out + 1] = side end
    end
    return table.concat(out, " ")
  end

  local function expect(mode, name, want)
    local got = lit(mode, name)
    check(got == want, ("%s, %s: lit [%s], not [%s]"):format(mode, name, got, want))
  end

  local function start()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    day = game.mods and game.mods.exports and game.mods.exports.adv_day
    if not check(day ~= nil, "adv_day loaded") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field reached") then
      return
    end
    U.wait(120)
    check(day.option("myLight") == "glow", "GLOW by default")
    return true
  end

  local function outdoors()
    require("src.core.game3.warp").request(Runtime._mod, game, PLACE[1], PLACE[2], PLACE[3], "down", {})
    untilTrue(function() return Map.current == PLACE[1] end, 300)
    U.wait(270)
    expect("glow", "glow", "up down left right")
    for _, side in ipairs({ "left", "up", "right", "down" }) do
      U.tap(game, side)
      U.wait(30)
      check(Player.facing == side, "the player looks " .. side)
      expect("torch", "torch-" .. side, side)
    end
    day.setOption("colors", "off")
    expect("glow", "colors-off", "")
    day.setOption("colors", "on")
    day.setTime(12)
    expect("torch", "noon", "")
  end

  local ok, err = xpcall(function()
    if not start() then return end
    day.setTime(23)
    expect("glow", "indoors", "")
    outdoors()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
