-- The bed of the player's room and those of the POKéMON CENTERS
-- (docs/dev/day-night-plan.md, "The bed"): A on one asks until when to
-- sleep, and the hour moves there, on the next day if today's has gone by.
-- The party wakes up healed (src/BedHeal.lua).
local Bed = {}

Bed.QUESTION = "Sleep until when?"
Bed.CANCEL = "CANCEL"
Bed.WOKE = "You woke up at %d:00."
Bed.WOKE_NEXT_DAY = "You woke up the next day at %d:00."
Bed.HEALED = "\nYour POKéMON are rested, too!"
Bed.CHOICES = {
  { label = "MORNING", hour = 6 },
  { label = "DAY", hour = 10 },
  { label = "NIGHT", hour = 20 },
}
-- The bed's solid metatile by the map's name without its game's prefix, or
-- its `cells` in Johto's, whose blocks have no number of their own;
-- `gender` when the room is one player's and not the other's, `left` when
-- the menu goes on that side.
local LEFT = 2
Bed.ROOMS = {
  PLAYERS_HOUSE_2F = { mid = 0x294 },
  LITTLEROOT_TOWN_BRENDANS_HOUSE_2F = { mid = 0x28c, gender = 0 },
  LITTLEROOT_TOWN_MAYS_HOUSE_2F = { mid = 0x291, gender = 1, left = LEFT },
  JO_PLAYERS_HOUSE_2F = { cells = { left = 0, right = 1, top = 4, bottom = 6 } },
}

local AHEAD = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local function roomOf(mapId)
  return Bed.ROOMS[mapId or ""] or Bed.ROOMS[((mapId or ""):gsub("^%u%u_", ""))]
end

local function isInside(cells, x, y)
  return x >= cells.left and x <= cells.right and y >= cells.top and y <= cells.bottom
end

-- The bed at a cell of the map, where the player of `gender` sleeps: { left:
-- the menu's column where it does not cover it, nil for the usual one }, or
-- nil.  `mid`: the cell's metatile; `centers`: src/CenterBeds.lua.
function Bed.at(place, gender, centers)
  if centers.isBed(place.map, place.x, place.y) then
    return { left = not centers.kindOf(place.map).left and LEFT or nil }
  end
  local room = roomOf(place.map)
  if not room or (room.gender or gender) ~= gender then return nil end
  local isIt = room.cells and isInside(room.cells, place.x, place.y) or room.mid and room.mid == place.mid
  return isIt and { left = room.left } or nil
end

-- The cell the player looks at.
function Bed.ahead(player)
  local step = AHEAD[player.facing] or AHEAD.down
  return player.cellX + step[1], player.cellY + step[2]
end

-- Whether the hour asked for is tomorrow's, `now` being the second of the day
-- one goes to sleep at.
function Bed.isTomorrow(now, hour) return now >= hour * 3600 end

-- What is said on waking up; `healed` with somebody in the party.
function Bed.words(isTomorrow, hour, healed)
  local woke = isTomorrow and Bed.WOKE_NEXT_DAY or Bed.WOKE
  return woke:format(hour) .. (healed and Bed.HEALED or "")
end

-- The dark, the party's rest in it, the new hour, and the light with a line
-- that says it: the colours do not show inside a house.
local function sleep(ui, night, hour, done)
  local Fade, party = ui.Fade, night.party()
  local isTomorrow = Bed.isTomorrow(night.now(), hour)
  local words = Bed.words(isTomorrow, hour, #party > 0)
  Fade.begin(Fade.MODE.TO_BLACK, 2, function()
    night.rest(party, function()
      night.wake(hour, isTomorrow)
      Fade.begin(Fade.MODE.FROM_BLACK, 2, function() ui.Message.show(words, { done = done }) end)
    end)
  end)
end

-- The question.  `ui` has the engine's Message, Choice and Fade; `night` is
-- what sleeping takes: now(), the second of the day; party();
-- rest(party, done), which heals it; and wake(hour, isTomorrow),
-- which moves the time.  `done(hasSlept)`, if any, is called when all of it is
-- over.
function Bed.ask(ui, night, left, done)
  done = done or function() end
  local labels = {}
  for i, choice in ipairs(Bed.CHOICES) do labels[i] = choice.label end
  labels[#labels + 1] = Bed.CANCEL
  ui.Message.showStay(Bed.QUESTION, { speed = 0 })
  ui.Choice.multi(labels, 0, function(index)
    ui.Message.closeStay()
    local choice = Bed.CHOICES[index + 1]
    if not choice then return done(false) end
    sleep(ui, night, choice.hour, function() done(true) end)
  end, { left = left or 19, top = 5, maxRight = 29 })
end

-- The menu's column for a bed that the player of `facing` looks at, where it
-- does not cover it.
function Bed.menuFor(facing) return facing == "right" and LEFT or nil end

-- Whether the player stands free on the map, with nothing else going on.
local function isFree(engine)
  local vm = engine.Space.vm
  return engine.Field.running and not engine.Field.locked and not engine.Runtime.uiBusy()
    and not (vm and vm.isRunning and vm:isRunning()) and not engine.Player.moving
end

-- `engine` has the modules Bed.ask takes and Field, Runtime, Space, Player
-- and Map; `centers` is src/CenterBeds.lua; `gender()` is the player's, nil
-- to leave the beds as the game's; `night` as Bed.ask takes it.
function Bed.install(engine, centers, gender, night)
  local Field, Map, Player = engine.Field, engine.Map, engine.Player
  local interact = Field.interact
  function Field.interact(...)
    local wasFree = isFree(engine)
    local answered = interact(...)
    if answered or not wasFree or not isFree(engine) then return answered end
    local who = gender()
    if not who then return answered end
    local x, y = Bed.ahead(Player)
    local mid = Map.worldMidAt(x, y, Map.currentDef())
    local bed = Bed.at({ map = Map.current, x = x, y = y, mid = mid }, who, centers)
    if not bed then return answered end
    Bed.ask(engine, night, bed.left)
    return true
  end
end

return Bed
