-- The party heals while the player sleeps, as at a POKéMON CENTER's machine
-- but with no machine to put it in: on the dark screen each POKéMON's own
-- Ball comes down with its sound, and they shine to the healing song.
--
--   BedHeal.open(engine, party, done)
--
-- `engine`: the game's Stack (ui.game3.stack), Audio (core.game3.audio),
-- BattleUi (core.game3.battle.ui) and SummaryMenu (ui.game3.summary_menu).
-- The screen must be dark already (ui.game3.fade, TO_BLACK, over) and it is
-- when `done()` is called: whoever asks heals the party and brings the light
-- back.  This file needs no other of the mod.
local BedHeal = {}

local LAYER = "bed_heal"
local WIDTH, HEIGHT, BALL = 240, 160, 16
local GAP, FLOOR = 28, 80 -- between two Balls, and the height they rest at
-- Frames.  EVERY, WAIT, BLINK and ROLL are the Center's.
local EVERY, WAIT, BLINK, ROLL = 25, 32, 8, 96
local SHORTEST, LEAVE = 160, 16 -- the shine with no sound, and the end's fade
local FALL, LANDS = 16, 8
local HEAL_SONG = 256 -- where the game does not say which is its own
local SHINE = { [0] = 0.75, 0.4, 0.15, 0 }
local HALO = { { 15, 0.10 }, { 12, 0.13 }, { 10, 0.16 } } -- radius, light
local SPARK_LIFE, SPARK_EVERY = 40, 14
local SPARK_SIDE = { -9, 6, -3, 10, 1, -7, 8 }

-- When the last of `count` Balls has been there long enough.
function BedHeal.shineAt(count)
  return (count - 1) * EVERY + WAIT
end

-- A Ball's middle, the first being 1.
function BedHeal.place(index, count)
  return WIDTH / 2 + (index - (count + 1) / 2) * GAP, FLOOR
end

-- How far above its place a Ball is, `frame` frames after it appears: it
-- falls, and bounces once.
function BedHeal.above(frame)
  if frame >= FALL then return 0 end
  if frame < LANDS then return math.floor(18 * (1 - (frame / LANDS) ^ 2)) end
  local t = (frame - LANDS) / (FALL - LANDS)
  return math.floor(4 * 4 * t * (1 - t))
end

-- How bright a Ball is, 0 .. 1, `frame` frames into the song: the light goes
-- along the row and then they all shine at once.
function BedHeal.shine(index, frame)
  if frame < 0 then return 0 end
  local turn = math.floor(frame / BLINK)
  if frame < ROLL then turn = turn - index + 1 end
  return SHINE[turn % 4]
end

local function pixelDisc(x, y, radius)
  for row = -radius, radius - 1 do
    local half = math.floor(math.sqrt(radius * radius - (row + 0.5) ^ 2) + 0.5)
    love.graphics.rectangle("fill", x - half, y + row, half * 2, 1)
  end
end

local function drawHalo(x, y, light)
  for _, ring in ipairs(HALO) do
    love.graphics.setColor(0.45, 0.7, 1, ring[2] * light)
    pixelDisc(x, y, ring[1])
  end
end

-- The Ball as it is, and its light added over it.
local function drawBall(ball, x, y, bright, alpha)
  local left, top = x - BALL / 2, y - BALL / 2
  love.graphics.setColor(1, 1, 1, alpha)
  love.graphics.draw(ball.image, ball.quad, left, top)
  if bright <= 0 then return end
  love.graphics.setBlendMode("add")
  love.graphics.setColor(1, 1, 1, bright * alpha)
  love.graphics.draw(ball.image, ball.quad, left, top)
  love.graphics.setBlendMode("alpha")
end

-- The small lights that go up from a Ball during the song.
local function drawSparks(index, x, y, frame, alpha)
  local since = frame - (index * 5) % SPARK_EVERY
  for born = math.max(0, math.floor((since - SPARK_LIFE) / SPARK_EVERY) + 1), math.floor(since / SPARK_EVERY) do
    local age = (since - born * SPARK_EVERY) / SPARK_LIFE
    local sx = math.floor(x + SPARK_SIDE[(born * 3 + index) % #SPARK_SIDE + 1])
    local sy = math.floor(y - 6 - 22 * age)
    love.graphics.setColor(0.8, 0.93, 1, (1 - age) * alpha)
    love.graphics.rectangle("fill", sx, sy, 1, 1)
    if age < 0.5 then
      love.graphics.rectangle("fill", sx - 1, sy, 3, 1)
      love.graphics.rectangle("fill", sx, sy - 1, 1, 3)
    end
  end
end

local function draw(scene)
  love.graphics.setColor(0, 0, 0, 1)
  love.graphics.rectangle("fill", 0, 0, WIDTH, HEIGHT)
  local alpha = scene.leaving and math.max(0, 1 - scene.leaving / LEAVE) or 1
  local count = #scene.balls
  local song = scene.frame - BedHeal.shineAt(count)
  for index, ball in ipairs(scene.balls) do
    local since = scene.frame - (index - 1) * EVERY
    if since >= 0 and ball.image then
      local x, y = BedHeal.place(index, count)
      local bright = BedHeal.shine(index, song)
      if song >= 0 then drawHalo(x, y, (0.5 + bright) * alpha) end
      drawBall(ball, x, y - BedHeal.above(since), bright, alpha)
      if song >= 0 then drawSparks(index, x, y, song, alpha) end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- One frame; true when it is over.
local function step(scene, Audio)
  scene.frame = scene.frame + 1
  if scene.leaving then
    scene.leaving = scene.leaving + 1
    return scene.leaving > LEAVE
  end
  local count, shineAt = #scene.balls, BedHeal.shineAt(#scene.balls)
  local landed = scene.frame - LANDS
  if landed >= 0 and landed % EVERY == 0 and landed / EVERY < count then Audio.playSe("SE_BALL") end
  if scene.frame == shineAt then Audio.playFanfare(Audio.role("heal") or HEAL_SONG) end
  if scene.frame >= shineAt + SHORTEST and Audio.isFanfareFinished() then scene.leaving = 0 end
  return false
end

local function ballsOf(engine, party)
  local balls = {}
  for index, mon in ipairs(party) do
    local image, quad = engine.BattleUi.ballQuad(engine.SummaryMenu.ballIdOf(mon), 0)
    balls[index] = { image = image, quad = quad }
  end
  return balls
end

-- With nobody in the party there is nothing to see.
function BedHeal.open(engine, party, done)
  if #party == 0 then return done() end
  local scene, time, host = { frame = -1, balls = ballsOf(engine, party) }, 0, {}
  function host.handleInput() end
  function host.draw() draw(scene) end
  function host.update(dt)
    time = time + dt * 60
    while time >= 0.999 do
      time = time - 1
      if step(scene, engine.Audio) then
        engine.Stack.pop(LAYER)
        return done()
      end
    end
  end
  engine.Stack.push(LAYER, host, { hideBelow = true, fullscreen = true })
end

return BedHeal
