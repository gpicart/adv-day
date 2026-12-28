-- The corner of a POKéMON CENTER with a bed: three columns of cells against
-- a wall and five rows, from the one over the bedside table to the one under
-- the bed's feet.  Drawn for the wall on the right; the other is its mirror.
local folder = (...):gsub("[^.]+$", "")
local BedArt = require(folder .. "BedArt")

local BedCorner = { COLUMNS = 3, ROWS = 5, CELL = 16 }

-- What is below, a tone darker.
BedCorner.SHADOW = "shadow"

local WIDTH = BedCorner.COLUMNS * BedCorner.CELL
local RUG, TABLE, BED = { x = 13, y = 35 }, { x = 32, y = 10 }, { x = 28, y = 31 }
-- The shadow at the left of the bed and the one at its feet.
local SHADOWS = { { x = 27, y = 46, w = 1, h = 18 }, { x = 29, y = 65, w = 18, h = 2 } }

local function put(pixels, art, at, look)
  for row, line in ipairs(art) do
    for column = 1, #line do
      local letter = line:sub(column, column)
      if letter ~= "." then
        local color = assert(look[letter] or BedArt.COMMON[letter], letter)
        pixels[(at.y + row - 1) * WIDTH + at.x + column - 1] = color
      end
    end
  end
end

local function shade(pixels)
  for _, box in ipairs(SHADOWS) do
    for y = box.y, box.y + box.h - 1 do
      for x = box.x, box.x + box.w - 1 do pixels[y * WIDTH + x] = BedCorner.SHADOW end
    end
  end
end

local function mirrored(pixels)
  local out = {}
  for at, color in pairs(pixels) do
    local x = at % WIDTH
    out[at - x + WIDTH - 1 - x] = color
  end
  return out
end

-- By pixel, from 0: a colour { r, g, b }, BedCorner.SHADOW or nothing.
-- `kind`: a row of src/CenterBeds.lua.
function BedCorner.picture(kind)
  local pixels, look = {}, BedArt.LOOKS[kind.look]
  if not kind.noRug then put(pixels, BedArt.RUG, RUG, look) end
  shade(pixels)
  put(pixels, BedArt.TABLE, TABLE, look)
  put(pixels, BedArt.BED, BED, look)
  return kind.left and mirrored(pixels) or pixels
end

-- The pixels of one of its cells, by place from 0, or nil when it has none.
-- Columns and rows count from 0, from the upper left.
function BedCorner.cell(pixels, column, row)
  local out, some = {}, false
  for y = 0, BedCorner.CELL - 1 do
    for x = 0, BedCorner.CELL - 1 do
      local color = pixels[(row * BedCorner.CELL + y) * WIDTH + column * BedCorner.CELL + x]
      out[y * BedCorner.CELL + x], some = color, some or color ~= nil
    end
  end
  return some and out or nil
end

return BedCorner
