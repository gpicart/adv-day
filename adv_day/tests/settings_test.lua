-- The options and their save bucket (src/Settings.lua): run from the
-- repository's root with luajit adv_day/tests/settings_test.lua.
package.path = "./?.lua;" .. package.path
local Settings = require("adv_day.src.Settings")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local s = Kit.bucket()
check(Settings.get(s, "dayLength") == "72", "72 MIN by default")
check(next(s.data) == nil, "reading never writes the save")

-- Every label fits both columns of the three OPTIONS screens.
for _, row in ipairs(Settings.ROWS) do
  check(#row.label <= 13, row.key .. " label fits")
  for _, pair in ipairs(row.values) do check(#pair[2] <= 9, row.key .. " value " .. pair[2] .. " fits") end
end

-- RIGHT and LEFT go round.
local seen = {}
for _ = 1, 4 do
  Settings.step(s, "dayLength", 1)
  seen[#seen + 1] = Settings.label(s, "dayLength")
end
check(table.concat(seen, ",") == "3 H,REAL,24 MIN,72 MIN", "RIGHT: " .. table.concat(seen, ","))
Settings.step(s, "dayLength", -1)
check(s.data["option.dayLength"] == "24", "LEFT: 24 MIN, stored under option.dayLength")

-- A value the mod does not know reads as the default.
local bad = Kit.bucket()
bad.data["option.dayLength"] = 24
check(Settings.get(bad, "dayLength") == "72", "a number reads as the default")
check(Settings.get(nil, "dayLength") == "72", "no save: defaults")
check(not pcall(Settings.get, s, "nope"), "unknown key refused")
check(not pcall(Settings.set, s, "dayLength", "5"), "unknown value refused")
t.finish()
