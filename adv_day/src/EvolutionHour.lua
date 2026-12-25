-- Eevee's evolutions by the hour of the sky (docs/dev/day-night-plan.md,
-- "Espeon and Umbreon"): Umbreon at night, Espeon the rest of the time.
--
-- The engine asks its own clock, and finds none in FireRed and LeafGreen.
-- While it looks for an evolution, and only then, that clock answers with an
-- hour of its day or of its night.
local EvolutionHour = {}

-- The engine's day for Eevee goes from noon to midnight.
EvolutionHour.DAY, EvolutionHour.NIGHT = 12, 0

-- `evolution` and `rtc` are the engine's modules; `isNight()` answers for
-- the sky, nil to leave the game's own rule.
function EvolutionHour.install(evolution, rtc, isNight)
  local targetSpecies = evolution.targetSpecies
  function evolution.targetSpecies(...)
    local night = isNight()
    if night == nil then return targetSpecies(...) end
    local enabled, calcLocalTime = rtc.enabled, rtc.calcLocalTime
    rtc.enabled = function() return true end
    rtc.calcLocalTime = function()
      return { days = 0, hours = night and EvolutionHour.NIGHT or EvolutionHour.DAY, minutes = 0, seconds = 0 }
    end
    local ok, target, param = pcall(targetSpecies, ...)
    rtc.enabled, rtc.calcLocalTime = enabled, calcLocalTime
    if not ok then error(target, 0) end
    return target, param
  end
end

return EvolutionHour
