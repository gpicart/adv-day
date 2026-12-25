-- Draws the hour's colour over the map (docs/dev/day-night-plan.md, "The
-- colours"): right after the weather, so text boxes and menus, drawn later,
-- keep their colours.
--
-- With the engine's TILT the people stand on a canvas of their own, drawn in
-- a second pass; that one is coloured too.
--
-- The lights (src/Lights.lua) see the map before the weather and shine over
-- the hour's colour.
local Sky = {}

-- Pret's MAP_TYPE_TOWN, CITY, ROUTE and OCEAN_ROUTE.  Not UNDERWATER (5),
-- which the engine counts as outdoors.
local OPEN_SKY = { [1] = true, [2] = true, [3] = true, [6] = true }

function Sky.isOpen(def)
  return def ~= nil and OPEN_SKY[tonumber(def.mapType)] == true
end

-- Multiplies what the canvas holds by the colour; what is clear stays clear.
local function paint(graphics, r, g, b)
  local canvas = graphics.getCanvas()
  local w, h = graphics.getDimensions()
  if canvas then w, h = canvas:getDimensions() end
  graphics.push("all")
  graphics.origin()
  graphics.setScissor()
  graphics.setShader()
  graphics.setBlendMode("multiply", "premultiplied")
  graphics.setColor(r, g, b, 1)
  graphics.rectangle("fill", 0, 0, w, h)
  graphics.pop()
end

-- `engine` has the modules FieldView, FieldWeather, Map and Pipelines;
-- `color()` answers the three factors, nil for the game's own colours;
-- `lights` is src/Lights.lua's, if any.
function Sky.install(engine, graphics, color, lights)
  local function apply()
    if not Sky.isOpen(engine.Map.currentDef()) then return end
    local r, g, b = color()
    if r and r + g + b < 3 then paint(graphics, r, g, b) end
  end

  local weather = engine.FieldWeather.draw
  function engine.FieldWeather.draw(camX, camY, ...)
    local shine = lights and Sky.isOpen(engine.Map.currentDef()) and not engine.Pipelines.worldPipeline()
    if shine then lights.before(camX, camY) end
    weather(camX, camY, ...)
    apply()
    if shine then lights.after() end
  end

  local field = engine.FieldView.draw
  function engine.FieldView.draw(game, w, h, opts)
    field(game, w, h, opts)
    -- A render mod that draws the ground itself also gives it its light.
    if opts and opts.actorsOnly and not engine.Pipelines.worldPipeline() then apply() end
  end
end

return Sky
