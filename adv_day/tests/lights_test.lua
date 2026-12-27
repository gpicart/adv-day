-- When the lights are on, what shines on a tile and which are on the screen
-- (src/Lights.lua, src/LightMask.lua, src/LightTiles.lua,
-- src/KantoLightTiles.lua): run from the repository's root with
-- luajit adv_day/tests/lights_test.lua.
package.path = "./?.lua;" .. package.path
local Lights = require("adv_day.src.Lights")
local Mask = require("adv_day.src.LightMask")
local Tiles = require("adv_day.src.LightTiles")
Tiles.kanto = require("adv_day.src.KantoLightTiles")
local Sky = require("adv_day.src.Sky")
local Kit = require("adv_day.tests.kit")
local t = Kit.new()
local check = t.check

-- The hours.
local function at(hour) return ("%.2f %.2f"):format(Lights.at(hour * 3600)) end
for hour, want in pairs({
  [0] = "1.00 1.00", [3.5] = "1.00 1.00", [3.75] = "0.50 1.00", [4] = "0.00 0.40", [12] = "0.00 0.40",
  [17.5] = "0.00 0.40", [17.75] = "0.50 0.40", [18] = "1.00 0.40", [19.5] = "1.00 0.40", [19.75] = "1.00 0.70",
  [20] = "1.00 1.00", [23.9] = "1.00 1.00",
}) do
  check(at(hour) == want, ("at %.2f: %s, not %s"):format(hour, at(hour), want))
end

-- The list: every entry is boxes that stay inside the tile.
local function checkEntry(name, mid, text)
  local boxes, again = Mask.boxes(text), {}
  local inside = #boxes > 0 and mid >= 0 and mid < 0x400
  for i, b in ipairs(boxes) do
    inside = inside and b[3] > 0 and b[4] > 0 and b[1] + b[3] <= 16 and b[2] + b[4] <= 16
    again[i] = table.concat(b, ",")
  end
  check(inside and table.concat(again, " ") == text, ("%s %x: %s"):format(name, mid, text))
end
for game, tilesets in pairs(Tiles) do
  for tileset, kinds in pairs(tilesets) do
    for kind, metatiles in pairs(kinds) do
      check(Mask.SHINES[kind] ~= nil, tileset .. " has a kind the mod knows: " .. kind)
      for mid, text in pairs(metatiles) do checkEntry(game .. " " .. tileset, mid, text) end
    end
  end
end

-- By game: Emerald's own, Ruby's own also for Sapphire, Kanto's for its two.
local rows = Mask.rows(Tiles, "emerald", "general__fallarbor")
check(rows[0x61] and rows[0x2a6] and rows[0x36c], "Emerald: the common, the town's and its tent")
rows = Mask.rows(Tiles, "sapphire", "general__fallarbor")
check(rows[0x61] and rows[0x2a6] and not rows[0x36c], "Sapphire: no battle tent")
check(Mask.rows(Tiles, "sapphire", "general__mossdeep")[0x35c] ~= nil, "Sapphire has Ruby's")
rows = Mask.rows(Tiles, "firered", "general__celadon_city")
check(rows[0x2a2].wall and not rows[0x294].wall, "Celadon's store is a front of glass, its doors are not")
check(rows[0x62] and rows[0x2a2] and not rows[0x61], "FireRed: the common and the town's, none of Hoenn's")
rows = Mask.rows(Tiles, "leafgreen", "pewter_outdoor")
check(rows[0x62] and rows[0x2a9], "LeafGreen: a pair with a name of its own")
check(Mask.rows(Tiles, "emerald", "general__celadon_city")[0x2a2] == nil, "Kanto's are not Emerald's")
-- Kanto inside Emerald: its pairs have the region's name in front.
rows = Mask.rows(Tiles, "emerald", "kanto.general__celadon_city")
check(rows[0x62] and rows[0x2a2] and not rows[0x61], "Emerald with Kanto in it: Celadon has Kanto's")
check(Mask.rows(Tiles, "emerald", "kanto.pewter_outdoor")[0x2a9], "also in a pair with a name of its own")
check(Mask.rows(Tiles, "emerald", "johto.general__violet_city") == nil, "none in a region with no list")
rows = Mask.rows(Tiles, "firered", "general__saffron_city")
check(rows[0x298].small and rows[0x2c2].wall, "Saffron's homes glow faintly, Silph Co. is a front of glass")
check(Mask.rows(Tiles, "emerald", "general__rustboro")[0x212].lamp, "Rustboro's street lamp")

-- A map another mod draws, as Johto's.
rows = Mask.drawnRows(Tiles, {
  [1] = { like = { { "pallet_outdoor", 0x058 }, { "pallet_outdoor", 0x299 } } },
  [2] = { like = { { "general__saffron_city", 0x298 } }, boxes = { lamps = "4,4,8,7" } },
  [3] = { like = { { "pallet_outdoor", 0x001 } } }, [4] = { boxes = { neon = "0,0,4,4" } },
})
check(#rows[1].parts == 2 and #rows[1].parts[1].boxes > 0, "what it is made of shines as in Kanto")
check(rows[2].small and rows[2].lamp, "and its own drawing with it")
check(rows[3] == nil and rows[4] == nil, "nothing lit, or of a kind not known: dark")
check(Mask.drawnRows(Tiles, {}) == nil, "no lights at all")

-- A tileset of two metatiles by a row: dark, white, blue and red pixels.
local COLORS = { ["#"] = { 0, 0, 0 }, w = { 1, 1, 1 }, b = { 0.5, 0.7, 1 }, r = { 1, 0.6, 0.6 } }
local function picture(pixels, w, h)
  return {
    getDimensions = function() return w, h end,
    getPixel = function(_, x, y)
      local c = pixels[y * w + x]
      if not c then return 0, 0, 0, 0 end
      return c[1], c[2], c[3], 1
    end,
    setPixel = function(_, x, y, r, g, b) pixels[y * w + x] = { r, g, b } end,
  }
end
local under = {}
for x = 0, 31 do
  for y = 0, 15 do under[y * 32 + x] = COLORS[({ "#", "w", "b", "r" })[x % 4 + 1]] end
end
local tileset = {
  cols = 2, midToSlot = { [7] = 0, [9] = 1 }, imageData = picture(under, 32, 16),
  overImageData = picture({ [1] = COLORS["#"] }, 32, 16),
}
local function litBy(kind, mid)
  local data = picture({}, 32, 16)
  local tiles = { hoenn = { general = { [kind] = { [mid] = "0,0,4,1" } } }, emerald = {}, ruby = {} }
  local places = Mask.fill(data, tileset, Mask.rows(tiles, "emerald", "general__x"))
  local at0, out = tileset.midToSlot[mid] * 16, {}
  for x = 0, 3 do out[#out + 1] = select(4, data:getPixel(at0 + x, 0)) == 1 and "*" or "." end
  return table.concat(out), places[mid]
end
check(litBy("light", 9) == ".***", "light: all but the dark ones")
check(litBy("dark", 9) == "*...", "dark: only those")
check(litBy("glass", 9) == "..*.", "glass: only the bluish")
check(litBy("light", 7) == "..**", "the upper layer covers the lower")
local _, place = litBy("lamps", 9)
check(place.lamp and place.x == 16 and place.y == 0 and place.cx == 2.5 and place.cy == 0.5, "where the light is")
check(select(2, litBy("dark", 9)).lamp == false, "a window is no lamp")
check(select(2, litBy("small", 9)).small and litBy("small", 9) == ".***", "small: as light, and marked")
check(select(2, litBy("smallDark", 9)).small and litBy("smallDark", 9) == "*...", "smallDark: as dark, and marked")
check(select(2, litBy("wall", 9)).wall and litBy("wall", 9) == "..*.", "wall: as glass, and marked")

-- On the screen: a map of one lit tile at 5, 5.
local strength, kept, drawn, session = 1, 0, nil, "emerald"
local windows, own, drawnRows = true, nil, nil
local engineMap = {
  currentDef = function() return { mapType = 1 } end,
  worldMidAt = function(x, y) return x == 5 and y == 5 and 9 or 3, "general__x" end,
}
local canvas = { getDimensions = function() return 240, 160 end }
local graphics = {
  getCanvas = function() return canvas end,
  newImage = function(data) return { data = data, setFilter = function() end } end,
  newQuad = function(...) return { ... } end,
}
local function newLights()
  return Lights.new({
    Map = engineMap, Tiles = { get = function() return tileset end }, Mask = Mask,
    tiles = { hoenn = { general = { light = { [9] = "0,0,4,1" } } }, emerald = {}, ruby = {}, kanto = {} },
    graphics = graphics, newData = function(w, h) return picture({}, w, h) end,
    paint = { keep = function() kept = kept + 1 end, draw = function(cells, ...) drawn = { cells, ... } end },
    carried = { at = function() return own end }, windows = function() return windows end,
    version = function() return session end, drawn = function() return drawnRows end,
    light = function() return strength, 0.4 end,
  })
end
local lights = newLights()
local function frame(camX, camY)
  kept, drawn = 0, nil
  lights.before(camX, camY)
  lights.after()
  return drawn
end
local got = frame(30, 20)
check(kept == 1 and #got[1] == 1 and got[1][1].x == 50 and got[1][1].y == 60, "the light at its place")
check(got[2] == nil and got[3] == 1 and got[4] == 0.4, "with its strength and its halo's")
check(got[1][1].image == frame(30, 20)[1][1].image, "a tileset's picture is made once")
check(frame(16 * 8, 0) ~= nil and frame(16 * 9, 0) == nil, "three tiles off the screen still count, four do not")
check(kept == 0, "no light: the scene is not copied")
own = { mode = "glow" }
got = frame(30, 20)
check(#got[1] == 1 and got[2] == own, "the player's light with the windows'")
windows = false
got = frame(30, 20)
check(#got[1] == 0 and got[2] == own and kept == 1, "LIGHTS off: the player's alone")
own = nil
check(frame(30, 20) == nil, "neither: nothing")
windows, own = true, { mode = "glow" }
strength = 0
check(frame(30, 20) == nil and kept == 0, "by day nothing")
strength, own = 1, nil
lights.after()
check(kept == 0 and drawn == nil, "nothing without its before")
session = "firered"
lights = newLights()
check(frame(30, 20) == nil, "FireRed does not take Hoenn's list")
drawnRows = { [9] = { boxes = { light = "0,0,4,1" } } }
lights = newLights()
check(#frame(30, 20)[1] == 1, "a pair of another mod's goes by what it says")

-- Sky calls them round the weather, outdoors and on the engine's own map.
local order, claimed, map = {}, nil, { mapType = 1 }
local function note(name) return function() order[#order + 1] = name end end
local engine = {
  FieldView = { draw = function() end }, FieldWeather = { draw = note("weather") },
  Map = { currentDef = function() return map end }, Pipelines = { worldPipeline = function() return claimed end },
}
Sky.install(engine, nil, function() end, { before = note("before"), after = note("after") })
local function called()
  order = {}
  engine.FieldWeather.draw(0, 0, 240, 160)
  return table.concat(order, " ")
end
check(called() == "before weather after", "round the weather: " .. called())
map = { mapType = 8 }
check(called() == "weather", "not indoors")
map, claimed = { mapType = 1 }, "voxel"
check(called() == "weather", "not when a render mod draws the ground")
t.finish()
