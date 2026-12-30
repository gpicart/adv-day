-- The days that went by asleep (src/Days.lua): run from the repository's root
-- with luajit adv_day/tests/days_test.lua.
package.path = "./?.lua;" .. package.path
local Days = require("adv_day.src.Days")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local ran, hasClock, session = 0, true, {}
local engine = {
  Rtc = { enabled = function() return hasClock end },
  TimeEvents = { run = function() ran = ran + 1 end },
}
local function new(store, parts)
  return Days.new(store, parts, function() return session end, function() return 1000 end)
end

local store = Kit.bucket()
local days = new(store, engine)
check(days:slept() == 0 and days:now() == 1000, "nobody has slept: the real date")
days:pass()
check(days:now() == 1000 + 86400 and session.rtcSkew == 86400 and ran == 1, "a day more, in the game's clock too")
days:pass()
check(days:now() == 1000 + 2 * 86400 and session.rtcSkew == 2 * 86400, "and another")
check(new(store, engine):slept() == 2, "the save keeps them")

hasClock, session, ran = false, {}, 0
days:pass()
check(days:slept() == 3 and session.rtcSkew == nil and ran == 0, "Kanto's games have no clock to move")
new(store, nil):pass()
check(days:slept() == 4, "nor is the engine needed to count them")
t.finish()
