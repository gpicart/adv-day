-- The options (docs/dev/day-night-plan.md, "The clock").
--
-- Each one is kept per save, in the mod's save bucket (`mod.save`), so every
-- playthrough has its own.  The values are plain strings; an unknown or
-- missing value reads as the option's default, so an old or edited save
-- never breaks the game.
--
-- Pure Lua: no engine module.  `store` is anything with
-- `get(self, key, default)` and `set(self, key, value)` (mod.save).
local Settings = {}

-- In the order the ADVANCE DAY page shows them.  `values` pairs a stored
-- value with the label the page shows; the first is the default unless
-- `default` names another.  DAY LENGTH's are the real minutes a day lasts.
Settings.ROWS = {
  { key = "dayLength", label = "DAY LENGTH", default = "72",
    values = { { "24", "24 MIN" }, { "72", "72 MIN" }, { "180", "3 H" }, { "real", "REAL" } } },
  { key = "colors", label = "COLORS", default = "on", values = { { "off", "OFF" }, { "on", "ON" } } },
  { key = "lights", label = "LIGHTS", default = "on", values = { { "off", "OFF" }, { "on", "ON" } } },
  { key = "myLight", label = "MY LIGHT", default = "glow",
    values = { { "off", "OFF" }, { "glow", "GLOW" }, { "torch", "TORCH" } } },
}

-- The save bucket's keys are prefixed: the clock keeps its own state in the
-- same bucket.
Settings.PREFIX = "option."

local byKey = {}
for _, row in ipairs(Settings.ROWS) do
  row.default = row.default or row.values[1][1]
  byKey[row.key] = row
end
Settings.byKey = byKey

local function indexOf(row, value)
  for i, pair in ipairs(row.values) do
    if pair[1] == value then return i end
  end
  return nil
end

-- The option's value as the mod reads it: always one of its values.
function Settings.get(store, key)
  local row = assert(byKey[key], "no Advance Day option " .. tostring(key))
  local value = store and store:get(Settings.PREFIX .. key, nil)
  if indexOf(row, value) then return value end
  return row.default
end

function Settings.set(store, key, value)
  local row = assert(byKey[key], "no Advance Day option " .. tostring(key))
  assert(indexOf(row, value), "no value " .. tostring(value) .. " for " .. key)
  store:set(Settings.PREFIX .. key, value)
end

function Settings.label(store, key)
  local row = byKey[key]
  return row.values[indexOf(row, Settings.get(store, key))][2]
end

-- LEFT (dir -1) and RIGHT (dir 1) on a row: the values go round.
function Settings.step(store, key, dir)
  local row = byKey[key]
  local i = indexOf(row, Settings.get(store, key))
  i = (i - 1 + ((dir and dir < 0) and -1 or 1)) % #row.values + 1
  Settings.set(store, key, row.values[i][1])
  return true
end

-- Every option's value, for the other parts of the mod.
function Settings.all(store)
  local out = {}
  for _, row in ipairs(Settings.ROWS) do out[row.key] = Settings.get(store, row.key) end
  return out
end

return Settings
