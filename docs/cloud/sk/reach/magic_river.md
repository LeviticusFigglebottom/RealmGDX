# Magic, part river: ice on the water, and rot on the prison bars (spec row G111)

"Freeze the river, cross it, then thaw it under your pursuers. Rot the prison bars." Branch `claude/cloud-sk-magic-river`.
Code: `game/magic/river_ice.gd` (RiverIce), `foe_water.gd` (FoeWater), `prison_bars.gd` (PrisonBars), hooks in `spell_field.gd`.
Numbers: `data/magic/walked.json` blocks `ice` and `bars`; words: `data/themes/fantasy/magic/walked.json`.

## Path from the title

| Step | Where | Input |
| --- | --- | --- |
| Frost, and a shape for it | the writing table by the wise-woman's bench | E; `magic_core.md` |
| freeze | any bank of the river or the millpond, staff in hand, the crosshair on the water | Tab to the Frost spell, G |
| cross | walk onto it, cast ahead, walk on: three to five Darts for the 23 m north of the town | move key, G |
| thaw | from the far bank, the known Flame at the ice (or at who stands on it) | Tab to Flame, G |
| Rot | the alley behind the Flagon, after dark | E |
| the bars | taken by the watch, "go quietly"; in the lock-up behind the road watch's checkpoint | E, "Lay rot on the bars (1 of 3)", three times |
| go back | the lock-up's gate, while hours are owed | E, "Go back in and sit out the rest" |

## Ice

- Palm: a small floe before him. Dart: a tongue 6 by 3 m where it meets the water. Fan: 5 m before him. Tide-line: 9 by 3 m from
  his feet. Mantle: it freezes about him as he walks, for its six seconds. Sigil and Wall are as they were.
- Five patches a caster, the oldest goes first; 90 m2 a patch. 60 s in mild air, up to 120 s at freezing (the weather's own
  temperature). In the last 12 s it darkens and cracks. Laying Frost on it again renews it.
- It bears players, foes, the band, horses and townsfolk (`ValleyWorld.stand_y_at`). A boat stops at it as at a bank. It leaves a hole
  round a swimmer and a boat, and breaks over a head that comes up beneath it. It runs on over the low strand, so it is walked onto, not climbed.
- Heat takes every patch it touches at once, whole, his own too. Whoever stood on it is in the water: a foe soaked and
  chilled, striking at nobody until he is out (so is one whom a blow throws over the edge); a player with a limp and 30 of his wind gone. The same when its time is up.
- **Foes at the water.** Until now they walked along the river's bed. Now one who hunts goes in no deeper than 0.85 m. He looks for a way over ice, or round
  by Belorgard's stone bridge (60 m at most); with none he stands at the bank, and after nine seconds says so and turns for home. One
  who falls in swims back to the bank he came from. One who is only going home swims at half his pace. Archers and
  casters shoot over the water. Battle soldiers swim too: no war is stopped by a river.
- **Saved**, beside the runes and wards in the spell bridge (`ice`), with the time left: a save made on the ice would
  otherwise be loaded into the water. An older save is open water.

## The bars

- Only a prisoner who knows Rot sees the choice. Each of three casts: 14 Will, 6 health, an hour. It is rot's work: Sanctity does not answer that day.
- The card says what the guard does this hour: at the rail (he sees it), on his round (one time in five back
  early), dozing at night (four in ten that he hears the last bar fall). A guard of the walked town who sees him counts too.
- Caught: the bars are mended, four hours more, and the guard stays at the rail for six.
- Out: `ValleyLaw.break_out`. The breakout is one more crime on the one wanted record, cried to the watch captain. The rest of the time and the held
  goods are owed: the arrest card takes no coin for it, any new sentence and the assize add it on, and one can go back alone.

## Tests

RESULTS

## Not done, not proved

- No picture and no sound was judged: all of it ran headless.
- **Barred doors in dungeons do not take rot.** `DungeonPrison`'s gaol belongs to a fixed plan dungeon whose bars are
  voxels of one built volume; opening them needs a rebuild of its walls and its walk map. Not cheap.
- Dungeon pools do not freeze, and the beasts of the wild lairs (`WildBestiary`) never cross water, so not ice either.
- The mantle, the fan, boats and horses on ice are proved by rule or by the shared question only, not live.
- The cast key does nothing in the cell: hands are stowed there. The card is the way.

## Photo list (PC)

1. East bank north of the bridge, x -60 z -79, 10:00: a Frost Dart on the water, third person; then standing on it in first person looking down. Colour, edge at the strand, any flicker against the water.
2. The same patch 50 s later (darkened), and the moment it goes.
3. Two outlaws on the ice from the west bank, Flame at them: the splash, and how they look while they swim (they reel; there is no swim pose of their own).
4. The millpond from the jetty with a Tide-line beside a moored boat: the hole round her.
5. The lock-up at 14:00 after one bar and after the breakout: the black bars before the gate; the card with the guard's line at the largest text size.
