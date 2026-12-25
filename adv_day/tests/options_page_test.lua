-- The ADVANCE DAY page against the engine's own OPTIONS row table
-- (.upstream/src/ui/game3/option_rows.lua): run from the repository's root
-- with luajit adv_day/tests/options_page_test.lua.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Settings = require("adv_day.src.Settings")
local OptionsPage = require("adv_day.src.OptionsPage")
local Rows = require("src.ui.game3.option_rows")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local groupsBefore, orderBefore = #Rows.GROUPS, #Rows.ORDER
check(OptionsPage.install(Rows, Settings), "page installed")
check(OptionsPage.install(Rows, Settings), "installing twice is fine")
check(#Rows.GROUPS == groupsBefore + 1 and #Rows.ORDER == orderBefore + 1, "one page added")
check(OptionsPage.install({}, Settings) == false, "no engine table: nothing installed")

-- Beside the other Advance mods' pages, whichever loads first.
local function orderWith(order)
  OptionsPage.install({ GROUPS = {}, ORDER = order }, Settings)
  return table.concat(order, ",")
end
check(orderWith({ "group.battle", "group.x" }) == "group.battle,group.adv_day,group.x", "after BATTLE OPTIONS")
check(orderWith({ "group.battle", "group.adv_challenge", "group.adv_dex", "group.x" })
  == "group.battle,group.adv_challenge,group.adv_dex,group.adv_day,group.x", "after ADVANCE DEX")
check(orderWith({ "group.x" }) == "group.x,group.adv_day", "none there: last")

-- The engine groups a row list the way the screens do.
local store = Kit.bucket()
local rows = { { id = "battleScene", label = "BATTLE SCENE" }, { id = "buttonMode", label = "BUTTON MODE" } }
OptionsPage.append(rows, Settings, store)
local opened, page
for _, row in ipairs(Rows.group(rows, function(title, members) opened = { title = title, members = members } end)) do
  if row.id == OptionsPage.GROUP_ID then page = row end
  check(not row.id:find(OptionsPage.ROW_PREFIX, 1, true), "no loose row on the top page: " .. row.id)
end
check(page ~= nil, "ADVANCE DAY is on the top page")
if page then page.activate({}) end
check(opened and opened.title == "ADVANCE DAY" and #opened.members == #Settings.ROWS, "A opens its page")

-- A row of the page reads and steps the save bucket.
local length = opened and opened.members[1]
check(length and length.label == "DAY LENGTH" and length.value() == "72 MIN", "the first row is DAY LENGTH")
if length then length.step(nil, 1) end
check(store.data["option.dayLength"] == "180" and length.value() == "3 H", "RIGHT sets 3 H in the save")
t.finish()
