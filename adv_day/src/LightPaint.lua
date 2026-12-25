-- Paints the lights on the screen (docs/dev/day-night-plan.md, "The
-- lights"): a halo round each one, and the glass itself.
--
-- The scene is copied before the weather and the hour's colour.  A pixel of
-- glass is lit only where that copy still shows it, so a person or a tree in
-- front keeps it covered; the halo gives the ground back its own colours, a
-- little warmer.  So does the light the player carries.
local LightPaint = {}

LightPaint.HALO = { 1.00, 0.74, 0.34 }
-- Radius in pixels, strength, and how far below the light its middle is.
LightPaint.WINDOW = { radius = 22, strength = 0.42, drop = 4, glass = { 1.00, 0.84, 0.46 } }
LightPaint.LAMP = { radius = 44, strength = 0.72, drop = 6, glass = { 1.00, 0.95, 0.72 } }
-- Rows of small windows close together: their halos add up.
LightPaint.SMALL = { radius = 18, strength = 0.17, drop = 3, glass = LightPaint.WINDOW.glass }
-- A front that is all glass: as bright as a window it is one flat block, so
-- it is softer and shows more of the glass's own drawing.
LightPaint.WALL = { radius = 18, strength = 0.17, drop = 3, glass = { 0.94, 0.76, 0.42 }, detail = 0.9 }
-- How much of the glass's own drawing shows through its light.
LightPaint.DETAIL = 0.30
-- A lone window's halo stays under KNEE.  Where several meet, what they add
-- over it counts less and less and never gets to LIMIT, or the wall burns.
-- Lamps are far apart and keep all of theirs.
LightPaint.KNEE, LightPaint.LIMIT = 0.40, 0.55
-- The player's light.
LightPaint.CARRIED = { 1.00, 0.84, 0.55 }
LightPaint.RADIUS = { glow = 52, torch = 104 }

local GLASS = [[
extern Image scene; extern vec2 size; extern float light;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 glass = Texel(tex, tc);
  if (glass.a < 0.5) discard;
  if (distance(Texel(scene, sc / size).rgb, glass.rgb) > 0.06) discard;
  float bright = dot(glass.rgb, vec3(0.3, 0.59, 0.11));
  return vec4(color.rgb * (1.03 + color.a * (bright - 0.833)), light);
}]]

-- How strong one halo is: a window's in red, a lamp's in green.
local HALO = [[
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  float far = length(tc - vec2(0.5)) * 2.0;
  if (far >= 1.0) discard;
  return vec4((1.0 - far) * (1.0 - far) * color.rgb, 1.0);
}]]

-- All of them together over the scene.
local GLOW = [[
extern Image scene; extern vec2 size; extern float light; extern float knee; extern float limit;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec2 sums = Texel(tex, tc).rg;
  float sum = sums.r, room = limit - knee;
  if (sum > knee) sum = knee + room * (1.0 - exp((knee - sum) / room));
  return vec4(Texel(scene, sc / size).rgb * color.rgb * (sum + sums.g) * light, 1.0);
}]]

-- Round the player; the torch, a cone and a little light at their feet.
local CARRIED = [[
extern Image scene; extern vec2 size; extern float light; extern vec2 aim; extern float torch;
float cone(vec2 at, float far) {
  float ahead = smoothstep(0.80, 0.93, dot(at / max(far, 0.001), aim));
  return ahead * smoothstep(0.02, 0.10, far) * pow(1.0 - far, 0.8) * 0.75;
}
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec2 at = (tc - vec2(0.5)) * 2.0;
  float far = length(at);
  if (far >= 1.0) discard;
  float near = pow(1.0 - far, 1.4) * 0.62;
  if (torch > 0.5) near = max(cone(at, far), pow(max(0.0, 1.0 - far * 4.0), 1.5) * 0.5);
  return vec4(Texel(scene, sc / size).rgb * color.rgb * near * light, 1.0);
}]]

local function kindOf(place)
  if place.lamp then return LightPaint.LAMP end
  if place.wall then return LightPaint.WALL end
  return place.small and LightPaint.SMALL or LightPaint.WINDOW
end

-- Every shader reads the scene and how strong the light is.
local function send(shader, scene, light)
  shader:send("scene", scene)
  shader:send("size", { scene:getDimensions() })
  shader:send("light", light)
end

-- `graphics` is love.graphics, `newData` love.image.newImageData.
function LightPaint.new(graphics, newData)
  local self = {}
  local glass, halo, glow, carried, white, scene, sum

  -- A fresh canvas when the screen's size changed.
  local function prepare(w, h)
    if not glass then
      glass, halo = graphics.newShader(GLASS), graphics.newShader(HALO)
      glow, carried = graphics.newShader(GLOW), graphics.newShader(CARRIED)
      glow:send("knee", LightPaint.KNEE)
      glow:send("limit", LightPaint.LIMIT)
      white = graphics.newImage(newData(2, 2))
    end
    if scene and scene:getWidth() == w and scene:getHeight() == h then return end
    scene = graphics.newCanvas(w, h, { dpiscale = 1 })
    scene:setFilter("nearest", "nearest")
    sum = graphics.newCanvas(w, h, { dpiscale = 1 })
  end

  -- Keeps what `canvas` shows now.
  function self.keep(canvas)
    prepare(canvas:getDimensions())
    graphics.push("all")
    graphics.setCanvas(scene)
    graphics.origin()
    graphics.setScissor()
    graphics.setShader()
    graphics.setBlendMode("replace", "premultiplied")
    graphics.setColor(1, 1, 1, 1)
    graphics.draw(canvas)
    graphics.pop()
  end

  local function halos(cells)
    local screen = graphics.getCanvas()
    graphics.setCanvas(sum)
    graphics.clear(0, 0, 0, 0)
    graphics.setShader(halo)
    graphics.setBlendMode("add", "premultiplied")
    for _, cell in ipairs(cells) do
      local place, kind = cell.place, kindOf(cell.place)
      local radius = kind.radius
      graphics.setColor(place.lamp and 0 or kind.strength, place.lamp and kind.strength or 0, 0)
      -- The white image is two pixels wide: scaled by the radius.
      graphics.draw(white, cell.x + place.cx - radius, cell.y + place.cy + kind.drop - radius, 0, radius, radius)
    end
    graphics.setCanvas(screen)
    graphics.setShader(glow)
    graphics.setColor(LightPaint.HALO)
    graphics.draw(sum)
  end

  local function panes(cells)
    graphics.setShader(glass)
    graphics.setBlendMode("alpha", "alphamultiply")
    for _, cell in ipairs(cells) do
      local kind = kindOf(cell.place)
      local color = kind.glass
      -- The shader reads the alpha as the detail.
      graphics.setColor(color[1], color[2], color[3], kind.detail or LightPaint.DETAIL)
      graphics.draw(cell.image, cell.place.quad, cell.x, cell.y)
    end
  end

  local function beam(own)
    local color, radius = LightPaint.CARRIED, LightPaint.RADIUS[own.mode]
    if own.mode == "torch" then carried:send("aim", { own.dx, own.dy }) end
    carried:send("torch", own.mode == "torch" and 1 or 0)
    graphics.setShader(carried)
    graphics.setBlendMode("add", "premultiplied")
    graphics.setColor(color[1], color[2], color[3], 1)
    graphics.draw(white, own.x - radius, own.y - radius, 0, radius, radius)
  end

  -- `cells` are { x, y, image, place } in the screen's pixels; `own` the
  -- player's light (src/PlayerLight.lua), if any; `light` and `spread` how
  -- strong the glass and what falls on the ground are, 0 to 1.
  function self.draw(cells, own, light, spread)
    graphics.push("all")
    graphics.origin()
    graphics.setScissor()
    send(glow, scene, light * spread)
    send(glass, scene, light)
    halos(cells)
    if own then
      send(carried, scene, light * spread)
      beam(own)
    end
    panes(cells)
    graphics.pop()
  end

  return self
end

return LightPaint
