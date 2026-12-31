# Advance Day: the guide

Every option and rule of [Advance Day](https://github.com/gpicart/adv-day), in detail.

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
- Berries, tides and the daily events of Ruby, Sapphire and Emerald stay on the game's own clock, which only sleeping to the next day moves, by a whole day. So, unless DAY LENGTH is REAL, the clock on the wall shows their hour and not the sky's.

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
- With [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea), Kanto, Hoenn and Johto in one game, the three regions light up, and the beds of your rooms in them, and those of the houses you buy, ask too.

MY LIGHT is the one you carry, in the five games and at the same hours: GLOW lights the ground round you, TORCH what is ahead of you. It needs COLORS on, not LIGHTS.

## The beds

Every POKéMON CENTER has a bed in a corner, on the ground floor. The nurse tells you about it the first time you come into one, unless DAY LENGTH is on REAL.

A on that bed, or on the one of your own room, asks until when to sleep: MORNING (6:00), DAY (10:00) or NIGHT (20:00). If that hour has gone by, you wake up the next day. Your Pokemon wake up healed, as at the nurse's. The next day is a new one for the game too: in Hoenn berries grow a day, and daily gifts, the lottery and the rest come round again. That happens once for each real day: if you sleep to the next day again before midnight, only the hour changes and your Pokemon are healed. With DAY LENGTH on REAL the beds do nothing.

- In Mauville, Celadon and Goldenrod the bed is on the left; in the other Centers, on the right.
- The hall of Hoenn's POKéMON LEAGUE has none: the Center of Ever Grande does.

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
