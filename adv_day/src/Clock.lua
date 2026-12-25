-- The hour of the sky (docs/dev/day-night-plan.md, "The clock").
--
-- Kept in the save as the second of the day (0 .. 86400) and moved by the
-- real time the save is played: one day every DAY LENGTH real minutes.  On
-- REAL it copies the clock outside instead, so going back to a length goes
-- on from that hour.
--
-- Pure Lua: `Clock.new` takes what it needs from outside.
local Clock = {}
Clock.__index = Clock

Clock.DAY = 24 * 60 * 60
Clock.KEY = "clock.seconds"
Clock.NEW_GAME = 10 * 60 * 60
-- The most real seconds one frame may add: a hitch or a window left in the
-- background cannot jump the hour.
Clock.MAX_STEP = 0.25

--   store     the mod's save bucket (mod.save);
--   length()  DAY LENGTH's value: "24", "72", "180" or "real";
--   real()    the second of the day on the clock REAL follows.
function Clock.new(store, length, real)
  return setmetatable({ store = store, length = length, real = real }, Clock)
end

-- The second of the day.  A save the mod has not seen takes REAL's.
function Clock:seconds()
  local kept = self.store:get(Clock.KEY, nil)
  if self.length() == "real" or type(kept) ~= "number" then return self.real() % Clock.DAY end
  return kept % Clock.DAY
end

function Clock:set(seconds)
  self.store:set(Clock.KEY, seconds % Clock.DAY)
end

-- A new game starts in the morning, whatever the real hour.
function Clock:newGame()
  self:set(Clock.NEW_GAME)
end

-- A frame of play, `dt` real seconds long.
function Clock:tick(dt)
  local now = self:seconds()
  local minutes = tonumber(self.length())
  if minutes then now = now + math.max(0, math.min(dt, Clock.MAX_STEP)) * Clock.DAY / (minutes * 60) end
  self:set(now)
end

-- The hour set by hand (the debug menu, the bed).  False on REAL, which
-- only follows.
function Clock:setTime(hour, minute)
  if self.length() == "real" then return false end
  self:set((hour * 60 + (minute or 0)) * 60)
  return true
end

function Clock:hour() return math.floor(self:seconds() / 3600) end
function Clock:minute() return math.floor(self:seconds() / 60) % 60 end

return Clock
