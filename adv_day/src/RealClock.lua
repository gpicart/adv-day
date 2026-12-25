-- The clock REAL follows: the game's own in Hoenn, the one set on the wall
-- clock of the player's room, and the computer's in FireRed and LeafGreen,
-- which have none.
--
-- The game's clock is only read.  The engine keeps its last reading in two
-- fields that some scripts look at, so they are put back.
local RealClock = {}

local function computer()
  local t = os.date("*t")
  return t.hour * 3600 + t.min * 60 + t.sec
end

local function game(Rtc, session)
  local last, info = Rtc.localTime, Rtc._info
  local t = Rtc.calcLocalTime(session)
  Rtc.localTime, Rtc._info = last, info
  return t.hours * 3600 + t.minutes * 60 + t.seconds
end

-- The second of the day; `Rtc` is the engine's module, nil when it is not
-- there, and `session` the game being played.
function RealClock.seconds(Rtc, session)
  if Rtc and session and Rtc.enabled(session) then return game(Rtc, session) end
  return computer()
end

return RealClock
