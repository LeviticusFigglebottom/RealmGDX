# Weather one can read from afar

Branch `claude/cloud-we-afar`, on `cloud-z-r29` 297a483dfb. The lead's order of 30 December. Rules: `game/world/weather/we_front.gd` (pure, over the live
sim); numbers: `front` in `data/world/weather_acts.json`; walked by `game/scenes/valley/we/valley_front.gd` (a `ValleyLife` provider); drawn by
`we_front_air.gd` and `we_front_air.gdshader` beside it; words: `country.front`, `front_night`, `calls.before_*` in `weather_words.json`.
`we_land_cap` is gone: this draws what it drew.

## What a player meets
- **A front.** Harder weather than there is now stands on the horizon minutes before its hour: a wide dark deck with a torn top, thinning to its ends, and shafts of
  rain or snow under it with light between them. Sand and a blizzard are a wall from the ground, fog a low bank; over dry land rain and thunder drive dust before them.
- **It is the weather that comes.** Its kind, its hour and its side are read off the turn the sim will take: it comes from where the wind blows when it is here, at that
  wind's pace (9 to 22 m a second of play, so some 100 to 240 s of sight). He runs from it or at it: it is over him in its hour all the same, and never leaps.
- **It is here by degrees.** The deck goes over his head, then sun, sky, haze and drops go over in 12 s (they switched in one frame). A load, a slept night and a weather set by hand
  still switch at once.
- **Gone by.** When it gives way its rear edge draws off down the wind.
- **The lands about.** Up to two lands within 1600 m that have a weather of their own show it, on their own side and as wide as they lie before him. When he walks into one,
  that very bank is the front that comes on.
- **He is told once,** from which side, with words of their own by night; not under a roof and not in rain already.
- **People go in before it is here:** 30 minutes (some 37 s) before rain or snow, 45 before a storm; called with words that fit a dry street. Washing, shutters, stalls, the other
  settlements and the workers at the roadside go by the same call; herds go under the trees an hour before a storm. On the road they walk on till it is here.

## Two faults found and mended
- The scene looked at the sky every three hours, so a turn could be hours late; a land's own weather, due 40 minutes after the border, was. It is now taken in its own hour.
- At a border the 40 minutes were counted from that last look: they were often over already, and the land's weather was there in one step.

## For other lanes
`WeFront.asks(host, minute)` is what weather asks of whoever has a roof, before it is here; `WeatherActs.shelter` stays what it asks now. `WeFront.coming(host)` is the front itself.
The rig takes `turn_fade_s` on a snapshot. Nothing is saved, nothing under `chronicle/`, no DLL, no bake.

## Proof (Linux headless; pictures on llvmpipe, NOT GPU-verified)
- `test_we_front` 21/21: 230 fronts of 24 worlds came in the state, the hour, the wind and the pace they were seen in, none came unsaid; a front from the wrong side, one that
  keeps its pace, a light that switches and one who asks only today's sky are caught.
- `test_we_front_e2e` 13/13 and 5/5 (New Journey, `part=front`, `part=lands`; two halves, for memory): in its hour to 0.2 minutes, no faster than 20 m/s; after F9 within 3 m; 7 of the 8 whom a storm
  sends in are in at its hour (2 of them seen walking); over a border by keys the bank becomes the front, no faster than 12 m/s.
- Cost: 47 us of the main thread a frame, 3.3 ms at most (once, when an hour's weather of a land is asked first). Drawing, on llvmpipe at 640 x 360 over an empty frame: old cap 10 ms far
  (a tenth of the picture) and 36 ms from within; new front 23 ms far (four tenths of the picture) and 27 ms from within. No number of a graphics card.
- `we_front_film.gd` takes the pictures: `-- out=<dir> state=storm|snow|rain at=95,55,20,2,-12`.

## Not proved, or open
- Sand, blizzard, dust and lightning were seen in a bare scene only, not in the game. A fog front is a low bank; nobody has judged it in the game.
- Travellers on the road take shelter when it is here, not before.
- After a load he is told of the front once more, as of every sign.
- After an entry in the last minutes of an hour a land's weather has only that long to come: it then comes at up to 40 m/s.
- Odile Vane, sent to the Flagon by a storm, walks on the spot one metre from her seat (PEOPLE).
- One nameless object leaks at the exit of two WE journeys, with this work and without it.
