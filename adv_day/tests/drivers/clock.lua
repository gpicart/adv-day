-- Driver: the ADVANCE DAY page and the clock in the real game
-- (tools/driver.sh).  Two runs, a fresh process each:
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_day/tests/drivers/clock.lua
--   ADV_PHASE=2 VERSION=... tools/driver.sh adv_day/tests/drivers/clock.lua
--
-- Phase 1 starts a new game, checks that it is 10:00 and that the clock
-- moves without moving the game's own, sets DAY LENGTH to 24 MIN with the
-- pad, puts the clock at 21:00 and saves.  Phase 2 continues that save.
-- Prints PASS/FAIL lines and quits with the count.
local PHASE = os.getenv("ADV_PHASE") or "1"
local VERSION = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local HOENN = VERSION ~= "firered" and VERSION ~= "leafgreen"
local DAY = 24 * 3600

return function(game)
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. VERSION .. " phase " .. PHASE .. ": " .. msg)
    return cond
  end
  local U = require("tests.drivers.util")
  local Runtime = require("src.core.game3.runtime")
  local Rtc = require("src.core.game3.rtc")
  local day, session
  local function press(key) U.tap(game, key); U.wait(3) end
  local function untilTrue(fn, limit)
    for _ = 1, limit or 1500 do
      if fn() then return true end
      U.wait(1)
    end
    return false
  end
  local function minutes() return day.hour() * 60 + day.minute() end
  local function text() return ("%d:%02d"):format(day.hour(), day.minute()) end

  local function start()
    if not check(untilTrue(function() return game.phase == "boot" and game.boot end), "boot reached") then return end
    day = game.mods and game.mods.exports and game.mods.exports.adv_day
    if not check(day ~= nil, "adv_day loaded") then return end
    check(day.hour() == nil and day.part() == nil, "no hour on the title screen")
    game:_handleBootAction(PHASE == "2" and { action = "continue" }
      or { action = "new_game", name = "MAY", gender = 1 })
    if not check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field reached") then
      return
    end
    session = Runtime.getSession()
    U.wait(2)
    return true
  end

  -- Hoenn's own clock, in seconds; the computer's where there is none.
  local function gameClock()
    local time = Rtc.calcLocalTime(session)
    return time.hours * 3600 + time.minutes * 60 + time.seconds
  end

  -- The clock moves; the game's keeps real time.  A driver's frame is always
  -- a sixtieth of a second to the game, so an hour of a 24-minute day is
  -- 3600 of them.
  local function moves()
    local sky, real, own, frames = minutes(), love.timer.getTime(), gameClock(), 0
    untilTrue(function() frames = frames + 1; return (minutes() - sky) % 1440 >= 60 end, 5000)
    check(math.abs(frames - 3600) <= 61, ("an hour of the sky in %d frames, now %s"):format(frames, text()))
    if HOENN then
      local went = love.timer.getTime() - real
      check((gameClock() - own) % DAY <= went + 2, "Hoenn's own clock did not run ahead")
    end
  end

  local function optionPage()
    for _, name in ipairs({ "rse.option_menu", "rs.option_menu", "option_menu" }) do
      local menu = package.loaded["src.ui.game3." .. name]
      local pages = menu and (menu._st and menu._st.pages or menu._pages)
      if pages and #pages > 0 then return pages[#pages] end
    end
  end

  local function setLength()
    local Option = require("src.ui.game3.screens").get("option", session)
    Option.show({ session = session, game = game })
    U.wait(60)
    local top, at = optionPage(), nil
    for i, row in ipairs(top and top.rows or {}) do if row.id == "group.adv_day" then at = i end end
    if not check(at ~= nil, "ADVANCE DAY is in OPTIONS") then return end
    untilTrue(function()
      if top.index ~= at then press("down") end
      return top.index == at
    end, 40)
    press("a")
    U.wait(6)
    local row = optionPage().rows[1]
    check(row.label == "DAY LENGTH" and row.value({ game = game }) == "72 MIN", "DAY LENGTH, on 72 MIN")
    press("left")
    check(row.value({ game = game }) == "24 MIN" and day.length() == 24, "LEFT: 24 MIN")
    U.wait(3)
    U.shot(game, SHOTS .. "/" .. VERSION .. "-day-length.png")
    press("b")
    press("b")
    check(untilTrue(function() return not Option.isOpen() end, 120), "B closes OPTIONS")
  end

  local function realClock()
    day.setOption("dayLength", "real")
    local want = math.floor(gameClock() / 60)
    if not HOENN then local now = os.date("*t"); want = now.hour * 60 + now.min end
    check((minutes() - want) % 1440 <= 1, "REAL reads the real hour: " .. text())
    check(day.setTime(5) == false, "REAL cannot be set")
    day.setOption("dayLength", "24")
  end

  local function phase1()
    check(day.hour() == 10 and day.part() == "day" and not day.isNight(), "a new game starts at 10:00: " .. text())
    U.wait(120)
    setLength()
    moves()
    realClock()
    check(day.setTime(21) and day.part() == "night" and day.isNight(), "21:00 is night")
    check(game:saveGame() ~= false, "game saved")
    U.wait(30)
  end

  local function phase2()
    check(day.hour() == 21 and day.isNight(), "the save goes on at " .. text())
    check(day.length() == 24, "and on 24 MIN")
  end

  local ok, err = xpcall(function()
    if start() then (PHASE == "2" and phase2 or phase1)() end
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s phase %s: %d/%d checks passed"):format(VERSION, PHASE, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
