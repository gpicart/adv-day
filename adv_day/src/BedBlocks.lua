-- The blocks of the POKéMON CENTERS' beds: the ones the corner had, with the
-- bed drawn on them (src/BedCorner.lua).  They go after the blocks of the
-- game's own set of tiles as it is read; the player's import stays as it is.
local folder = (...):gsub("[^.]+$", "")
local BedCorner = require(folder .. "BedCorner")
local BlockSheet = require(folder .. "BlockSheet")
local CenterBeds = require(folder .. "CenterBeds")

local BedBlocks = {}

local FIRST = 0x600 -- past the blocks a game, or another mod, has
local FREE, LAST = 13, 15 -- the palettes no Center uses
local SHADE = 0.8
local UNDER, PALETTES = "mids.idx", "palettes.bin"
local FILES = { UNDER, "mids_mid.idx", "mids_over.idx", PALETTES }

-- Every block, in order: { number, kind, base, art }; `art` as
-- BedCorner.cell gives it.
local function list()
  local out = {}
  for _, name in ipairs(CenterBeds.ORDER) do
    local kind = CenterBeds.KINDS[name]
    local picture = BedCorner.picture(kind)
    for row = 0, BedCorner.ROWS - 1 do
      for column = 0, BedCorner.COLUMNS - 1 do
        local art = BedCorner.cell(picture, column, row)
        if art then
          out[#out + 1] = { number = FIRST + #out, kind = kind, column = column, row = row,
            base = kind.base[row + 1][column + 1], art = art }
        end
      end
    end
  end
  return out
end

local blocks
local function all()
  blocks = blocks or list()
  return blocks
end

-- The number of a corner's cell, or nil where nothing is drawn.
function BedBlocks.numberOf(kind, column, row)
  for _, block in ipairs(all()) do
    if block.kind == kind and block.column == column and block.row == row then return block.number end
  end
end

-- Gives out the free palettes' places: index(color) is a pixel's byte.
local function newInks()
  local inks, count = { values = {} }, 0
  local byValue = {}
  function inks.index(color)
    local value = BlockSheet.value(color)
    if not byValue[value] then
      local palette = FREE + math.floor(count / 15)
      assert(palette <= LAST, "too many colours for the beds")
      byValue[value] = palette * BlockSheet.PALETTE + count % 15 + 1
      inks.values[byValue[value]], count = value, count + 1
    end
    return byValue[value]
  end
  return inks
end

-- What is seen of a block at a pixel, through its three sheets.
local function seen(under, middle, over, at)
  local top, between = over:byte(at), middle:byte(at)
  return top % 16 > 0 and top or between % 16 > 0 and between or under:byte(at)
end

-- A block's pixels in each of the three sheets: the bed's are below the
-- people, with nothing of the old block over them.
local function drawn(block, bases, inks, palettes)
  local under, middle, over = {}, {}, {}
  for at = 1, BlockSheet.SIZE do
    local color = block.art[at - 1]
    if color == BedCorner.SHADOW then
      local lit = BlockSheet.color(palettes, seen(bases[1], bases[2], bases[3], at))
      color = { lit[1] * SHADE, lit[2] * SHADE, lit[3] * SHADE }
    end
    under[at] = string.char(color and inks.index(color) or bases[1]:byte(at))
    middle[at] = color and "\0" or bases[2]:sub(at, at)
    over[at] = color and "\0" or bases[3]:sub(at, at)
  end
  return { table.concat(under), table.concat(middle), table.concat(over) }
end

local function hasBeds(pair, slots)
  for _, block in ipairs(all()) do
    if block.kind.pair == pair then return slots[block.number] ~= nil end
  end
end

-- The four files of a set of tiles with the beds' blocks, by name.  `files`:
-- the same as the game has them; nil when they have the beds already.
function BedBlocks.build(pair, files)
  local inks, added, slots, counts = newInks(), { {}, {}, {} }, {}, {}
  for i = 1, 3 do slots[i], counts[i] = BlockSheet.slots(files[FILES[i]]) end
  if hasBeds(pair, slots[1]) then return nil end
  for _, block in ipairs(all()) do
    if block.kind.pair == pair then
      local bases = {}
      for i = 1, 3 do bases[i] = BlockSheet.block(files[FILES[i]], assert(slots[i][block.base]), counts[i]) end
      for i, pixels in ipairs(drawn(block, bases, inks, files[PALETTES])) do
        added[i][#added[i] + 1] = { block.number, pixels }
      end
    end
  end
  local out = { [PALETTES] = BlockSheet.recolored(files[PALETTES], inks.values) }
  for i = 1, 3 do out[FILES[i]] = BlockSheet.extended(files[FILES[i]], added[i]) end
  return out
end

-- The set of tiles of a Center that a pair's name is of, or nil: inside
-- A Tale Across the Sea the other region's carry its name before.
function BedBlocks.pairOf(name)
  for _, kind in pairs(CenterBeds.KINDS) do
    if name == kind.pair or name:sub(-#kind.pair - 1) == "." .. kind.pair then return kind.pair end
  end
end

local function readAll(read, cache, path)
  local files = {}
  for _, name in ipairs(FILES) do
    files[name] = read(cache, path .. name)
    if not files[name] then return nil end
  end
  return files
end

-- `cache` reads the Centers' sets of tiles with the beds in them.  The
-- engine's worker reads the import by itself: these are read here instead.
function BedBlocks.lend(cache)
  local read, spec, kept = cache.read, cache.assetWorkerSpec, {}
  function cache.read(this, rel)
    local path, folderName, name = rel:match("^(.*/native/([^/]+)/)([^/]+)$")
    local pair = path and (name == PALETTES or name:find("^mids.*%.idx$")) and BedBlocks.pairOf(folderName)
    if not pair then return read(this, rel) end
    if kept[path] == nil then
      local files = readAll(read, this, path)
      kept[path] = files and BedBlocks.build(pair, files) or false
    end
    return kept[path] and kept[path][name] or read(this, rel)
  end
  if spec then
    function cache.assetWorkerSpec(this, root, kind, key, ...)
      if kind == "pair" and BedBlocks.pairOf(tostring(key)) then return nil end
      return spec(this, root, kind, key, ...)
    end
  end
  return cache.read
end

-- New blocks answer to steps and to A as the ones below them.
function BedBlocks.behave(interactions, name)
  for _, sets in ipairs({ interactions.behaviors or {}, interactions.layers or {} }) do
    local set = sets[name]
    if set then
      for _, block in ipairs(all()) do
        if block.kind.pair == BedBlocks.pairOf(name) then set[block.number] = set[block.base] end
      end
    end
  end
end

-- Before a set of tiles is asked for, the cache in use has the beds: another
-- mod may have changed how it reads since.
function BedBlocks.install(Tiles)
  local lent
  for _, name in ipairs({ "get", "prefetch" }) do
    local original = Tiles[name]
    Tiles[name] = function(pair, ...)
      local cache = Tiles._cache
      if cache and type(pair) == "string" and BedBlocks.pairOf(pair) and cache.read ~= lent then
        lent = BedBlocks.lend(cache)
      end
      return original(pair, ...)
    end
  end
end

return BedBlocks
