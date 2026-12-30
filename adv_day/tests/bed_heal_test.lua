-- The party's rest in the dark (src/BedHeal.lua): run from the repository's
-- root with luajit adv_day/tests/bed_heal_test.lua.
package.path = "./?.lua;" .. package.path
local BedHeal = require("adv_day.src.BedHeal")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

local layer, heard, song, over = nil, {}, false, 0
local engine = {
  Stack = { push = function(_, host, opts) layer = host; layer.opts = opts end, pop = function() layer = nil end },
  Audio = {
    playSe = function(name) heard[#heard + 1] = name end,
    playFanfare = function(id) heard[#heard + 1] = id; song = true end,
    role = function(name) return name == "heal" and 368 or nil end,
    isFanfareFinished = function() return not song end,
  },
  BattleUi = { ballQuad = function(id) return "image", id end },
  SummaryMenu = { ballIdOf = function(mon) return mon.ball end },
}
local function run(frames)
  for _ = 1, frames do
    if not layer then return end
    layer.update(1 / 60)
  end
end

BedHeal.open(engine, {}, function() over = over + 1 end)
check(over == 1 and not layer, "nobody in the party: nothing to see")

BedHeal.open(engine, { { ball = 1 }, { ball = 2 }, { ball = 3 } }, function() over = over + 1 end)
check(layer.opts.fullscreen and layer.opts.hideBelow, "a screen of its own")
run(BedHeal.shineAt(3))
check(table.concat(heard, " ") == "SE_BALL SE_BALL SE_BALL", "a sound for each Ball")
run(600)
check(heard[4] == 368 and #heard == 4, "then the game's healing song, once")
check(layer and over == 1, "it waits for the song")
song = false
run(60)
check(not layer and over == 2, "and is over after it, once")

check(BedHeal.place(1, 1) == 120 and BedHeal.place(1, 6) == 50 and BedHeal.place(6, 6) == 190, "in the middle")
check(BedHeal.above(0) > 0 and BedHeal.above(8) == 0 and BedHeal.above(12) == 4 and BedHeal.above(16) == 0,
  "a Ball falls and bounces once")
check(BedHeal.shine(1, -1) == 0, "no light before the song")
check(BedHeal.shine(1, 0) > 0 and BedHeal.shine(2, 8) == BedHeal.shine(1, 0), "the light goes along the row")
check(BedHeal.shine(1, 100) == BedHeal.shine(6, 100), "and then all shine at once")
t.finish()
