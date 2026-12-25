-- The light the player carries at night (docs/dev/day-night-plan.md, "The
-- player's light"): GLOW, round them, or TORCH, ahead of them.  Where it is
-- and where it points; src/LightPaint.lua paints it.
local PlayerLight = {}

local ANGLES = { right = 0, down = math.pi / 2, left = math.pi, up = -math.pi / 2 }
ANGLES.east, ANGLES.south, ANGLES.west, ANGLES.north = ANGLES.right, ANGLES.down, ANGLES.left, ANGLES.up
-- How fast the torch follows the player's turn, in radians a second: a turn
-- round takes a fifth of a second instead of a jump.
PlayerLight.SPEED = 5 * math.pi

-- From `angle` to `target` by the short way, `step` at the most.
function PlayerLight.turn(angle, target, step)
  local left = (target - angle + math.pi) % (2 * math.pi) - math.pi
  if math.abs(left) <= step then return target end
  return angle + (left < 0 and -step or step)
end

-- `player` is the engine's (px, py, facing, visible); `mode()` answers "off",
-- "glow" or "torch"; `now()`, seconds.
function PlayerLight.new(player, mode, now)
  local self = {}
  local angle, last

  local function follow(facing)
    local target, time = ANGLES[facing] or ANGLES.down, now()
    angle = angle and PlayerLight.turn(angle, target, PlayerLight.SPEED * math.max(0, time - last)) or target
    last = time
  end

  -- The light with the camera there: { mode, x, y, dx, dy }, in the screen's
  -- pixels, the middle of the player and where they look; nil when there is
  -- none.
  function self.at(camX, camY)
    local kind = mode()
    if kind == "off" or player.visible == false or not (player.px and player.py) then
      angle = nil
      return nil
    end
    follow(player.facing)
    return {
      mode = kind, x = player.px + 8 - camX, y = player.py + 4 - camY, dx = math.cos(angle), dy = math.sin(angle),
    }
  end

  return self
end

return PlayerLight
