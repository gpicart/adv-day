-- The colour of the map at each hour (docs/dev/day-night-plan.md, "The
-- colours").  Pure Lua.
--
-- Each part of the day has one, by which the map's own colours are
-- multiplied; in its last half hour it moves little by little to the next
-- part's.
local Tint = {}

Tint.COLORS = {
  morning = { 1.00, 0.92, 0.86 },
  day = { 1.00, 1.00, 1.00 },
  evening = { 1.00, 0.74, 0.58 },
  night = { 0.42, 0.48, 0.80 },
}
Tint.BLEND = 30 * 60

-- The second the part after `parts[i]` starts at: the first one's, tomorrow.
local function nextStart(parts, i)
  local after = parts[i + 1]
  return after and after.hour * 3600 or parts[1].hour * 3600 + 24 * 3600
end

-- The part of `seconds` and the seconds left of it.  Before the day's first
-- part it is still the last one of the day before.
local function partAt(parts, seconds)
  if seconds < parts[1].hour * 3600 then seconds = seconds + 24 * 3600 end
  local i = 1
  while parts[i + 1] and seconds >= parts[i + 1].hour * 3600 do i = i + 1 end
  return i, nextStart(parts, i) - seconds
end

-- The three factors, 0 to 1, at `seconds` of the day; `parts` is
-- Parts.STARTS.
function Tint.at(parts, seconds)
  local i, left = partAt(parts, seconds)
  local from, to = Tint.COLORS[parts[i].name], Tint.COLORS[(parts[i + 1] or parts[1]).name]
  local t = math.max(0, 1 - left / Tint.BLEND)
  return from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t, from[3] + (to[3] - from[3]) * t
end

return Tint
