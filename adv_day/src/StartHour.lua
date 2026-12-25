-- The hour on the START menu: a small window at the top left
-- (docs/dev/day-night-plan.md, "The clock").
local StartHour = {}

local WIDTH, HEIGHT, LEFT, TOP = 5, 2, 1, 1

-- Safari Zone and Battle Pyramid have a window of their own in that corner:
-- the hour goes under it.
local function top(menu)
  local data = menu._data
  local own = data and data.extraWindow and menu._ctx and data.extraWindow(menu._kind, menu._ctx)
  return own and own.top + own.height + 2 or TOP
end

function StartHour.text(hour, minute)
  return ("%02d:%02d"):format(hour, minute)
end

-- `menu` and `window` are the engine's start_menu and window modules;
-- `time()` answers the hour and the minute, nil for no window.
function StartHour.install(menu, window, time)
  local draw = menu.draw
  function menu.draw(...)
    local hour, minute = time()
    -- The question on leaving the game takes the bottom of the screen and
    -- puts the rest aside.
    if menu.open and not menu._confirmExit and hour then
      local box = window.template(LEFT, top(menu), WIDTH, HEIGHT)
      window.stdFrame(box)
      window.printPx(StartHour.text(hour, minute), box.left * 8 + 6, box.top * 8 + 1)
    end
    return draw(...)
  end
end

return StartHour
