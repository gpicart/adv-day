-- The light the player carries (src/PlayerLight.lua): run from the
-- repository's root with luajit adv_day/tests/player_light_test.lua.
package.path = "./?.lua;" .. package.path
local PlayerLight = require("adv_day.src.PlayerLight")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local function near(a, b) return math.abs(a - b) < 1e-6 end

-- Turning goes by the short way and never past.
local pi = math.pi
check(near(PlayerLight.turn(0, pi / 2, 0.1), 0.1), "towards it, a step")
check(near(PlayerLight.turn(0, -pi / 2, 0.1), -0.1), "the other way")
check(near(PlayerLight.turn(pi, -pi / 2, 0.1), pi + 0.1), "left to up by the short way")
check(near(PlayerLight.turn(1, 1.05, 0.1), 1.05), "not past it")

local player, mode, time = { px = 160, py = 96, facing = "down", visible = true }, "glow", 0
local light = PlayerLight.new(player, function() return mode end, function() return time end)
local function aim(facing, seconds)
  player.facing, time = facing, time + seconds
  local at = light.at(48, 24)
  return ("%.1f %.1f"):format(at.dx + 0, at.dy + 0):gsub("%-0%.0", "0.0")
end

local at = light.at(48, 24)
check(at.mode == "glow" and at.x == 120 and at.y == 76, "on the middle of the player")
mode = "torch"
check(light.at(48, 24).mode == "torch", "TORCH")
check(aim("down", 0) == "0.0 1.0", "it points where they look")
check(aim("right", 0) == "0.0 1.0", "it does not jump")
check(aim("right", 0.05) == "0.7 0.7", "half way in half the time: " .. aim("right", 0))
check(aim("right", 1) == "1.0 0.0", "and gets there")
check(aim("up", 1) == "0.0 -1.0" and aim("left", 1) == "-1.0 0.0", "up and left")
check(aim("north", 1) == "0.0 -1.0", "the engine's other names")

player.visible = false
check(light.at(48, 24) == nil, "none while the player is hidden")
player.visible, mode = true, "off"
check(light.at(48, 24) == nil, "OFF")
mode = "torch"
check(aim("right", 0) == "1.0 0.0", "a torch just lit does not turn from where it was")
t.finish()
