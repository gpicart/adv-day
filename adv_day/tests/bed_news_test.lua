-- The nurse who tells of the Centers' beds (src/BedNews.lua): run from the
-- repository's root with luajit adv_day/tests/bed_news_test.lua.
package.path = "./?.lua;" .. package.path
local BedNews = require("adv_day.src.BedNews")
local CenterBeds = require("adv_day.src.CenterBeds")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local OLDALE, CELADON = "EM_OLDALE_TOWN_POKEMON_CENTER_1F", "FR_CELADON_CITY_POKEMON_CENTER_1F"
local bundle, told, works, isAtDoor, map, walks, enter, order
local env = {
  Natives = { ALLOW = {}, yieldHost = function(_, _, run) run(function() walks.done = true end); return true end },
  centers = CenterBeds, bundle = function() return bundle end, currentMap = function() return map end,
  toText = function(text) return text end, atDoor = function() return isAtDoor end, moves = function() return works end,
  player = function() return { x = 7, y = 8 } end, isFree = function() return true end,
  who = function(x, y) return x == 7 and y == 2 and 1 or nil end,
  walk = function(number, bytes, done) walks[#walks + 1] = { number, table.concat(bytes, " ") }; done() end,
  story = { told = function() return told end, tell = function() told = true end },
}
BedNews.install(env, { on = function(_, name, run, priority)
  if name == "map.entered" then enter, order = run, priority end
end })
local function reset()
  bundle = { text = {}, scripts = {}, events = { [OLDALE] = {}, [CELADON] = {}, EM_ROUTE102 = {} } }
  told, works, isAtDoor, walks = false, true, true, {}
end
-- Whether the nurse is waiting on entering `id`.
local function waits(id)
  map = id
  enter({ mapId = id })
  local scripts = bundle.events[id] and bundle.events[id].mapScripts
  for _, row in ipairs(scripts and scripts.onFrame or {}) do
    if row.script == BedNews.KEY then return true end
  end
  return false
end

reset()
check(order < -900, "after Advance Moves' tutor has taken their place")
check(waits(OLDALE), "the first Center")
check(bundle.text["adv_day:bed:words"]:find("on the right", 1, true), "says where")
check(waits(CELADON) and bundle.text["adv_day:bed:words"]:find("on the left", 1, true), "or on the other side")
check(not waits("EM_ROUTE102"), "not outside")
isAtDoor = false
check(not waits(OLDALE), "not from upstairs, and the one of before is gone")
isAtDoor, works = true, false
check(not waits(OLDALE), "not with the real clock")
works = true
bundle.events[OLDALE].mapScripts = { onFrame = { { var = 1, value = 1, script = "adv_movesets:tutor:visit" } } }
check(not waits(OLDALE) and #bundle.events[OLDALE].mapScripts.onFrame == 1, "not over the tutor's visit")

reset()
waits(OLDALE)
env.Natives.ALLOW["native:" .. BedNews.COME]({}, {})
check(told and #bundle.events[OLDALE].mapScripts.onFrame == 0, "once in a save")
check(walks[1][1] == 255 and walks[1][2] == "17 17 17 1 254", "the player comes near")
check(walks[2][1] == 1 and walks[2][2] == "98 254" and walks.done, "and the nurse sees them")
walks = {}
env.Natives.ALLOW["native:" .. BedNews.LOOK]({}, {})
check(walks[1][2] == "3 254", "and looks at the bed")
check(not waits(CELADON), "and she says it no more")

local function blocked(_, y) return y ~= 6 end
check(table.concat(BedNews.steps({ x = 7, y = 8 }, { x = 7, y = 2 }, blocked), " ") == "17 1 254",
  "nobody is walked through")
-- Every line fits in the box.
for line in (BedNews.text("right") .. "\n"):gsub("\\[pl]", "\n"):gmatch("([^\n]*)\n") do
  check(#line:gsub("[\128-\191]", "") <= 36, "too long: " .. line)
end
t.finish()
