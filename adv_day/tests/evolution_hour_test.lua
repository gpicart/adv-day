-- Eevee's evolutions by the hour of the sky (src/EvolutionHour.lua): run
-- from the repository's root with luajit adv_day/tests/evolution_hour_test.lua.
package.path = "./?.lua;" .. package.path
local EvolutionHour = require("adv_day.src.EvolutionHour")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local night, broken
local rtc = { enabled = function() return false end, calcLocalTime = function() return { hours = 7 } end }
local enabled, calcLocalTime = rtc.enabled, rtc.calcLocalTime
local evolution = {}
function evolution.targetSpecies(mon, mode)
  if broken then error("no species") end
  local hours = rtc.enabled() and rtc.calcLocalTime().hours or "no clock"
  return mon .. " " .. hours, mode
end
EvolutionHour.install(evolution, rtc, function() return night end)
local function ask()
  local target, param = evolution.targetSpecies("Eevee", 3)
  check(param == 3, "both answers come through")
  check(rtc.enabled == enabled and rtc.calcLocalTime == calcLocalTime, "the clock is the game's again")
  return target
end

night = true
check(ask() == "Eevee 0", "night: an hour of the engine's night")
night = false
check(ask() == "Eevee 12", "the rest: an hour of its day")
night = nil
check(ask() == "Eevee no clock", "nil: the game's own rule")

night, broken = true, true
local ok, message = pcall(evolution.targetSpecies, "Eevee", 0)
check(not ok and message:find("no species") ~= nil, "an error is not hidden")
check(rtc.enabled == enabled and rtc.calcLocalTime == calcLocalTime, "and leaves the clock as it was")
t.finish()
