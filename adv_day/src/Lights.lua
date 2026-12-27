-- The windows and lamps that light up in the evening and at night
-- (docs/dev/day-night-plan.md, "The lights"): when, and which of them are on
-- the screen.  What shines on a tile is src/LightMask.lua's, the painting
-- src/LightPaint.lua's.
local Lights = {}

local HOUR = 3600
-- On little by little in the half hour before the evening, off in the one
-- before the morning.
Lights.ON, Lights.OFF, Lights.BLEND = 18 * HOUR, 4 * HOUR, HOUR / 2
-- The halo is weaker while there is still light in the sky.
Lights.DUSK, Lights.NIGHT = 0.4, 20 * HOUR
-- A lamp's halo is seen from this many tiles off the screen.
Lights.MARGIN = 3

local function clamp(value) return math.max(0, math.min(1, value)) end

-- How strong the lights are at `seconds` of the day, and their halo.
function Lights.at(seconds)
  if seconds < Lights.OFF then return clamp((Lights.OFF - seconds) / Lights.BLEND), 1 end
  local night = clamp((seconds - Lights.NIGHT + Lights.BLEND) / Lights.BLEND)
  return clamp((seconds - Lights.ON + Lights.BLEND) / Lights.BLEND), Lights.DUSK + (1 - Lights.DUSK) * night
end

-- `env` has:
--   Map, Tiles   the engine's modules
--   Mask, tiles  src/LightMask.lua and src/LightTiles.lua
--   paint        src/LightPaint.lua's, made
--   graphics, newData
--   version()    the game being played
--   drawn(pair)  what another mod says of a pair it draws, or nil
--   light()      how strong the light and the halo are now
--   windows()    whether windows and lamps light up
--   carried      src/PlayerLight.lua's, made; nil for none
function Lights.new(env)
  local self = {}
  -- By pair of tilesets, what shines on it; false when nothing does.
  local lit = {}
  local cells, own, ready = {}, nil, false

  local function build(tileset, rows)
    local w, h = tileset.imageData:getDimensions()
    local data = env.newData(w, h)
    local places = env.Mask.fill(data, tileset, rows)
    local image = env.graphics.newImage(data)
    image:setFilter("nearest", "nearest")
    for _, place in pairs(places) do
      place.quad = env.graphics.newQuad(place.x, place.y, env.Mask.SIZE, env.Mask.SIZE, w, h)
    end
    return { tileset = tileset, image = image, places = places }
  end

  -- A map loaded again has new tilesets.
  local function litOf(pair)
    local tileset = env.Tiles.get(pair)
    if not (tileset and tileset.imageData and tileset.midToSlot) then return nil end
    local known = lit[pair]
    if known and known.tileset == tileset then return known end
    local drawn = env.drawn and env.drawn(pair)
    local rows = drawn and env.Mask.drawnRows(env.tiles, drawn) or env.Mask.rows(env.tiles, env.version(), pair)
    lit[pair] = rows and build(tileset, rows) or { tileset = tileset, places = {} }
    return lit[pair]
  end

  -- The lights on a screen of `w` by `h` pixels and round it.
  function self.visible(camX, camY, w, h)
    local out, size, margin = {}, env.Mask.SIZE, Lights.MARGIN
    local def = env.Map.currentDef()
    local last, known
    for y = math.floor(camY / size) - margin, math.floor((camY + h) / size) + margin do
      for x = math.floor(camX / size) - margin, math.floor((camX + w) / size) + margin do
        local mid, pair = env.Map.worldMidAt(x, y, def)
        -- Most tiles are of the same pair as the one before.
        if pair ~= last then last, known = pair, pair and litOf(pair) end
        local place = known and known.places[mid]
        if place then
          out[#out + 1] = { x = x * size - camX, y = y * size - camY, image = known.image, place = place }
        end
      end
    end
    return out
  end

  -- Before the weather: which lights there are, the player's with them, and the scene as it is.
  function self.before(camX, camY)
    ready = false
    local canvas = env.graphics.getCanvas()
    if not (canvas and camX and camY) or env.light() <= 0 then return end
    cells = env.windows() and self.visible(camX, camY, canvas:getDimensions()) or {}
    own = env.carried and env.carried.at(camX, camY)
    if #cells == 0 and not own then return end
    env.paint.keep(canvas)
    ready = true
  end

  -- After the hour's colour.
  function self.after()
    if ready then env.paint.draw(cells, own, env.light()) end
    ready = false
  end

  return self
end

return Lights
