-- The first time the player comes into a POKéMON CENTER with a bed
-- (src/CenterBeds.lua), they walk up to the nurse and she says what it is
-- for.
--
-- It is one of the map's own "on frame" scripts, which the engine starts as
-- soon as the player is through the door, and it is taken out when it runs.
local BedNews = {}

BedNews.KEY = "adv_day:bed"
BedNews.COME, BedNews.LOOK = 0x7AD0400, 0x7AD0401

local PLAYER = 255
local LOOK_UP, LOOK_LEFT, LOOK_RIGHT, WALK_UP, SURPRISED, END = 0x01, 0x02, 0x03, 0x11, 0x62, 0xFE
local NEAR = 3 -- rows from the nurse, for both and the bed to be seen

-- `side`: "left" or "right".
function BedNews.text(side)
  return ("Hello! Our POKéMON CENTERS have a\nbed for TRAINERS now.\\p"
    .. "It's in the corner on the %s.\nLie down whenever you like, and\\l"
    .. "sleep until the morning, the day\\lor the night.\\p"
    .. "Your POKéMON will wake up as\nhealthy as if you had seen me!"):format(side)
end

local function script()
  return {
    { op = "lockall" }, { op = "callnative", BedNews.COME },
    { op = "message", BedNews.KEY .. ":words" }, { op = "waitmessage" }, { op = "waitbuttonpress" },
    { op = "closemessage" }, { op = "callnative", BedNews.LOOK }, { op = "releaseall" }, { op = "end" },
  }
end

local function frames(events)
  events.mapScripts = events.mapScripts or {}
  events.mapScripts.onFrame = events.mapScripts.onFrame or {}
  return events.mapScripts.onFrame
end

function BedNews.withdraw(events)
  local list = frames(events)
  for i = #list, 1, -1 do
    if list[i].script == BedNews.KEY then table.remove(list, i) end
  end
end

-- On entering a map.  Where something else begins at the door, as Bill's
-- scene on One Island or Advance Moves' first tutor, the bed waits for the
-- next Center.  `env` as in install.
function BedNews.prepare(env, mapId)
  local kind, bundle = env.centers.kindOf(mapId), env.bundle()
  local events = kind and bundle and bundle.events[mapId]
  if not events then return end
  BedNews.withdraw(events)
  if env.story.told() or not env.moves() or not env.atDoor() or #frames(events) > 0 then return end
  bundle.text[BedNews.KEY .. ":words"] = env.toText(BedNews.text(kind.left and "left" or "right"))
  bundle.scripts[BedNews.KEY] = script()
  table.insert(frames(events), { var = 1, value = 1, script = BedNews.KEY }) -- always
end

-- The player's steps from the door to near the nurse, as far as nobody is in
-- the way.
function BedNews.steps(from, nurse, isFree)
  local out = {}
  for y = from.y - 1, nurse.y + NEAR, -1 do
    if not isFree(from.x, y) then break end
    out[#out + 1] = WALK_UP
  end
  out[#out + 1], out[#out + 2] = LOOK_UP, END
  return out
end

-- `env` = { Natives, centers = src/CenterBeds.lua, bundle(), currentMap(),
--   toText(s), atDoor(), moves(): whether the bed moves the hour, player():
--   { x, y }, isFree(x, y), who(x, y): the number of who stands there,
--   walk(number, bytes, done), story = { told(), tell() } }
function BedNews.install(env, events)
  local allow, yield = env.Natives.ALLOW, env.Natives.yieldHost
  allow["native:" .. BedNews.COME] = function(ctx, adapters)
    local map = env.currentMap()
    local nurse = env.centers.kindOf(map).nurse
    BedNews.withdraw(env.bundle().events[map])
    env.story.tell()
    return yield(ctx, adapters, function(done)
      env.walk(PLAYER, BedNews.steps(env.player(), nurse, env.isFree), function()
        local number = env.who(nurse.x, nurse.y)
        if number then env.walk(number, { SURPRISED, END }, done) else done() end
      end)
    end)
  end
  allow["native:" .. BedNews.LOOK] = function(ctx, adapters)
    local side = env.centers.kindOf(env.currentMap()).left and LOOK_LEFT or LOOK_RIGHT
    return yield(ctx, adapters, function(done) env.walk(PLAYER, { side, END }, done) end)
  end
  events:on("map.entered", function(event) BedNews.prepare(env, event and event.mapId) end, -950)
end

return BedNews
