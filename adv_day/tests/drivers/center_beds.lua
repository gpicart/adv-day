-- Driver: the beds of the POKéMON CENTERS, with the pad (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/center_beds.lua
--
-- The other regions inside Emerald, from a checkout of
-- gpicart/adv-across-the-sea beside this one:
--
--   ADV_REGION=FR_|SEVII_|JO_ tools/driver.sh ../adv-day/adv_day/tests/drivers/center_beds.lua ../adv-day/adv_day
--
-- The nurse tells of the bed the first time through a Center's door, and
-- only then.  In every Center: the bed is there and solid, A on it asks, and
-- the player can walk to it from the door.  With DAY LENGTH on REAL nobody
-- asks or tells.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines and
-- quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local REGION = os.getenv("ADV_REGION")
local NEWS = "adv_day:bed"
-- The Centers whose bed is on the left, and those of another shape: the bed's
-- column and first row, and the door's cell.
local LEFT = { MAUVILLE = true, CELADON = true, GOLDENROD = true }
local ODD = { FR_INDIGO_PLATEAU_POKEMON_CENTER_1F = { 24, 11, 11, 16 }, JO_LEAGUE_CENTER = { 24, 11, 11, 16 },
  SEVII_ONE_ISLAND_POKECENTER = { 18, 7, 9, 9 } }
local HOENN = VERSION ~= "firered" and VERSION ~= "leafgreen" and not REGION

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local U = require("tests.drivers.util")
  local function untilTrue(fn, frames)
    for _ = 1, frames or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  local function press(key) U.tap(game, key); U.wait(6) end
  local function shot(name) U.shot(game, SHOTS .. "/" .. VERSION .. "-" .. name .. ".png"); U.wait(2) end

  local Runtime, Choice, Map, Player, Space, day

  local function centers()
    local out = {}
    for id in pairs(Space.bundle.events) do
      local isOne = id:find("_POKEMON_CENTER_1F$") or id:find("^JO_.*_CENTER$") or id == "SEVII_ONE_ISLAND_POKECENTER"
      if isOne and id ~= "JO_RUINS_RESEARCH_CENTER" and (not REGION or id:sub(1, #REGION) == REGION) then
        out[#out + 1] = id
      end
    end
    table.sort(out)
    return out
  end

  -- The bed's column and first row, the door's cell and the side it is on.
  local function placeOf(id)
    local odd = ODD[id]
    if odd then return odd[1], odd[2], odd[3], odd[4], "right" end
    for town in pairs(LEFT) do
      if id:find(town) then return 0, 3, 7, 8, "left" end
    end
    return HOENN and 13 or 14, 3, 7, 8, "right"
  end

  local function goTo(id, x, y, facing)
    require("src.core.game3.warp").request(Runtime._mod, game, id, x, y, facing, {})
    untilTrue(function() return Map.current == id and Player.cellX == x and Player.cellY == y end)
    U.wait(90)
  end
  local function settle()
    for _ = 1, 150 do
      if not Runtime.uiBusy() and not Space.vm:isRunning() then return end
      press("b")
      U.wait(10)
    end
  end

  -- Whether the cells of the map lead from one to another, people aside.
  local function leads(x, y, toX, toY)
    local layout = Map.currentDef().midLayout
    local queue, seen = { { x, y } }, { [y * 100 + x] = true }
    for _, cell in ipairs(queue) do -- grows as it goes
      if cell[1] == toX and cell[2] == toY then return true end
      for _, step in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
        local nextX, nextY = cell[1] + step[1], cell[2] + step[2]
        local isIn = nextX >= 0 and nextY >= 0 and nextX < layout.width and nextY < layout.height
        if isIn and not seen[nextY * 100 + nextX] and layout:collAt(nextX, nextY) == 0 then
          seen[nextY * 100 + nextX] = true
          queue[#queue + 1] = { nextX, nextY }
        end
      end
    end
    return false
  end

  -- `away`: another Center.
  local function tryNews(id, away)
    local _, _, doorX, doorY, side = placeOf(id)
    day.setOption("dayLength", "real")
    goTo(id, doorX, doorY, "up")
    check(Player.cellY == doorY and not Runtime.uiBusy(), "REAL: the nurse says nothing")
    day.setOption("dayLength", "72")
    goTo(away, 7, 6, "up")
    check(not Runtime.uiBusy(), "nor to who comes from another place")
    goTo(id, doorX, doorY, "up")
    check(untilTrue(function() return Runtime.uiBusy() end, 300), "the nurse speaks the first time")
    U.wait(60)
    shot("nurse")
    local page = Space.bundle.text[NEWS .. ":words"]
    check(page ~= nil and Player.cellY < doorY, "and the player comes near")
    settle()
    U.wait(30)
    check(Player.facing == side and not Runtime.uiBusy(), "and looks at the bed")
    shot("nurse-after")
  end

  -- A beside the bed, at 13:00: whether the menu came up.
  local function ask(facing)
    day.setTime(13)
    for _ = 1, 5 do
      press(facing)
      U.wait(10)
      press("a")
      U.wait(10)
      if Choice.isOpen() then return true end
      settle() -- somebody who walks about was in the way
    end
    return false
  end

  local function trySleep(name)
    shot(name)
    press("down")
    press("down")
    press("a")
    U.wait(120)
    settle()
    check(day.hour() == 20, name .. ": NIGHT, " .. day.hour() .. ":00")
  end

  local function tryCenter(id, isFirst)
    local bedX, bedY, doorX, doorY, side = placeOf(id)
    local beside = side == "left" and 1 or bedX - 1
    -- One Island's has a scene that begins at the door.
    local scripts = Space.bundle.events[id].mapScripts
    if ODD[id] and scripts then scripts.onFrame = {} end
    goTo(id, beside, bedY + 1, side)
    settle()
    local layout = Map.currentDef().midLayout
    check(layout:collAt(bedX, bedY) == 7 and layout:collAt(bedX, bedY - 1) == 7 and layout:midAt(bedX, bedY) >= 0x600,
      id .. ": the bed is there")
    check(leads(doorX, doorY, beside, bedY + 1), id .. ": and the door leads to it")
    for _, person in ipairs(Space.bundle.events[id].objects or {}) do
      if person.x == bedX and person.y >= bedY - 1 and person.y <= bedY + 1 then
        check(false, id .. ": somebody is in the bed")
      end
    end
    if not check(ask(side), id .. ": A on it asks") then return shot("bad-" .. id) end
    if isFirst or ODD[id] or side == "left" then return trySleep(id) end
    press("b")
    U.wait(20)
  end

  local function run()
    Runtime, Choice = require("src.core.game3.runtime"), require("src.ui.game3.choice")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() return Runtime.getSession() and game.phase == "field" end)
    U.wait(60)
    Map, Player = require("src.core.game3.map"), require("src.core.game3.player")
    Space, day = require("src.core.game3.scripting.space"), game.mods.exports.adv_day
    local list = centers()
    tryNews(list[1], list[2])
    for i, id in ipairs(list) do tryCenter(id, i == 1) end
    check(#list > 0, #list .. " Centers")
  end

  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
