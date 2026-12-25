-- The parts of the day (docs/dev/day-night-plan.md, "The parts of the day").
-- Pure Lua.
local Parts = {}

-- The hour each part starts at, in the order of the day.  Before the first
-- one it is still night.
Parts.STARTS = {
  { name = "morning", hour = 4 },
  { name = "day", hour = 10 },
  { name = "evening", hour = 18 },
  { name = "night", hour = 20 },
}

function Parts.at(hour)
  local name = "night"
  for _, part in ipairs(Parts.STARTS) do
    if hour >= part.hour then name = part.name end
  end
  return name
end

return Parts
