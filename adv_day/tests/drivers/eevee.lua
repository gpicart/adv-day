-- Driver: Espeon and Umbreon by the hour of the sky (tools/driver.sh):
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/eevee.lua
--
-- Asks the engine what a friendly Eevee becomes on its next level at
-- several hours, and with DAY LENGTH on REAL, where Ruby, Sapphire and
-- Emerald keep their own rule.  Prints PASS/FAIL lines and quits with the
-- count.
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local KANTO = VERSION == "firered" or VERSION == "leafgreen"
local NATIONAL_FLAG = 0x840 -- FireRed and LeafGreen's FLAG_SYS_NATIONAL_DEX
local HOURS = {
  { 0, "UMBREON" }, { 3, "UMBREON" }, { 4, "ESPEON" }, { 9, "ESPEON" }, { 12, "ESPEON" },
  { 19, "ESPEON" }, { 20, "UMBREON" }, { 23, "UMBREON" },
}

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

  local function run()
    local Runtime = require("src.core.game3.runtime")
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    game:_handleBootAction({ action = "new_game", name = "MAY", gender = 1 })
    untilTrue(function() return Runtime.getSession() and game.phase == "field" end)
    U.wait(120)
    local day = game.mods.exports.adv_day
    local Pokemon, Rtc = require("src.core.game3.pokemon"), require("src.core.game3.rtc")
    local Evolution = require("src.core.game3.evolution")
    local session = Runtime.getSession()
    if KANTO then
      require("src.core.game3.scripting.flags").setFlag(
        require("src.core.game3.scripting.space").getStore(), nil, NATIONAL_FLAG, true)
    end
    session.party = {}
    require("src.core.game3.party").giveMon(session, Pokemon.speciesFromName("EEVEE"), 20)
    local eevee = session.party[1]

    local function becomes()
      local target = Evolution.levelTarget(eevee, session)
      return target and Pokemon.keyName(target) or "nothing"
    end
    local function friendly(value) eevee.friendship, eevee.happiness = value, value end

    friendly(255)
    for _, row in ipairs(HOURS) do
      day.setTime(row[1])
      check(becomes() == row[2], ("at %d:00 Eevee becomes %s"):format(row[1], becomes()))
    end
    friendly(70)
    check(becomes() == "nothing", "not without friendship: " .. becomes())
    friendly(255)
    check(Rtc.enabled(session) == not KANTO, "the game's own clock is as it was")
    day.setOption("dayLength", "real")
    local hour = day.hour()
    local wanted = (hour >= 20 or hour < 4) and "UMBREON" or "ESPEON"
    if not KANTO then wanted = Rtc.calcLocalTime(session).hours >= 12 and "ESPEON" or "UMBREON" end
    check(becomes() == wanted, ("REAL, at %d:00: %s"):format(hour, becomes()))
  end

  local ok, err = xpcall(run, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(VERSION, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
