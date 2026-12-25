-- The hour on START (src/StartHour.lua): run from the repository's root with
-- luajit adv_day/tests/start_hour_test.lua.
package.path = "./?.lua;" .. package.path
local StartHour = require("adv_day.src.StartHour")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local drawn, native, now = nil, 0, { 9, 5 }
local menu = { open = true, _data = {}, _ctx = {}, draw = function() native = native + 1 end }
local window = {
  template = function(left, top) return { left = left, top = top } end,
  stdFrame = function() end,
  printPx = function(text, x, y) drawn = { text = text, x = x, y = y } end,
}
StartHour.install(menu, window, function() return unpack(now) end)
local function draw()
  drawn = nil
  menu.draw()
  return drawn
end

check(draw().text == "09:05" and drawn.y == 9, "the hour, two digits each, at the top")
now = { 23, 59 }
check(draw().text == "23:59", "the last minute of the day")
now = {}
check(draw() == nil, "no hour, no window")
now = { 12, 0 }
menu._confirmExit = true
check(draw() == nil, "not over the question on leaving")
menu._confirmExit = false
menu.open = false
check(draw() == nil, "not with the menu closed")
menu.open = true
menu._data.extraWindow = function(kind)
  return kind == "safari" and { left = 1, top = 1, width = 9, height = 4 } or nil
end
check(draw().y == 9, "at the top without the Safari's window")
menu._kind = "safari"
check(draw().y == 57, "under the Safari's window: " .. drawn.y)
check(native == 7, "the engine's menu is always drawn")
t.finish()
