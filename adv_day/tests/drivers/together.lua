-- Driver: adv_day beside the other Advance mods in the real game
-- (tools/driver.sh, with their folders from their own repositories):
--
--   VERSION=emerald tools/driver.sh adv_day/tests/drivers/together.lua \
--     <adv_challenge> <adv_moves> <adv_wild> <adv_evos> <adv_shiny> <adv_dex>
--
-- Every mod is running, OPTIONS has their pages in order, Advance Wild goes
-- by this clock, and Eevee takes its stones at any hour and its friendship
-- at the sky's.  Prints PASS/FAIL lines and quits with the count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local NATIONAL_FLAG = 0x840 -- FireRed and LeafGreen's FLAG_SYS_NATIONAL_DEX
local SUN_STONE, MOON_STONE = 93, 94
local MODS = { "adv_day", "adv_challenge", "adv_moves", "adv_wild", "adv_evos", "adv_shiny", "adv_dex" }
local PAGES = { "group.adv_challenge", "group.adv_dex", "group.adv_day" }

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

  local exports = game.mods.exports

  local function modsRunning()
    for _, id in ipairs(MODS) do check(exports[id] ~= nil, id .. " is running") end
  end

  local function pagesInOrder()
    local at = {}
    for i, id in ipairs(require("src.ui.game3.option_rows").ORDER) do at[id] = i end
    for i = 2, #PAGES do
      local before, after = at[PAGES[i - 1]], at[PAGES[i]]
      check(before and after and before < after, PAGES[i] .. " after " .. PAGES[i - 1])
    end
  end

  -- hour() of Advance Wild is the half of the day its tables are in.
  local function wildByTheHour()
    local seen = {}
    for _, hour in ipairs({ 12, 22 }) do
      exports.adv_day.setTime(hour)
      seen[#seen + 1] = tostring(exports.adv_wild.hour())
    end
    check(table.concat(seen, " ") == "day night", "Advance Wild at 12:00 and 22:00: " .. table.concat(seen, " "))
  end

  local function eevee(session)
    local Pokemon, Evolution = require("src.core.game3.pokemon"), require("src.core.game3.evolution")
    if KANTO then
      require("src.core.game3.scripting.flags").setFlag(
        require("src.core.game3.scripting.space").getStore(), nil, NATIONAL_FLAG, true)
    end
    session.party = {}
    require("src.core.game3.party").giveMon(session, Pokemon.speciesFromName("EEVEE"), 20)
    local mon = session.party[1]
    mon.friendship, mon.happiness = 255, 255
    local function name(target) return target and Pokemon.keyName(target) or "nothing" end
    for hour, friend in pairs({ [12] = "ESPEON", [22] = "UMBREON" }) do
      exports.adv_day.setTime(hour)
      check(name(Evolution.levelTarget(mon, session)) == friend, ("%d:00, by friendship: %s"):format(hour, friend))
      if KANTO then
        local sun, moon = Evolution.itemTarget(mon, SUN_STONE, session), Evolution.itemTarget(mon, MOON_STONE, session)
        check(name(sun) == "ESPEON" and name(moon) == "UMBREON", ("%d:00, by stone: %s, %s"):format(
          hour, name(sun), name(moon)))
      end
    end
  end

  local function run()
    local Runtime = require("src.core.game3.runtime")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() return Runtime.getSession() and game.phase == "field" end)
    U.wait(120)
    modsRunning()
    pagesInOrder()
    wildByTheHour()
    eevee(Runtime.getSession())
  end

  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
