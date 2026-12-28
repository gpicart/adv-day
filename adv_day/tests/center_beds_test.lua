-- The beds of the POKéMON CENTERS (src/CenterBeds.lua, src/BedCorner.lua,
-- src/BedBlocks.lua, src/BlockSheet.lua): run from the repository's root with
-- luajit adv_day/tests/center_beds_test.lua.
package.path = "./?.lua;" .. package.path
local BedBlocks = require("adv_day.src.BedBlocks")
local BedCorner = require("adv_day.src.BedCorner")
local BlockSheet = require("adv_day.src.BlockSheet")
local CenterBeds = require("adv_day.src.CenterBeds")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check
local KINDS = CenterBeds.KINDS

-- Which Centers.
for map, kind in pairs({
  EM_OLDALE_TOWN_POKEMON_CENTER_1F = "hoenn", RU_MAUVILLE_CITY_POKEMON_CENTER_1F = "hoennLeft",
  FR_ROUTE_4_POKEMON_CENTER_1F = "kanto", FR_CELADON_CITY_POKEMON_CENTER_1F = "kantoLeft",
  FR_INDIGO_PLATEAU_POKEMON_CENTER_1F = "kantoLeague", SEVII_ONE_ISLAND_POKECENTER = "oneIsland",
  JO_AZALEA_CENTER = "johto", JO_GOLDENROD_CENTER = "johtoLeft", JO_LEAGUE_CENTER = "johtoLeague",
}) do
  check(CenterBeds.kindOf(map) == KINDS[kind], map .. " is " .. kind)
end
for _, map in ipairs({ "EM_OLDALE_TOWN_POKEMON_CENTER_2F", "EM_MOSSDEEP_CITY_SPACE_CENTER_1F", "FR_TRADE_CENTER",
  "EM_EVER_GRANDE_CITY_POKEMON_LEAGUE_1F", "JO_RUINS_RESEARCH_CENTER", "SEVII_ONE_ISLAND_POKECENTER_2F" }) do
  check(CenterBeds.kindOf(map) == nil, map .. " has none")
end
check(CenterBeds.kindOf(nil) == nil, "nor does no map")
check(#CenterBeds.ORDER == 9, "every kind is numbered")

-- The picture.
local right, left = BedCorner.picture(KINDS.kanto), BedCorner.picture(KINDS.kantoLeft)
local isMirror = true
for at = 0, 48 * 80 - 1 do
  local x = at % 48
  isMirror = isMirror and right[at] == left[at - x + 47 - x]
end
check(isMirror, "the wall on the left has the mirror of the other")
check(BedCorner.cell(right, 1, 2)[100] and not BedCorner.cell(BedCorner.picture(KINDS.hoennLeft), 1, 2)[100],
  "a rug, but not in Mauville")

-- A room as big as a Center, with the corner's blocks.
local function room(kind)
  local layout = { width = 15, height = 10, cells = {}, overrides = {}, pair = kind.pair }
  for i = 1, 150 do layout.cells[i] = { mid = 1, coll = 0, elev = 3 } end
  for row, mids in ipairs(kind.base) do
    for column, mid in ipairs(mids) do layout.cells[(kind.y + row - 1) * 15 + kind.x + column] =
      { mid = mid, coll = 0, elev = 3 } end
  end
  return layout
end
local shared = room(KINDS.kanto)
local ours = CenterBeds.furnished(KINDS.kanto, shared, BedBlocks.numberOf)
local function cell(layout, x, y) return layout.cells[y * 15 + x + 1] end
for y, coll in pairs({ [1] = 0, [2] = 7, [3] = 7, [4] = 7, [5] = 0 }) do
  check(cell(ours, 14, y).coll == coll and cell(ours, 14, y).mid >= 0x600, "row " .. y .. " of the wall")
end
check(cell(ours, 13, 3).coll == 0 and cell(ours, 13, 3).mid >= 0x600 and cell(ours, 13, 3).elev == 3,
  "the rug is to walk on")
check(cell(shared, 14, 3).mid == 0x2be, "the game's room stays as it was")
cell(shared, 14, 2).mid = 5
check(CenterBeds.furnished(KINDS.kanto, shared, BedBlocks.numberOf) == nil, "not in a corner we do not know")
check(CenterBeds.furnished(KINDS.kantoLeague, shared, BedBlocks.numberOf) == nil, "nor out of the room")

local people = { { x = 14, y = 4 }, { x = 14, y = 7 }, { x = 13, y = 4 } }
CenterBeds.makeRoom(KINDS.kanto, people)
check(people[1].y == 5 and people[2].y == 7 and people[3].y == 4, "who stood there waits at the bed's feet")

-- The engine's maps.
local def, behaved = { midLayout = room(KINDS.johto) }, 0
local other = { midLayout = def.midLayout }
local Map = { ensureMidLayout = function(_, _, d) return d.midLayout end }
CenterBeds.install({
  Map = Map, blocks = { numberOf = BedBlocks.numberOf, behave = function() behaved = behaved + 1 end },
  maps = function() return { JO_AZALEA_CENTER = def } end,
  events = function() return { JO_AZALEA_CENTER = { objects = people } } end,
})
local first = Map.ensureMidLayout(nil, "JO_AZALEA_CENTER", def)
check(first == def.midLayout and first ~= other.midLayout and behaved == 1, "a Center gets its bed")
check(Map.ensureMidLayout(nil, "JO_AZALEA_CENTER", def) == first and behaved == 1, "once")
check(Map.ensureMidLayout(nil, "JO_ROUTE30", other) == other.midLayout, "other maps are left alone")

-- The files of a set of tiles: every block the corners stand on, in one
-- colour (1:1), with colour 2 over it in the sheet of what goes over people.
local function word(value) return string.char(value % 256, math.floor(value / 256)) end
local function sheet(pixel)
  local ids, pixels, seen = {}, {}, {}
  for _, kind in pairs(KINDS) do
    for _, mids in ipairs(kind.pair == "network" and kind.base or {}) do
      for _, mid in ipairs(mids) do
        if not seen[mid] then
          seen[mid], ids[#ids + 1], pixels[#pixels + 1] = true, word(mid), string.char(pixel):rep(256)
        end
      end
    end
  end
  return "SVMI\1\0" .. word(#ids) .. word(16) .. word(math.ceil(#ids / 16)) .. table.concat(ids) .. table.concat(pixels)
end
local GRAY = { 160, 160, 160 }
local palettes = "SVMPAL\0\0" .. ("\0\0"):rep(16 + 2) .. word(BlockSheet.value(GRAY)) .. ("\0\0"):rep(256 - 19)
local files = { ["mids.idx"] = sheet(0x11), ["mids_mid.idx"] = sheet(0), ["mids_over.idx"] = sheet(0x12),
  ["palettes.bin"] = palettes }
local reads = 0
local cache = {
  read = function(_, rel) reads = reads + 1; return files[rel:match("[^/]+$")] end,
  assetWorkerSpec = function() return "worker" end,
}
local Tiles = { _cache = cache, get = function() end, prefetch = function() end }
BedBlocks.install(Tiles)
Tiles.get("kanto.network")
local function read(name, pair) return cache:read("data/native/" .. (pair or "network") .. "/" .. name) end

local under, over, colors = read("mids.idx"), read("mids_over.idx"), read("palettes.bin")
local slots, count = BlockSheet.slots(under)
local bed = BedBlocks.numberOf(KINDS.johto, 2, 2)
local pixels = BlockSheet.block(under, slots[bed], count)
check(slots[0x281] and slots[bed], "the new blocks go after the game's")
check(BlockSheet.block(under, slots[0x281], count) == ("\17"):rep(256), "which stay as they were")
check(pixels:byte(100) >= 13 * 16 and BlockSheet.block(over, slots[bed], count):byte(100) == 0,
  "the bed is drawn, with nothing over it")
local feet = BedBlocks.numberOf(KINDS.kanto, 2, 4)
local shade = BlockSheet.color(colors, BlockSheet.block(under, slots[feet], count):byte(10 + 16 + 1))
check(shade[1] < GRAY[1] and shade[1] > 100, "the shadow is what was there, darker")
check(BlockSheet.color(colors, 0x12)[1] == GRAY[1], "the game's colours stay")
check(read("mids.idx", "kanto.network") == under, "the region across the sea has them too")
check(read("mids.idx", "general__saffron") == files["mids.idx"], "other sets of tiles are left alone")
local before = reads
read("mids.idx")
check(reads == before, "they are built once")
Tiles.get("network")
Tiles._cache = { read = cache.read }
Tiles.get("network")
check(read("mids.idx") == under, "and never twice")
check(cache:assetWorkerSpec("", "pair", "network") == nil and cache:assetWorkerSpec("", "pair", "x") == "worker",
  "the engine's worker does not read these by itself")

local interactions = { behaviors = { network = { [0x2be] = 9 } } }
BedBlocks.behave(interactions, "network")
check(interactions.behaviors.network[bed] == 9, "a new block behaves as the one below")
t.finish()
