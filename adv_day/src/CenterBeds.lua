-- Which POKéMON CENTERS have a bed and where: a corner of each (see
-- src/BedCorner.lua) with blocks of ours over the ones it had
-- (src/BedBlocks.lua).
local CenterBeds = {}

-- The blocks and what is on them, by row, before the bed comes: the corner
-- goes only where they are these.
local HOENN = { { 0x215, 0x216, 0x217 }, { 0x21d, 0x21e, 0x21f }, { 0x202, 0x202, 0x227 }, { 0x202, 0x202, 0x227 },
  { 0x202, 0x202, 0x227 } }
local HOENN_LEFT = { { 0x210, 0x211, 0x271 }, { 0x218, 0x219, 0x279 }, { 0x220, 0x226, 0x234 },
  { 0x220, 0x202, 0x202 }, { 0x280, 0x281, 0x202 } }
local KANTO = { { 0x29e, 0x29f, 0x2ae }, { 0x2c6, 0x2b7, 0x2b6 }, { 0x281, 0x281, 0x2be }, { 0x281, 0x281, 0x281 },
  { 0x2fd, 0x281, 0x281 } }
local KANTO_LEFT = { { 0x2a8, 0x28d, 0x2cb }, { 0x2b0, 0x294, 0x2cd }, { 0x2b8, 0x281, 0x281 },
  { 0x2b8, 0x281, 0x281 }, { 0x2d0, 0x2d1, 0x281 } }
local LEAGUE = { { 0x2cb, 0x2cc, 0x2ae }, { 0x2cd, 0x2ce, 0x2b6 }, { 0x281, 0x281, 0x2be }, { 0x281, 0x281, 0x281 },
  { 0x29d, 0x2fd, 0x281 } }
local ONE_ISLAND = { { 0x343, 0x344, 0x282 }, { 0x282, 0x282, 0x282 }, { 0x281, 0x281, 0x281 },
  { 0x281, 0x281, 0x281 }, { 0x2fd, 0x2f5, 0x2a2 } }

local HOENN_PAIR, KANTO_PAIR = "building__pokemon_center", "network"
local NURSE = { x = 7, y = 2 }

-- `x`, `y`: the corner's upper left cell; `look`: a row of BedArt.LOOKS;
-- `left`: against the wall on the left; `nurse`: her cell.
CenterBeds.KINDS = {
  hoenn = { pair = HOENN_PAIR, look = "hoenn", x = 11, y = 1, base = HOENN, nurse = NURSE },
  hoennLeft = { pair = HOENN_PAIR, look = "hoenn", x = 0, y = 1, base = HOENN_LEFT, nurse = NURSE, left = true,
    noRug = true },
  kanto = { pair = KANTO_PAIR, look = "kanto", x = 12, y = 1, base = KANTO, nurse = NURSE },
  kantoLeft = { pair = KANTO_PAIR, look = "kanto", x = 0, y = 1, base = KANTO_LEFT, nurse = NURSE, left = true },
  kantoLeague = { pair = KANTO_PAIR, look = "kanto", x = 22, y = 9, base = LEAGUE, nurse = { x = 13, y = 10 } },
  oneIsland = { pair = KANTO_PAIR, look = "kanto", x = 16, y = 5, base = ONE_ISLAND, nurse = { x = 5, y = 2 } },
  johto = { pair = KANTO_PAIR, look = "johto", x = 12, y = 1, base = KANTO, nurse = NURSE },
  johtoLeft = { pair = KANTO_PAIR, look = "johto", x = 0, y = 1, base = KANTO_LEFT, nurse = NURSE, left = true },
  johtoLeague = { pair = KANTO_PAIR, look = "johto", x = 22, y = 9, base = LEAGUE, nurse = { x = 13, y = 10 } },
}
-- In the same order always: the blocks are numbered by it.
CenterBeds.ORDER = { "hoenn", "hoennLeft", "kanto", "kantoLeft", "kantoLeague", "oneIsland", "johto", "johtoLeft",
  "johtoLeague" }

-- The Centers unlike the others of their region.  In Mauville, Celadon and
-- Goldenrod the wall on the right is where Advance Learn's family stands.
local OTHERS = {
  EM_MAUVILLE_CITY_POKEMON_CENTER_1F = "hoennLeft", RU_MAUVILLE_CITY_POKEMON_CENTER_1F = "hoennLeft",
  SA_MAUVILLE_CITY_POKEMON_CENTER_1F = "hoennLeft",
  FR_CELADON_CITY_POKEMON_CENTER_1F = "kantoLeft", FR_INDIGO_PLATEAU_POKEMON_CENTER_1F = "kantoLeague",
  SEVII_ONE_ISLAND_POKECENTER = "oneIsland",
  JO_GOLDENROD_CENTER = "johtoLeft", JO_LEAGUE_CENTER = "johtoLeague", JO_RUINS_RESEARCH_CENTER = false,
}
local BY_REGION = {
  { "^[ERS][MUA]_.*_POKEMON_CENTER_1F$", "hoenn" }, { "^FR_.*_POKEMON_CENTER_1F$", "kanto" },
  { "^JO_.*_CENTER$", "johto" },
}

-- The row of KINDS of a map, or nil.
function CenterBeds.kindOf(mapId)
  local name = OTHERS[mapId or ""]
  if name ~= nil then return CenterBeds.KINDS[name] end
  for _, row in ipairs(BY_REGION) do
    if (mapId or ""):find(row[1]) then return CenterBeds.KINDS[row[2]] end
  end
end

local BED_ROWS, TABLE_ROW, SOLID = { [2] = true, [3] = true }, 1, 7

-- What stands on a cell of a corner, from 0: "bed", "table" or nil.
function CenterBeds.thing(kind, column, row)
  if column ~= (kind.left and 0 or 2) then return nil end
  return row == TABLE_ROW and "table" or BED_ROWS[row] and "bed" or nil
end

-- Whether the cell of the map is of its bed.
function CenterBeds.isBed(mapId, x, y)
  local kind = CenterBeds.kindOf(mapId)
  return kind ~= nil and CenterBeds.thing(kind, x - kind.x, y - kind.y) == "bed"
end

local function eachCell(kind, visit)
  for row, mids in ipairs(kind.base) do
    for column, mid in ipairs(mids) do visit(column - 1, row - 1, mid) end
  end
end

local function fits(kind, layout)
  if kind.x + 3 > layout.width or kind.y + 5 > layout.height then return false end
  local same = true
  eachCell(kind, function(column, row, mid)
    local cell = layout.cells[(kind.y + row) * layout.width + kind.x + column + 1]
    same = same and cell ~= nil and cell.mid == mid
  end)
  return same
end

-- A layout like `layout` with the bed in it, or nil when the corner is not
-- the one we know.  A copy: Johto's Centers share Viridian's.
-- `numberOf(kind, column, row)`: src/BedBlocks.lua.
function CenterBeds.furnished(kind, layout, numberOf)
  if not fits(kind, layout) then return nil end
  local out, cells = setmetatable({}, getmetatable(layout)), {}
  for key, value in pairs(layout) do out[key] = value end
  for i, cell in ipairs(layout.cells) do cells[i] = cell end
  eachCell(kind, function(column, row)
    local number, at = numberOf(kind, column, row), (kind.y + row) * layout.width + kind.x + column + 1
    local was = cells[at]
    local isSolid = CenterBeds.thing(kind, column, row) ~= nil
    if number then cells[at] = { mid = number, coll = isSolid and SOLID or was.coll, elev = was.elev } end
  end)
  out.cells, out.overrides = cells, {}
  return out
end

-- Whoever stands where the bed goes waits at its feet.
function CenterBeds.makeRoom(kind, people)
  local column = kind.x + (kind.left and 0 or 2)
  for _, person in ipairs(people or {}) do
    if person.x == column and CenterBeds.thing(kind, person.x - kind.x, person.y - kind.y) then
      person.y = kind.y + 4
    end
  end
end

-- `env` = { Map, blocks = src/BedBlocks.lua's, maps(), events() }: the
-- engine's maps by name and their people.
function CenterBeds.install(env)
  local ensure, seen = env.Map.ensureMidLayout, setmetatable({}, { __mode = "k" })
  function env.Map.ensureMidLayout(game, mapId, def, ...)
    local layout = ensure(game, mapId, def, ...)
    local kind = CenterBeds.kindOf(mapId)
    def = kind and (def or env.maps(game)[mapId])
    local events = kind and env.events()
    if not (layout and def and events) or seen[def] then return layout end
    seen[def] = true
    local ours = CenterBeds.furnished(kind, layout, env.blocks.numberOf)
    if not ours then return layout end
    env.blocks.behave(layout.pair or def.pair)
    CenterBeds.makeRoom(kind, events[mapId] and (events[mapId].objects or events[mapId].objectEvents))
    def.midLayout = ours
    return ours
  end
end

return CenterBeds
