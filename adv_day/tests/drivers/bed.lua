-- Driver: sleeping in the player's bed, with the pad (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/bed.lua
--
-- Red's inside Emerald, or the one in New Bark Town, from a checkout of gpicart/adv-across-the-sea beside
-- this one:
--
--   ADV_REGION=kanto|johto tools/driver.sh ../adv-day/adv_day/tests/drivers/bed.lua ../adv-day/adv_day
--
-- Each player's own bed asks, the neighbour's does not; every answer, B, and
-- DAY LENGTH on REAL.  Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines
-- and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
-- Red's room inside Emerald (see below).
local JOINED = os.getenv("ADV_REGION") == "kanto"
local KANTO = JOINED or VERSION == "firered" or VERSION == "leafgreen"
local PREFIX = not JOINED and ({ emerald = "EM_", ruby = "RU_", sapphire = "SA_" })[VERSION] or "FR_"
local JOHTO = os.getenv("ADV_REGION") == "johto"
if JOHTO then PREFIX = "JO_" end
-- { map, cell beside the bed, facing, the player it belongs to }
local ROOMS = JOHTO and { { "PLAYERS_HOUSE_2F", 2, 5, "left" } }
  or KANTO and { { "PLAYERS_HOUSE_2F", 3, 6, "left" } } or {
  { "LITTLEROOT_TOWN_BRENDANS_HOUSE_2F", 2, 5, "left", 0 },
  { "LITTLEROOT_TOWN_MAYS_HOUSE_2F", 6, 5, "right", 1 },
}
-- { times down, the hour it leaves }
local ANSWERS = { { 0, 6 }, { 1, 10 }, { 2, 20 }, { 3, 13 } }

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. ": " .. msg)
    return cond
  end
  local U = require("tests.drivers.util")
  local function untilTrue(fn)
    for _ = 1, 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  local function press(key) U.tap(game, key); U.wait(6) end

  local Runtime, Choice, day, session
  local function free() return not Runtime.uiBusy() end

  local function goTo(room)
    require("src.core.game3.warp").request(Runtime._mod, game, PREFIX .. room[1], room[2], room[3], room[4], {})
    U.wait(270)
    -- The story's own first scenes, if the room has one.
    for _ = 1, 40 do
      if free() then break end
      press("b")
    end
    -- A room may turn whoever comes in; the bed is in the way of the step.
    press(room[4])
    U.wait(20)
  end

  -- A on the bed at 13:00: whether the menu came up.
  local function ask()
    day.setTime(13)
    press("a")
    U.wait(10)
    return Choice.isOpen()
  end

  local function sleep(answer, shot)
    if not check(ask(), "A on the bed asks") then return end
    for _ = 1, answer[1] do press("down") end
    if shot then U.shot(game, SHOTS .. "/" .. VERSION .. "-bed.png"); U.wait(2) end
    press("a")
    U.wait(120)
    for _ = 1, 20 do
      if free() then break end
      press("a")
      U.wait(20)
    end
    check(day.hour() == answer[2], ("answer %d: %d:00"):format(answer[1] + 1, day.hour()))
    check(free(), "and the player is free again")
  end

  local function tryRoom(room)
    goTo(room)
    session.gender = room[5] or 0
    for i, answer in ipairs(ANSWERS) do sleep(answer, i == 1) end
    check(ask(), "asks again")
    press("b")
    U.wait(20)
    check(day.hour() == 13 and free(), "B leaves the hour")
    if room[5] then
      session.gender = 1 - room[5]
      check(not ask(), "the neighbour's bed does not ask")
      session.gender = room[5]
    end
    day.setOption("dayLength", "real")
    check(not ask() and free(), "nor on REAL")
    day.setOption("dayLength", "72")
  end

  local function run()
    Runtime, Choice = require("src.core.game3.runtime"), require("src.ui.game3.choice")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() return Runtime.getSession() and game.phase == "field" end)
    U.wait(120)
    day, session = game.mods.exports.adv_day, Runtime.getSession()
    for _, room in ipairs(ROOMS) do tryRoom(room) end
  end

  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
