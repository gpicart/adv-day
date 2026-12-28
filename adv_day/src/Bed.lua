-- The bed of the player's room and those of the POKéMON CENTERS
-- (docs/dev/day-night-plan.md, "The bed"): A on one asks until when to
-- sleep, and the hour moves there.  It does not heal.
local Bed = {}

Bed.QUESTION = "Sleep until when?"
Bed.CANCEL = "CANCEL"
Bed.WOKE = "You woke up at %d:00."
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

-- The question, then the dark, the new hour and a line that says it: the
-- colours do not show inside a house.  `ui` has the engine's Message, Choice
-- and Fade; `setHour` moves the clock.
function Bed.ask(ui, setHour, left)
  local labels = {}
  for i, choice in ipairs(Bed.CHOICES) do labels[i] = choice.label end
  labels[#labels + 1] = Bed.CANCEL
  local function sleep(choice)
    local Fade = ui.Fade
    Fade.begin(Fade.MODE.TO_BLACK, 2, function()
      setHour(choice.hour)
      Fade.begin(Fade.MODE.FROM_BLACK, 2, function() ui.Message.show(Bed.WOKE:format(choice.hour)) end)
    end)
  end
  ui.Message.showStay(Bed.QUESTION, { speed = 0 })
  ui.Choice.multi(labels, 0, function(index)
    ui.Message.closeStay()
    local choice = Bed.CHOICES[index + 1]
    if choice then sleep(choice) end
  end, { left = left or 19, top = 5, maxRight = 29 })
end

-- Whether the player stands free on the map, with nothing else going on.
local function isFree(engine)
  local vm = engine.Space.vm
  return engine.Field.running and not engine.Field.locked and not engine.Runtime.uiBusy()
    and not (vm and vm.isRunning and vm:isRunning()) and not engine.Player.moving
end

-- `engine` has the modules Bed.ask takes and Field, Runtime, Space, Player
-- and Map; `centers` is src/CenterBeds.lua; `gender()` is the player's, nil
-- to leave the beds as the game's.
function Bed.install(engine, centers, gender, setHour)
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
    Bed.ask(engine, setHour, bed.left)
    return true
  end
end

return Bed
