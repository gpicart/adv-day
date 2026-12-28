-- The files with a set of tiles' blocks, as the engine's import writes them
-- (src/import/gba/native_pack.lua): three sheets of 16x16 blocks, one byte a
-- pixel (its palette and its colour there), and the palettes.
local BlockSheet = { SIZE = 256, PALETTE = 16 }

local COUNT, HEADER, ACROSS, SIZE = 7, 12, 16, BlockSheet.SIZE
local COLORS = 8 -- bytes before the palettes

local function u16(blob, at) return blob:byte(at) + blob:byte(at + 1) * 256 end
local function bytes(value) return string.char(value % 256, math.floor(value / 256)) end

-- Where each block of a sheet is, by its number.
function BlockSheet.slots(sheet)
  local count, slots = u16(sheet, COUNT), {}
  for slot = 0, count - 1 do slots[u16(sheet, HEADER + slot * 2 + 1)] = slot end
  return slots, count
end

-- The 256 bytes of the block at `slot`.
function BlockSheet.block(sheet, slot, count)
  local at = HEADER + count * 2 + slot * SIZE
  return sheet:sub(at + 1, at + SIZE)
end

-- The sheet with more blocks after its own: `added` = { { number, pixels } }.
function BlockSheet.extended(sheet, added)
  local count = u16(sheet, COUNT)
  local list, ids, pixels = HEADER + count * 2, {}, {}
  for i, row in ipairs(added) do ids[i], pixels[i] = bytes(row[1]), row[2] end
  local total = count + #added
  return sheet:sub(1, COUNT - 1) .. bytes(total) .. bytes(ACROSS) .. bytes(math.ceil(total / ACROSS))
    .. sheet:sub(HEADER + 1, list) .. table.concat(ids) .. sheet:sub(list + 1) .. table.concat(pixels)
end

-- The colour of a pixel's byte, as { r, g, b } of 0 to 255.
function BlockSheet.color(palettes, index)
  local value = u16(palettes, COLORS + index * 2 + 1)
  return { value % 32 * 8, math.floor(value / 32) % 32 * 8, math.floor(value / 1024) % 32 * 8 }
end

-- A colour of 0 to 255 as the files keep it.
function BlockSheet.value(color)
  local function five(part) return math.floor(part / 8) end
  return five(color[1]) + five(color[2]) * 32 + five(color[3]) * 1024
end

-- The palettes with `values` by the pixel's byte that names each.
function BlockSheet.recolored(palettes, values)
  local out = {}
  for at = 0, (#palettes - COLORS) / 2 - 1 do
    out[at + 1] = values[at] and bytes(values[at]) or palettes:sub(COLORS + at * 2 + 1, COLORS + at * 2 + 2)
  end
  return palettes:sub(1, COLORS) .. table.concat(out)
end

return BlockSheet
