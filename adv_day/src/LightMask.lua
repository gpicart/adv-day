-- What shines on each metatile of a tileset (docs/dev/day-night-plan.md,
-- "The lights"): the boxes of src/LightTiles.lua over the pixels of the
-- player's own import.
local LightMask = {}

LightMask.SIZE = 16
-- A window's frame and lines are darker than this.
LightMask.DARK = 0.45
-- What a "glass" pixel has more of blue than of red.
LightMask.BLUE = 12 / 255

local TABLES = {
  emerald = { "hoenn", "emerald" }, ruby = { "hoenn", "ruby" }, sapphire = { "hoenn", "ruby" },
  firered = { "kanto" }, leafgreen = { "kanto" },
}

local function isDark(r, g, b) return 0.3 * r + 0.59 * g + 0.11 * b < LightMask.DARK end

local SHINES = {
  light = function(r, g, b) return not isDark(r, g, b) end,
  dark = isDark,
  glass = function(r, g, b) return not isDark(r, g, b) and b - r >= LightMask.BLUE end,
}
SHINES.lamps, SHINES.small, SHINES.smallDark = SHINES.light, SHINES.light, SHINES.dark
SHINES.wall = SHINES.glass
LightMask.SHINES = SHINES

-- "x,y,w,h x,y,w,h" as a list of { x, y, w, h }.
function LightMask.boxes(text)
  local out = {}
  for x, y, w, h in text:gmatch("(%d+),(%d+),(%d+),(%d+)") do
    out[#out + 1] = { tonumber(x), tonumber(y), tonumber(w), tonumber(h) }
  end
  return out
end

-- Adds a kind of light to a metatile's row, which may have more than one.
local function addPart(row, kind, text)
  row = row or { parts = {} }
  row.parts[#row.parts + 1] = { boxes = LightMask.boxes(text), shines = SHINES[kind] }
  row.lamp = row.lamp or kind == "lamps"
  row.small = row.small or kind == "small" or kind == "smallDark"
  row.wall = row.wall or kind == "wall"
  return row
end

-- Adds a tileset's metatiles to `rows`.
local function addRows(rows, kinds)
  for kind, metatiles in pairs(kinds or {}) do
    for mid, text in pairs(metatiles) do rows[mid] = addPart(rows[mid], kind, text) end
  end
end

-- The two tilesets of a pair: "general__rustboro" says them, and a name of
-- the engine's own ("pewter_outdoor") is general's and one more.
local function tilesets(pair)
  local first, second = pair:match("^(.-)__(.+)$")
  return first or "general", second or pair
end

-- The lists for a pair, and the pair as its game calls it: a region that "A
-- Tale Across the Sea" adds to Emerald puts its name first
-- ("kanto.general__pallet_town"), and has its own.
local function listsFor(tiles, version, pair)
  local region, own = pair:match("^(%l+)%.(.+)$")
  if region then return tiles[region] and { region } or {}, own end
  return TABLES[version] or {}, pair
end

-- The lit metatiles of a pair of tilesets in a game; nil when it has none.
function LightMask.rows(tiles, version, pair)
  local rows = {}
  local lists, own = listsFor(tiles, version, pair)
  local first, second = tilesets(own)
  for _, name in ipairs(lists) do
    addRows(rows, tiles[name][first])
    addRows(rows, tiles[name][second])
  end
  return next(rows) and rows or nil
end

-- The lights a pair of Kanto's has on one metatile, by kind.
local function lightsLike(tiles, pair, mid, add)
  for _, name in ipairs({ tilesets(pair) }) do
    for kind, metatiles in pairs(tiles.kanto and tiles.kanto[name] or {}) do
      if metatiles[mid] then add(kind, metatiles[mid]) end
    end
  end
end

-- The lit metatiles of a map drawn by another mod ("A Tale Across the Sea",
-- for Johto), which says of each one: `like`, the metatiles of Kanto it is made
-- of, { pair, metatile }, and `boxes`, by kind, where its own drawing shines.
-- A kind this mod does not know is left dark.
function LightMask.drawnRows(tiles, drawn)
  local rows = {}
  for mid, block in pairs(drawn) do
    local function add(kind, text)
      if SHINES[kind] then rows[mid] = addPart(rows[mid], kind, text) end
    end
    for _, like in ipairs(block.like or {}) do lightsLike(tiles, like[1], like[2], add) end
    for kind, text in pairs(block.boxes or {}) do add(kind, text) end
  end
  return next(rows) and rows or nil
end

-- A pixel as the map shows it: the metatile's upper layer over the lower.
local function pixelAt(tileset, x, y)
  if tileset.overImageData then
    local r, g, b, a = tileset.overImageData:getPixel(x, y)
    if a > 0.5 then return r, g, b end
  end
  return tileset.imageData:getPixel(x, y)
end

-- Copies to `data` the pixels of a metatile that shine; `ox`, `oy` is its
-- corner in the atlas.  Answers the middle of what it lit, nil if nothing.
local function lightOne(data, tileset, row, ox, oy)
  local x0, y0, x1, y1
  for _, part in ipairs(row.parts) do
    for _, box in ipairs(part.boxes) do
      for y = box[2], box[2] + box[4] - 1 do
        for x = box[1], box[1] + box[3] - 1 do
          local r, g, b = pixelAt(tileset, ox + x, oy + y)
          if part.shines(r, g, b) then
            data:setPixel(ox + x, oy + y, r, g, b, 1)
            x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
            x1, y1 = math.max(x1 or x, x), math.max(y1 or y, y)
          end
        end
      end
    end
  end
  if x0 then return (x0 + x1 + 1) / 2, (y0 + y1 + 1) / 2 end
end

-- Fills `data`, as big as the tileset's atlas and clear, with what shines.
-- Answers, by metatile, where: { x, y } its corner in the atlas, { cx, cy }
-- the middle of the light, and whether it is a `lamp`, a `small` one or
-- part of a `wall`.
function LightMask.fill(data, tileset, rows)
  local places = {}
  for mid, row in pairs(rows) do
    local slot = tileset.midToSlot[mid]
    if slot then
      local x = slot % tileset.cols * LightMask.SIZE
      local y = math.floor(slot / tileset.cols) * LightMask.SIZE
      local cx, cy = lightOne(data, tileset, row, x, y)
      if cx then
        places[mid] = { x = x, y = y, cx = cx, cy = cy, lamp = row.lamp, small = row.small, wall = row.wall }
      end
    end
  end
  return places
end

return LightMask
