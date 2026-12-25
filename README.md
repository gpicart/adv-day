# Advance Day

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Morning, day, evening and night for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): a clock, the colours of the hour, lights at night, a bed to sleep in, and Espeon and Umbreon. The plan is [docs/dev/day-night-plan.md](docs/dev/day-night-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

It needs gen1recomp 0.4.20 or later. It does the same as `day_night` (somekindawizard) in Hoenn: use one or the other.

It works beside [Advance Moves](https://github.com/gpicart/adv-moves), [Advance Challenge](https://github.com/gpicart/adv-challenge) and [Advance Dex](https://github.com/gpicart/adv-dex). The wild Pokemon of each hour are Advance Wild's, part of Advance Dex: it goes by this clock.

## Options

OPTIONS has an ADVANCE DAY page, after BATTLE OPTIONS. Its values belong to the save: each playthrough keeps its own. Set before a new game (from the title screen's OPTIONS), they go with that new game.

| Option | Values | Default |
| --- | --- | --- |
| DAY LENGTH | 24 MIN / 72 MIN / 3 H / REAL | 72 MIN |
| COLORS | OFF / ON | ON |
| LIGHTS | OFF / ON | ON |
| MY LIGHT | OFF / GLOW / TORCH | GLOW |

## The clock

- A day lasts DAY LENGTH in real time, and only moves while you play. The game's speed does not shorten it.
- Morning starts at 4:00, day at 10:00, evening at 18:00 and night at 20:00.
- A new game starts at 10:00. A save from before the mod starts at the real hour.
- The START menu shows the hour.
- REAL is the game's own clock in Ruby, Sapphire and Emerald (the one on the wall of your room), and the computer's in FireRed and LeafGreen, which have none.
- Berries, tides and the daily events of Ruby, Sapphire and Emerald stay on the game's own clock. So, unless DAY LENGTH is REAL, the clock on the wall shows their hour and not the sky's.

## The colours

With COLORS on, towns, routes and every other place under the sky take the colour of the hour: pale in the morning, orange in the evening, blue at night. In the last half hour of each part they turn little by little to the next one's.

- Buildings, caves, the sea floor and battles keep their colours; so do text boxes and menus.
- Rain, fog and the rest of the weather are coloured with the map.
- It works with the engine's TILT. A render mod that draws the map itself gives it its own light.

## The lights

With LIGHTS on, the windows, the glass doors and the street lamps of the towns and routes light up at 18:00 and go off at 4:00, little by little, with a glow round them.

- They need COLORS on: over a map that stays in its day colours there is no night to light.
- Whoever stands in front of a window covers it, and so do trees and roofs.
- In Kanto, Cinnabar's mansion and the Power Plant stay dark.
- With [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea), Kanto and Hoenn in one game, both regions light up, and the bed of the room in Pallet asks too.

MY LIGHT is the one you carry, in the five games and at the same hours: GLOW lights the ground round you, TORCH what is ahead of you. It needs COLORS on, not LIGHTS.

## The bed

A on the bed of your own room asks until when to sleep: MORNING (6:00), DAY (10:00) or NIGHT (20:00). It moves the hour and nothing else: it does not heal. With DAY LENGTH on REAL the bed does nothing, as in the game.

## Espeon and Umbreon

A friendly Eevee that gains a level becomes Umbreon at night (20:00 to 4:00) and Espeon the rest of the time, by the hour of the sky. FireRed and LeafGreen never did it, for want of a clock; there it still takes the National Dex, as for every species past 151. With DAY LENGTH on REAL, Ruby, Sapphire and Emerald keep the game's rule.

## For other mods

    local day = mod.find("adv_day")
    if day then
      day.exports.hour()      -- 0 to 23; nil when no save is being played
      day.exports.minute()    -- 0 to 59
      day.exports.part()      -- "morning", "day", "evening" or "night"
      day.exports.isNight()   -- true at night
      day.exports.length()    -- 24, 72, 180 (real minutes a day lasts) or "real"
    end

`exports.setTime(hour, minute)` sets the clock (false on REAL), `exports.option(key)` and `exports.setOption(key, value)` read and set the options (`dayLength`: `"24"`, `"72"`, `"180"`, `"real"`; `colors` and `lights`: `"off"`, `"on"`; `myLight`: `"off"`, `"glow"`, `"torch"`).

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
