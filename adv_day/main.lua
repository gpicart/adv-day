-- Advance Day: morning, day, evening and night for the Gen 3 games
-- (docs/dev/day-night-plan.md).
--
--   * the options on an ADVANCE DAY page of the game's OPTIONS screen
--     (src/OptionsPage.lua), their values kept per save in the mod's save
--     bucket (src/Settings.lua);
--   * the hour of the sky, kept in the save and moved by the time played
--     (src/Clock.lua), or the real one (src/RealClock.lua), and the part of
--     the day it is in (src/Parts.lua);
--   * COLORS: the outdoor maps in the colour of the hour (src/Tint.lua,
--     src/Sky.lua);
--   * LIGHTS: the windows and lamps at night (src/Lights.lua,
--     src/LightMask.lua, src/LightPaint.lua; the lists are
--     src/LightTiles.lua and, for Kanto, src/KantoLightTiles.lua; those of
--     Johto come from A Tale Across the Sea, `exports.nightLights(pair)`);
--   * MY LIGHT: the one the player carries at night (src/PlayerLight.lua);
--   * the hour on the START menu (src/StartHour.lua);
--   * Espeon and Umbreon by the hour (src/EvolutionHour.lua);
--   * sleeping in the player's bed and in those of the POKéMON CENTERS
--     (src/Bed.lua), which this mod puts there (src/CenterBeds.lua,
--     src/BedBlocks.lua, src/BlockSheet.lua, src/BedCorner.lua,
--     src/BedArt.lua), the party's rest in them (src/BedHeal.lua), and the
--     nurse who tells of them (src/BedNews.lua); a night's sleep to the next
--     day moves what the games do once a day (src/Days.lua).
--
-- Other mods read the hour through `mod.find("adv_day").exports`: hour(),
-- minute(), part(), isNight() and length(); now(), as os.time, for what
-- happens once a day; and sleepUntil(hour), for a bed of their own.

local MODULES = {
  "Settings", "OptionsPage", "Parts", "Clock", "RealClock", "Tint", "Sky", "StartHour",
  "Lights", "LightMask", "LightPaint", "LightTiles", "KantoLightTiles", "PlayerLight",
  "EvolutionHour", "Bed", "BedHeal", "Days", "CenterBeds", "BedBlocks", "BedNews",
}

-- The mod's own modules by name; `src` is the folder as `require` takes it.
local function loadModules(src)
  local m = {}
  for _, name in ipairs(MODULES) do m[name] = require(src .. name) end
  return m
end

-- One of the engine's modules, nil when it is not there (off a Gen 3 boot).
local function engine(name)
  local ok, module = pcall(require, "src." .. name)
  return ok and module or nil
end

-- Several of them, `paths` by the name a step gives each; nil when one is
-- missing.
local function engineParts(paths)
  local parts = {}
  for name, path in pairs(paths) do
    parts[name] = engine(path)
    if not parts[name] then return nil end
  end
  return parts
end

-- The save being played; nil on the title screen.
local function newPlaying()
  local Runtime = engine("core.game3.runtime")
  local playing = {}
  function playing.session()
    return playing.game and playing.game.phase == "field" and Runtime and Runtime.getSession() or nil
  end
  return playing
end

-- What the steps below share: `mod`, the modules `m`, `option(key)`, the
-- `clock` and `playing`.
local function newApp(mod)
  local m = loadModules(mod.path:gsub("[/\\]", ".") .. ".src.")
  local app = { mod = mod, m = m, playing = newPlaying() }
  function app.option(key) return m.Settings.get(mod.save, key) end
  local Rtc = engine("core.game3.rtc")
  app.clock = m.Clock.new(mod.save,
    function() return app.option("dayLength") end,
    function() return m.RealClock.seconds(Rtc, app.playing.session()) end)
  app.days = m.Days.new(mod.save, engineParts({ Rtc = "core.game3.rtc", TimeEvents = "core.game3.time_events" }),
    app.playing.session, os.time)
  return app
end

-- The ADVANCE DAY page and its rows.
local function installOptions(app)
  local mod, m = app.mod, app.m
  local optionRows = engine("ui.game3.option_rows")
  if optionRows then m.OptionsPage.install(optionRows, m.Settings) end
  mod.hooks:wrap("ui.options.rows", function(next, game, rows)
    rows = next(game, rows)
    if type(rows) ~= "table" then return rows end
    return m.OptionsPage.append(rows, m.Settings, mod.save)
  end)
end

-- The clock moves with the frame's real seconds, not with the game's steps:
-- the game's speed does not shorten the days.
local function installClock(app)
  app.mod.events:on("save.created", function() app.clock:newGame() end)
  local Game3 = engine("core.Game3")
  if not Game3 then return end
  local update = Game3.update
  function Game3.update(game, dt, ...)
    app.playing.game = game
    if app.playing.session() then app.clock:tick(dt) end
    return update(game, dt, ...)
  end
end

-- The lights of a map that A Tale Across the Sea draws itself, as Johto's.
local function drawnLights(app, pair)
  local sea = app.mod.find and app.mod.find("adv_across_the_sea")
  local ask = sea and sea.exports and sea.exports.nightLights
  return ask and ask(pair) or nil
end

-- On an unpainted map, with COLORS off, the lights would shine by day.
local function newLights(app, parts)
  local m = app.m
  local newData = love.image.newImageData
  m.LightTiles.kanto = m.KantoLightTiles
  return m.Lights.new({
    Map = parts.Map, Tiles = parts.Tiles, Mask = m.LightMask, tiles = m.LightTiles,
    graphics = love.graphics, newData = newData, paint = m.LightPaint.new(love.graphics, newData),
    carried = m.PlayerLight.new(parts.Player, function() return app.option("myLight") end, love.timer.getTime),
    version = function() return app.playing.session().version end,
    drawn = function(pair) return drawnLights(app, pair) end,
    windows = function() return app.option("lights") == "on" end,
    light = function()
      if app.option("colors") == "off" or not app.playing.session() then return 0 end
      return m.Lights.at(app.clock:seconds())
    end,
  })
end

local function installSky(app)
  local m = app.m
  local parts = engineParts({
    FieldView = "core.game3.field_view", FieldWeather = "core.game3.field_weather",
    Map = "core.game3.map", Pipelines = "render.Pipelines", Tiles = "core.game3.tileset_native",
    Player = "core.game3.player",
  })
  if not parts then return end
  m.Sky.install(parts, love.graphics, function()
    if app.option("colors") == "off" or not app.playing.session() then return nil end
    return m.Tint.at(m.Parts.STARTS, app.clock:seconds())
  end, newLights(app, parts))
end

local function installStartHour(app)
  local parts = engineParts({ menu = "ui.game3.start_menu", window = "ui.game3.window" })
  if not parts then return end
  app.m.StartHour.install(parts.menu, parts.window, function()
    if not app.playing.session() then return nil end
    return app.clock:hour(), app.clock:minute()
  end)
end

-- With REAL, Ruby, Sapphire and Emerald keep the game's own rule.
local function installEvolutions(app)
  local parts = engineParts({ evolution = "core.game3.evolution", rtc = "core.game3.rtc" })
  if not parts then return end
  local enabled = parts.rtc.enabled
  app.m.EvolutionHour.install(parts.evolution, parts.rtc, function()
    local session = app.playing.session()
    if not session or app.option("dayLength") == "real" and enabled(session) then return nil end
    return app.m.Parts.at(app.clock:hour()) == "night"
  end)
end

-- With REAL the hour cannot be moved: the beds do nothing.
local function bedsWork(app)
  return app.playing.session() ~= nil and app.option("dayLength") ~= "real"
end

-- Waking up at `hour`, today or tomorrow.
local function wake(app, hour, isTomorrow)
  app.clock:setTime(hour, 0)
  if isTomorrow then app.days:pass() end
end

-- What sleeping does (src/Bed.lua): the hour moves and the party heals.
-- The screens it takes are asked for then, not at boot.
local function newNight(app, Party)
  local night = {}
  function night.now() return app.clock:seconds() end
  function night.wake(hour, isTomorrow) wake(app, hour, isTomorrow) end
  function night.party() return app.playing.session().party or {} end
  function night.rest(party, done)
    local function healed() Party.healAll(party); done() end
    local screens = engineParts({
      Stack = "ui.game3.stack", Audio = "core.game3.audio",
      BattleUi = "core.game3.battle.ui", SummaryMenu = "ui.game3.summary_menu",
    })
    if not screens then return healed() end
    app.m.BedHeal.open(screens, party, healed)
  end
  return night
end

local function installBed(app)
  local parts = engineParts({
    Field = "core.game3.field", Map = "core.game3.map", Player = "core.game3.player",
    Runtime = "core.game3.runtime", Space = "core.game3.scripting.space",
    Message = "ui.game3.message", Choice = "ui.game3.choice", Fade = "ui.game3.fade",
    Party = "core.game3.party",
  })
  if not parts then return end
  local night = newNight(app, parts.Party)
  app.m.Bed.install(parts, app.m.CenterBeds, function()
    return bedsWork(app) and (app.playing.session().gender or 0) or nil
  end, night)
  function app.askBed(done) app.m.Bed.ask(parts, night, app.m.Bed.menuFor(parts.Player.facing), done) end
end

local function installCenterBeds(app)
  local parts = engineParts({
    Map = "core.game3.map", Tiles = "core.game3.tileset_native", Space = "core.game3.scripting.space",
    Interactions = "core.game3.scripting.interaction_scripts",
  })
  if not parts then return false end
  local BedBlocks = app.m.BedBlocks
  BedBlocks.install(parts.Tiles)
  app.m.CenterBeds.install({
    Map = parts.Map,
    blocks = { numberOf = BedBlocks.numberOf, behave = function(pair) BedBlocks.behave(parts.Interactions, pair) end },
    maps = function(game) return game and game.data and game.data.maps or {} end,
    events = function() return parts.Space.bundle and parts.Space.bundle.events end,
  })
  return true
end

-- What the nurse's words ask of the engine's `parts`.
local function newsEnv(app, parts)
  local Player, Collision, Objects = parts.Player, parts.Collision, parts.Objects
  return {
    Natives = parts.Natives, centers = app.m.CenterBeds, toText = parts.TextIr.fromAscii, walk = Objects.applyMovement,
    bundle = function() return parts.Space.bundle end,
    currentMap = function() return parts.Map.current end,
    player = function() return { x = Player.cellX, y = Player.cellY } end,
    moves = function() return bedsWork(app) end,
    -- On the mat of a door out: not from upstairs, nor healed after losing.
    atDoor = function()
      return Collision.arrowWarpDir(Collision.behavior(Player.cellX, Player.cellY)) == "down"
    end,
    isFree = function(x, y) return parts.Map.currentDef().midLayout:collAt(x, y) == 0 and not Objects.at(x, y) end,
    who = function(x, y)
      local person = Objects.at(x, y)
      return person and person.localId
    end,
    story = {
      told = function() return app.mod.save:get("bednews") == true end,
      tell = function() app.mod.save:set("bednews", true) end,
    },
  }
end

local function installBedNews(app)
  local parts = engineParts({
    Map = "core.game3.map", Player = "core.game3.player", Objects = "core.game3.objects",
    Collision = "core.game3.collision", Space = "core.game3.scripting.space",
    Natives = "core.game3.scripting.natives", TextIr = "core.game3.scripting.text_ir",
  })
  if parts then app.m.BedNews.install(newsEnv(app, parts), app.mod.events) end
end

local function exportOptions(exports, app)
  local mod, Settings = app.mod, app.m.Settings
  exports.Settings = Settings
  exports.option = app.option
  exports.options = function() return Settings.all(mod.save) end
  exports.setOption = function(key, value) Settings.set(mod.save, key, value) end
end

-- Nil from the hour's readings while no save is being played.
local function exportClock(exports, app)
  local clock, Parts = app.clock, app.m.Parts
  local function whilePlaying(read)
    return function(...) if app.playing.session() then return read(...) end end
  end
  exports.hour = whilePlaying(function() return clock:hour() end)
  exports.minute = whilePlaying(function() return clock:minute() end)
  exports.part = whilePlaying(function() return Parts.at(clock:hour()) end)
  exports.isNight = whilePlaying(function() return Parts.at(clock:hour()) == "night" end)
  exports.setTime = whilePlaying(function(hour, minute) return clock:setTime(hour, minute) end)
  exports.now = whilePlaying(function() return app.days:now() end)
  -- For another mod's bed: the hour moves there, and the day where it has
  -- gone by; whether it did.  Nil on REAL, when nobody can.
  exports.sleepUntil = whilePlaying(function(hour)
    if not bedsWork(app) then return nil end
    local isTomorrow = app.m.Bed.isTomorrow(clock:seconds(), hour)
    wake(app, hour, isTomorrow)
    return isTomorrow
  end)
  -- The question of the beds, for another mod's: all of it, as in the
  -- player's room.  Whether it was asked; if so, `done(hasSlept)` tells when it
  -- is over.
  exports.askBed = whilePlaying(function(done)
    if not app.askBed or not bedsWork(app) then return false end
    app.askBed(done)
    return true
  end)
  exports.length = function() return tonumber(app.option("dayLength")) or "real" end
end

return function(mod)
  local app = newApp(mod)
  installOptions(app)
  installClock(app)
  installSky(app)
  installStartHour(app)
  installEvolutions(app)
  installBed(app)
  if installCenterBeds(app) then installBedNews(app) end
  mod.exports = mod.exports or {}
  exportOptions(mod.exports, app)
  exportClock(mod.exports, app)
end
