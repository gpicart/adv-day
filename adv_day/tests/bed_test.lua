-- The beds the player sleeps in (src/Bed.lua): run from the repository's root with
-- luajit adv_day/tests/bed_test.lua.
package.path = "./?.lua;" .. package.path
local Bed = require("adv_day.src.Bed")
local CenterBeds = require("adv_day.src.CenterBeds")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local KANTO = "FR_PLAYERS_HOUSE_2F"
local function isBed(map, mid, gender)
  return Bed.at({ map = map, x = 3, y = 3, mid = mid }, gender, CenterBeds) ~= nil
end
check(isBed(KANTO, 0x294, 0) and isBed(KANTO, 0x294, 1), "Kanto: one room for both")
check(not isBed(KANTO, 0x28c, 0), "another metatile is not the bed")
for _, game in ipairs({ "EM_", "RU_", "SA_" }) do
  local boys, girls = game .. "LITTLEROOT_TOWN_BRENDANS_HOUSE_2F", game .. "LITTLEROOT_TOWN_MAYS_HOUSE_2F"
  check(isBed(boys, 0x28c, 0) and not isBed(boys, 0x28c, 1), game .. ": Brendan's is the boy's")
  check(isBed(girls, 0x291, 1) and not isBed(girls, 0x291, 0), game .. ": May's is the girl's")
end
check(not isBed("EM_ROUTE102", 0x28c, 0) and not isBed(nil, 0x28c, 0), "no bed elsewhere")

local function at(map, x, y) return Bed.at({ map = map, x = x, y = y, mid = 0x294 }, 1, CenterBeds) end
check(at("JO_PLAYERS_HOUSE_2F", 1, 4) and at("JO_PLAYERS_HOUSE_2F", 0, 6), "Johto: by its cells")
check(not at("JO_PLAYERS_HOUSE_2F", 2, 5) and not at("JO_PLAYERS_HOUSE_2F", 1, 3), "and only those")
local OLDALE, MAUVILLE = "EM_OLDALE_TOWN_POKEMON_CENTER_1F", "EM_MAUVILLE_CITY_POKEMON_CENTER_1F"
check(at(OLDALE, 13, 3) and at(OLDALE, 13, 4).left == 2, "a Center's, with the menu on the other side")
check(not at(OLDALE, 13, 2) and not at(OLDALE, 12, 3), "not the bedside table nor the rug")
check(at(MAUVILLE, 0, 4) and at(MAUVILLE, 0, 4).left == nil, "against the other wall, the usual menu")

-- A small engine: what it shows goes to `shown`, and the menu waits for
-- `answer(index)`.
local shown, answer, hour, answered, gender, busy = {}, nil, nil, false, 0, false
local function show(text) shown[#shown + 1] = text end
local engine = {
  Field = { running = true, interact = function() return answered end },
  Runtime = { uiBusy = function() return busy end },
  Space = {},
  Player = { cellX = 3, cellY = 6, facing = "left" },
  Map = { current = KANTO, currentDef = function() return {} end,
    worldMidAt = function(x, y) return x == 2 and y == 6 and 0x294 or 0 end },
  Message = { showStay = show, show = show, closeStay = function() show("closed") end },
  Choice = { multi = function(labels, _, done) show(table.concat(labels, " ")); answer = done end },
  Fade = { MODE = { TO_BLACK = 1, FROM_BLACK = 2 }, begin = function(mode, _, done) show("fade " .. mode); done() end },
}
Bed.install(engine, CenterBeds, function() return gender end, function(value) show("clock"); hour = value end)
local function press()
  shown, answer, hour = {}, nil, nil
  return engine.Field.interact()
end

check(press() == true and shown[1] == Bed.QUESTION and shown[2] == "MORNING DAY NIGHT CANCEL", "A on the bed asks")
answer(2)
check(hour == 20, "NIGHT: 20:00")
check(table.concat(shown, "|", 3) == "closed|fade 1|clock|fade 2|You woke up at 20:00.", "the hour moves in the dark")
for index, name in pairs({ [3] = "CANCEL", [127] = "B" }) do
  press()
  answer(index)
  check(hour == nil and #shown == 3, name .. " leaves the hour")
end

local function silent(what)
  check(press() == answered and #shown == 0, what)
end
answered = true
silent("what the game answers goes first")
answered = false
busy = true
silent("not over a window")
busy = false
engine.Field.locked = true
silent("not while the field is locked")
engine.Field.locked = false
engine.Space.vm = { isRunning = function() return true end }
silent("not during a script")
engine.Space.vm = nil
engine.Player.moving = true
silent("not while walking")
engine.Player.moving = false
engine.Player.facing = "right"
silent("not looking away")
engine.Player.facing = "left"
gender = nil
silent("nil: the bed is the game's")
t.finish()
