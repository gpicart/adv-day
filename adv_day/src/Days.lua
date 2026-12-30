-- The days that went by asleep (src/Bed.lua).  What the games and the mods do
-- once a day follows the real date, and each of these days moves it one on:
-- in Hoenn through the game's own clock, which makes the BERRIES grow, clears
-- the day's flags and draws the lottery; for other mods through
-- `exports.now()`.
local Days = {}
Days.__index = Days

Days.KEY = "days.slept"
Days.SECONDS = 24 * 60 * 60

--   store        the mod's save bucket (mod.save);
--   engine       Rtc and TimeEvents, nil off a Gen 3 boot;
--   session()    the save being played;
--   realTime()   as os.time gives it.
function Days.new(store, engine, session, realTime)
  return setmetatable({ store = store, engine = engine, session = session, realTime = realTime }, Days)
end

function Days:slept()
  return tonumber(self.store:get(Days.KEY, 0)) or 0
end

-- The date and time for what happens once a day, as os.time gives it.
function Days:now()
  return self.realTime() + self:slept() * Days.SECONDS
end

-- A night's sleep to the next day.  The game's clock keeps its hour: tides
-- and the like go on as they were.  In a POKéMON CENTER the engine waits
-- until the player leaves, as the game does.
function Days:pass()
  self.store:set(Days.KEY, self:slept() + 1)
  local engine, session = self.engine, self.session()
  if not engine or not session or not engine.Rtc.enabled(session) then return end
  session.rtcSkew = (tonumber(session.rtcSkew) or 0) + Days.SECONDS
  engine.TimeEvents.run(session)
end

return Days
