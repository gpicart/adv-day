# Day and night: plan

Morning, day, evening and night for the Gen 3 games on gen1recomp (Ruby, Sapphire, Emerald, FireRed, LeafGreen), and wild Pokemon that follow them.

Two parts that work alone and know each other:

- **adv_day** (Advance Day), a new mod in this repository, with adv-dex's layout and harness (api 3, `"games": ["gen3"]`, `engine_internals`, gen1recomp v0.4.20): the clock, the colours, the lights, the bed, and Eevee's evolutions by the hour.
- **adv_wild** (part of adv_dex until 2026-12-25), in `gpicart/adv-dex`: which wild Pokemon come out at each hour, in the tables, the DexNav and the Pokedex.

Status: approved 2026-12-25. All eight pull requests done; the debug menu's page is in `gpicart/adv-dex`.

## Decisions taken in the brainstorm

- Two mods, not one: a player may want the night without touching the wild Pokemon, or the other way round.
- The clock is Crystal's (gleaming_clock): a day lasts 72 minutes of play, and that can be changed.
- In Hoenn, berries, tides and daily events stay on the game's own clock. On the short day berries would grow 20 times faster while playing.
- Night changes how often a species comes. None disappears at any hour.
- Window lights are the largest piece of work, Kanto's above all, and come last.

## The parts of the day

| Part | Hours | With 72 minutes a day |
| --- | --- | --- |
| Morning | 4:00 to 10:00 | 18 min |
| Day | 10:00 to 18:00 | 24 min |
| Evening | 18:00 to 20:00 | 6 min |
| Night | 20:00 to 4:00 | 24 min |

For the wild Pokemon and for Eevee there are two halves: **night**, and the rest.

## The clock (adv_day)

An ADVANCE DAY page in OPTIONS, values per save, like the other Advance mods.

| Row | Values | Default |
| --- | --- | --- |
| DAY LENGTH | 24 MIN / 72 MIN / 3 H / REAL | 72 MIN |
| COLORS | OFF / ON | ON |
| LIGHTS | OFF / ON | ON |
| MY LIGHT | OFF / GLOW / TORCH | GLOW |

- The clock is kept in the save (`mod.save`) and moves only while the save is played: map, menus and battles. It counts real time, so the game's speed does not shorten the days. The rules come from gleaming_clock's GameClock.lua; the code is new.
- REAL is the game's own clock in Hoenn (`Rtc.calcLocalTime`, the one set on the wall clock) and the computer's in FireRed and LeafGreen, which have none (`Rtc.enabled` is false).
- The game's clock (`Rtc`) is only written by sleeping to the next day ("The bed"). Berries, tides, the lottery, outbreaks and the other daily events read it as always.
- **What this costs:** in Hoenn, with any length but REAL, the wall clock in the player's room and the sky show different hours. The wall clock goes on telling the hour that berries and tides follow. The hour of the sky is shown on the START menu (picture first).
- A new save starts at 10:00. A save from before the mod starts at the hour of REAL.

For other mods, `mod.find("adv_day").exports`:

| Export | Answers |
| --- | --- |
| `hour()`, `minute()` | The hour of the sky; nil with no game |
| `part()` | `"morning"`, `"day"`, `"evening"` or `"night"` |
| `isNight()` | Whether it is night |
| `length()` | 24, 72, 180 or `"real"` |
| `setTime(hour, minute)` | Sets the clock; false on REAL |

## The colours (adv_day)

- A tint over the map, drawn right after the engine's weather (a wrap of `FieldWeather.draw`), so text boxes and menus keep their colours. The mock-up was made this way on FireRed and Emerald.
- Outdoors only: `Dataset.isOutdoorMapType` of the current map. Caves, buildings and the sea floor do not change.
- In the last half hour of each part the tint moves to the next one little by little.
- It multiplies with rain, fog, ash and the other weather; pull request 2 takes a picture of each weather at night, and night gets lighter where the map cannot be read.
- Battles keep their colours in this plan.

## The lights (adv_day)

- In the evening and at night, windows and doors with people inside, and street lamps, light up.
- The mod ships positions only, never the game's graphics: the tiles that are windows, by tileset. The pixels come from the player's own import when the map loads.
- The list (src/LightTiles.lua) is ours, by tileset and metatile, with the boxes of each one's pixels that shine: one way for the five games, and it works on neighbouring maps too. [rse-day-night](https://github.com/somekindawizard/rse-day-night) bakes a picture for each town of Hoenn instead; none of its data is used. Ruby, Sapphire and Emerald share their metatiles' numbers but not every building's drawing, so some tilesets have a list by game.
- The scene is copied before the weather and the colour of the hour, and a pixel of glass is lit only where that copy still shows it: people, trees and roofs cover it. The glow round it is the scene's own colours given back, a little warmer.
- They follow the clock: on in the half hour before 18:00, off in the one before 4:00; the glow is weaker until 20:00, while there is light in the sky. With COLORS off there are none.
- Johto is drawn by A Tale Across the Sea, not read from a game: that mod says of each of its blocks which of Kanto's it is made of and where its own pictures shine (`exports.nightLights(pair)`, LightMask.drawnRows).
- Hoenn first, then Kanto and the Sevii Islands (src/KantoLightTiles.lua; FireRed and LeafGreen share their buildings). Cinnabar's mansion and the Power Plant stay dark on purpose. Rows of small windows (Saffron's homes, the Pokemon Tower) have a faint halo, or the wall between them burns. Halos that meet count less and less, up to a limit, so a wall with many windows never gets much brighter than one with a single window; lamps keep all of theirs. Fronts that are glass from side to side (Celadon's Department Store, Silph Co.) are the kind `wall`: a softer light that shows the glass's own drawing, and the balconies between floors stay dark.

## The player's light (adv_day)

- MY LIGHT: GLOW gives the ground round the player its colours back; TORCH, a cone ahead of them and a little at their feet. The torch follows the player's turn in a fifth of a second, so that it does not jump.
- The five games, outdoors, at the lights' hours. It does not depend on LIGHTS; with COLORS off there is none.

## The bed (adv_day)

A on the bed of the player's room: sleep until morning (6:00), day (10:00) or night (20:00), as on Crystal; the next day's, if today's has gone by, which the line on waking up says. With REAL the bed stays the game's.

The Pokemon Centers have one each, so that it can be done in every town (2026-12-28):

- The corner is ours (src/BedArt.lua, src/BedCorner.lua): a bed, a bedside table with a lamp and a rug, in the colours of each region. src/BedBlocks.lua draws it on copies of the blocks that were there and adds them to the set of tiles as the engine reads it; the player's import is not touched. They use palettes 13 to 15, free in both sets, and numbers from 0x600.
- src/CenterBeds.lua says where, by the shape of the room, and changes the map only where the corner's blocks are the ones it knows. In Mauville, Celadon and Goldenrod it is on the left, because Advance Learn's family stands against the other wall. On One Island the corner is the network machine's: the bed is below it.
- The nurse explains it once in a save (src/BedNews.lua), on entering by the door, never with REAL. Where another scene begins at the door she waits for the next Center.

Sleeping heals the party (2026-12-30). There is no machine beside a bed, so src/BedHeal.lua shows it on the dark screen: each Pokemon's own Ball comes down, and they shine to the Center's song, at the Center's pace. The file needs no other of the mod: A Tale Across the Sea has a copy for the beds of its houses.

A night to the next day is a day for the game too (src/Days.lua, 2026-12-30; it replaces, only for sleeping, the first idea that daily events keep to the real date). The mod counts the nights in the save, at most one for each real day (no week of berries in a minute); a further one moves only the hour. In Hoenn it moves the engine's clock by whole days (`session.rtcSkew`, which the save keeps), so the hour of the tides stays; the engine then does its daily work, in a Center on leaving it, as the game does. Other mods ask `exports.now()` for the date, and for beds of their own `exports.askBed(done)`, which is the whole question as in the player's room, or `exports.sleepUntil(hour)`, which only moves the time. Days that go by awake still count by the real date.

## Espeon and Umbreon (adv_day)

- FireRed and LeafGreen: the engine never lets Eevee evolve by friendship there, because it finds no clock. With adv_day it does: Umbreon at night, Espeon the rest of the time. adv_dex's Sun Stone and Moon Stone go on working.
- Hoenn uses the same hours, those of the sky. The game's are noon to midnight and midnight to noon. With REAL the game's rule is left alone; FireRed and LeafGreen have none, so there the real hour counts.
- Where: `Evolution`'s hour, only while it checks an evolution.

## Wild Pokemon by the hour (adv_dex)

A new row on ADVANCE DEX: **TIME OF DAY**, OFF / ON, default ON. It counts with WILD on GAME too, over the game's own Pokemon.

- Every species is of the **night** (Hoothoot, Gastly, Murkrow, Houndour, Zubat, Oddish), of the **day** (Pidgey, Ledyba, Taillow, Sunkern) or of **any hour**, the most common. One list for the five games, by family; it goes to gpicart as a table before coding.
- **At night, one encounter in two** is rolled on a table where the slots of the day's species belong to the night's species of that same map. The rest of the time the same is done to the night's species. So the wrong hour halves a species, and the right one takes what the other left. No species goes past three times its share (gpicart, 2026-12-25): where the only one of the right hour is rare, the others lose less than half.
- It is the way the guests already work (adv_dex's src/Wild.lua): the table is swapped before the game rolls. Repel, the abilities and the encounter rate stay the game's, and a species keeps its own levels on that map.
- A map with species of one half only does not change. No species is ever at zero.
- Grass, water and rods on outdoor maps. Not in caves or buildings, nor for roamers, outbreaks, Feebas's tiles, legendaries, Rock Smash or tutorials.
- NATIONAL's guests get more night species where a map has none, so that the night is noticed from the first routes on.
- **Which clock:** adv_day's when it is installed. Without it, the game's own in Hoenn; in FireRed and LeafGreen, where there is none, the row has no effect and says so.
- DexNav: a sun or a moon beside those species, with the shares of that hour. The Pokedex's WHERE tab: both marks and both shares; the notebook and the dark case, the mark and the better share.
- adv_challenge's WILD SCALING acts after this, as it does with the guests.

## Pull requests

| # | Where | What |
| --- | --- | --- |
| 1 | adv-day | Harness, mod skeleton, the clock, the options page, exports, this plan |
| 2 | adv-day | The colours, with a picture of each part and each weather; the hour on START (picture first) |
| 3 | adv-dex | TIME OF DAY: the list of species (table to gpicart first), the tables, NATIONAL's new night guests. Done |
| 4 | adv-dex | Sun and moon in the DexNav and the Pokedex (picture first). Done |
| 5 | adv-day | Lights: the mechanism and Hoenn (pictures first). Done |
| 5b | adv-day | The light the player carries at night: a row with OFF, GLOW (around the player) and TORCH (ahead), GLOW by default (gpicart, 2026-12-25). Done |
| 6 | adv-day | Lights: Kanto and the Sevii Islands (pictures first). Done |
| 7 | adv-day | The bed, Espeon and Umbreon. Done |
| 8 | both | Closing: the mods together, the debug menu's row for the hour, docs, release tooling |

Order: 1 first. Then 2 and 3 in parallel. 4 after 3; 5 after 2, 6 after 5; 7 after 1; 8 last.

Functions stay under about 40 lines, one job each.

## Tests

- Unit tests per module, against `.upstream/`: the clock (lengths, midnight, old saves), the parts and their blend, the swapped tables.
- **Shares report**: per game, map and hour, the real odds of each species. It fails if a species of a map is at zero at any hour.
- adv_dex's coverage report still ends empty with TIME OF DAY on.
- Drivers on the five games for every pull request that touches the map, the tables or a screen.
- Berries and tides: a driver plays a day of 24 minutes and checks that the game's clock did not move with it.

## Other mods

- `day_night` (somekindawizard) draws the same thing in Hoenn: both together would tint twice, so adv_day declares the conflict.
- adv_challenge and adv_moves do not read the hour.

## Out of this plan

Battle backgrounds by the hour, people who come and go with the hour, daily events for Kanto, music by the hour.
