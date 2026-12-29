# Magic, part traces: what a spell leaves in the open country, and who speaks of it

Code: `game/magic/spell_traces.gd` (SpellTraces). Numbers: `data/magic/walked.json` "traces"; words: the theme's
`magic/walked.json` "traces"; what people claim and what he finds: `data/surfacing/rumours.json` (`spell_scorch`, `spell_ford`, `spell_beacon`).

| Trace | How, by which keys | What it does | How long |
| --- | --- | --- | --- |
| burnt grass | Flame (staff in hand, Tab, the cast key) or any written heat spell into growing ground | the plants there go and the ground is black, in the spell's own shape. Not in rain, not in frost, not on roads, yards or rock | black for a day and a half, then it greens from the edge inward; gone after six days |
| a ford | Frost on open water, eight square metres or more in one cast | the ice bears him as before (`magic_river.md`), in the country's rivers too | the ice about a minute; people speak of it for four days |
| a watch-fire | Flame that comes down on the top of a high place, within six metres of its outlook: a tor, a chalk hill, a hillfort, a ruined tower. The place's card says it would be seen from every road below | a fire drawn up to 900 m off; it warms who stands by it, and the wolves of the night keep off as from any fire | lit after 18:00 it burns until 6:00, by day three hours; rain keeps it from taking |

**Who speaks of it.** One or two hours of the game later somebody has come by. From then on each trace is a subject of `ValleyRumours` like a
nest or a ruin: innkeepers, travellers, guards, pedlars, couriers, children and townsfolk tell of it, more or less truly, with the way there and a mark
on the map. When he goes to look, it is there, or it has grown over and the tale was old. Burnt patches within 25 m of each other are one thing to talk of (1, 4, 8 patches).

**Bounded.** 24 burnt patches, 8 fords, 8 fires in the world, the oldest goes first. Whole numbers, saved with the runes, wards and ice in the spell bridge
(`traces`; a save without it has none). Every player's traces are the world's; each hears of them for himself. No random numbers. With no trace a tick costs one test.

## Proof (Linux, headless)

- `test_sk_traces` 6/6: the shapes, the greening (planted fault), the thinned plants, the hours of a fire, the save (an older one has none), words and claims in both themes.
- `test_sk_traces_country` 8/8 in the open country (seed 5), by his own staff, spell and cast keys: grass burnt in a meadow at (386, 104) and not in the rain; ice on the
  country's river that bears him over deep water; a watch-fire on a hillfort by night, which Tide does not light, and he is warm by it; an innkeeper tells of the burnt grass and where it
  lies; quick save and quick load keep all three; after seven days nothing is left and nobody speaks of it. No SCRIPT ERROR.
- Cost: two dozen long patches at once are worked out one a step; the dearest step 7 to 15 ms on a busy cloud machine (once a new patch, and four times a day as it greens), a patch's drawing 1 to 14 ms. Not
  measured on the PC.
- Set, not walked: he is set down at each place, the weather and the hour are set, Frost is given him.
- **The plants themselves are not in a headless world**, so that they go is proved on the carpet's own rule (`GroundCarpet.thin`) only.

## Not done, not proved

- **Seen by software only, and only the fire** (three distances, llvmpipe, NOT GPU-verified): it draws, near and far. The black ground was seen by nobody.
- The burnt ground is a thin layer of its own over the terrain; under snow that falls later it would still be black. Trees and crops do not burn.
- A fan or a line across a road leaves its black on the grass at either side only (by rule, not looked at).
- Nobody comes to a watch-fire, and no war reads one. That would be the next step, with U.

## For the PC to photograph

1. A meadow of the country at noon: Flame three times into the grass 4 m before him, third person and first person; the edge of the black; the same six hours, two days and five days on.
2. A written Fan and Line of Flame into high grass; one across a road.
3. A tor or a hillfort at 22:00: the fire at 5 m, 80 m, 95 m (the near flame gives way to the far one at about 88 m), 300 m and 800 m from the road.
