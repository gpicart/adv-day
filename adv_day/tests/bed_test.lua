-- The player's bed (src/Bed.lua): run from the repository's root with
-- luajit adv_day/tests/bed_test.lua.
package.path = "./?.lua;" .. package.path
local Bed = require("adv_day.src.Bed")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local KANTO = "FR_PLAYERS_HOUSE_2F"
check(Bed.isBed(KANTO, 0x294, 0) and Bed.isBed(KANTO, 0x294, 1), "Kanto: one room for both")
check(not Bed.isBed(KANTO, 0x28c, 0), "another metatile is not the bed")
for _, game in ipairs({ "EM_", "RU_", "SA_" }) do
  local boys, girls = game .. "LITTLEROOT_TOWN_BRENDANS_HOUSE_2F", game .. "LITTLEROOT_TOWN_MAYS_HOUSE_2F"
  check(Bed.isBed(boys, 0x28c, 0) and not Bed.isBed(boys, 0x28c, 1), game .. ": Brendan's is the boy's")
  check(Bed.isBed(girls, 0x291, 1) and not Bed.isBed(girls, 0x291, 0), game .. ": May's is the girl's")
end
check(not Bed.isBed("EM_ROUTE102", 0x28c, 0) and not Bed.isBed(nil, 0x28c, 0), "no bed elsewhere")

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
Bed.install(engine, function() return gender end, function(value) show("clock"); hour = value end)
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
