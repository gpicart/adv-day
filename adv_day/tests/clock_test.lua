-- The hour of the sky and the parts of the day (src/Clock.lua,
-- src/Parts.lua, src/RealClock.lua): run from the repository's root with
-- luajit adv_day/tests/clock_test.lua.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. package.path
local Clock = require("adv_day.src.Clock")
local Parts = require("adv_day.src.Parts")
local RealClock = require("adv_day.src.RealClock")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local length, real = "72", 15 * 3600 + 30 * 60
local function newClock(store)
  return Clock.new(store or Kit.bucket(), function() return length end, function() return real end)
end
local function play(clock, seconds)
  for _ = 1, seconds * 60 do clock:tick(1 / 60) end
end
local function at(clock) return ("%d:%02d"):format(clock:hour(), clock:minute()) end

-- Where it starts.
local clock = newClock()
check(at(clock) == "15:30", "a save from before the mod starts at the real hour: " .. at(clock))
clock:newGame()
check(at(clock) == "10:00", "a new game starts at 10:00")

-- How fast it goes: 180.5 seconds are just over an hour of a 72-minute day.
for value, hour in pairs({ ["24"] = 13, ["72"] = 11, ["180"] = 10 }) do
  length = value
  clock:newGame()
  play(clock, 180.5)
  check(clock:hour() == hour, value .. " minutes a day: " .. at(clock) .. " after three minutes")
end
length = "72"
clock:newGame()
clock:tick(30)
check(clock:seconds() == Clock.NEW_GAME + Clock.MAX_STEP * 20, "a hitch counts a quarter of a second")
clock:tick(-1)
check(clock:seconds() == Clock.NEW_GAME + Clock.MAX_STEP * 20, "it never goes back")

-- Over midnight, and in the save.
local store = Kit.bucket()
clock = newClock(store)
check(clock:setTime(23, 59) and at(clock) == "23:59", "set by hand")
play(clock, 4)
check(at(clock) == "0:00", "midnight goes round: " .. at(clock))
check(at(newClock(store)) == "0:00", "the save keeps it")

-- REAL follows the clock outside, and a length goes on from there.
length = "real"
check(at(clock) == "15:30", "REAL reads the real hour")
check(clock:setTime(3) == false and at(clock) == "15:30", "REAL cannot be set")
clock:tick(1 / 60)
length, real = "72", 0
check(at(clock) == "15:30", "back to a length: it goes on from the last real hour")

-- The parts.
local parts = {}
for hour = 0, 23 do parts[#parts + 1] = Parts.at(hour):sub(1, 1) end
check(table.concat(parts) == "nnnnmmmmmmddddddddeennnn", "the parts, hour by hour: " .. table.concat(parts))

-- The real clock: Hoenn's own, read without leaving a trace.
local Rtc = { localTime = "last", _info = "info", enabled = function(session) return session.hoenn end }
function Rtc.calcLocalTime()
  Rtc.localTime, Rtc._info = "changed", "changed"
  return { days = 3, hours = 7, minutes = 8, seconds = 9 }
end
check(RealClock.seconds(Rtc, { hoenn = true }) == 7 * 3600 + 8 * 60 + 9, "Hoenn: the game's clock")
check(Rtc.localTime == "last" and Rtc._info == "info", "the engine's last reading is put back")
local before = os.date("*t")
local kanto = RealClock.seconds(Rtc, { hoenn = false })
local gap = (kanto - (before.hour * 3600 + before.min * 60 + before.sec)) % Clock.DAY
check(gap <= 2, "Kanto: the computer's clock")
check((RealClock.seconds(nil, nil) - kanto) % Clock.DAY <= 2, "no game: the computer's clock")
t.finish()
