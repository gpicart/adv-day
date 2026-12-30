-- The days that went by asleep (src/Days.lua): run from the repository's root
-- with luajit adv_day/tests/days_test.lua.
package.path = "./?.lua;" .. package.path
local Days = require("adv_day.src.Days")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local NOON, DAY = os.time({ year = 2026, month = 5, day = 6, hour = 12 }), 86400
local ran, hasClock, session, real = 0, true, {}, NOON
local engine = {
  Rtc = { enabled = function() return hasClock end },
  TimeEvents = { run = function() ran = ran + 1 end },
}
local function new(store, parts)
  return Days.new(store, parts, function() return session end, function() return real end)
end

local store = Kit.bucket()
local days = new(store, engine)
check(days:slept() == 0 and days:now() == NOON, "nobody has slept: the real date")
days:pass()
check(days:now() == NOON + DAY and session.rtcSkew == 86400 and ran == 1, "a day more, in the game's clock too")
days:pass()
check(days:slept() == 1 and session.rtcSkew == DAY and ran == 1, "not twice in one real day")
new(store, engine):pass()
check(days:slept() == 1, "nor after loading the save")
real = NOON + DAY
days:pass()
check(days:now() == real + 2 * DAY and session.rtcSkew == 2 * DAY, "the next real day, another")
real = NOON - 30 * DAY
check(not days:isSpent(), "a computer's clock put back does not shut it")
check(new(store, engine):slept() == 2, "the save keeps them")

hasClock, session, ran, real = false, {}, 0, NOON + 2 * DAY
days:pass()
check(days:slept() == 3 and session.rtcSkew == nil and ran == 0, "Kanto's games have no clock to move")
real = NOON + 3 * DAY
new(store, nil):pass()
check(days:slept() == 4, "nor is the engine needed to count them")
t.finish()
