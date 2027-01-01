# The one great moment of a dungeon

A moment is something that HAPPENS and changes what the player does next. A generated dungeon has at most one, and only in
journeys of country number 5 and on. Rules: `data/dungeons/db/moments.json`. Words: `data/themes/fantasy/dungeons/moments_text.json`.
Code: `game/world/dungeons/db/site_moments.gd` (pure), `site_moments_live.gd` (mounted with the level).

- `SiteDeal.choose` deals each place the moment its country has met least, and the way it goes there (`play`).
- `SiteMoments.deal` writes `plan.moment`; an entered place keeps its own with its plan.
- How it stands is a tag `moment:<kind>:<how>` in the optional set `posts` of the place's save.
- No moment ever leaves him without a way out: a row walks every place with the moment spent and unspent.

## Graves: the dead get up (barrow, catacomb, crypt)

He walks past heaps of bones to a grave with a weapon worth having. Taken, they get up. Laid back, they lie down again.
A heap struck to pieces beforehand never rises.

| way | sign | what happens |
| --- | --- | --- |
| stand | a dead robber with something in his hand | all get up, and stand in the rooms between him and the way out |
| pass | a robbed grave, its owner gone, bare footprints | each lies until he goes by |
| come | words scratched on a slab | they get up one after another and come to him |

The nearest village speaks of it once, whichever he did.

Signals for sound (`sounded`): scrape, rattle, settle, roll. No sound exists for them yet.

## Gallery: the roof comes down (mine, siege tunnel, hold)

A passage on cracked pit props, only where a way round it is found without a key or a hidden door. Three seconds from the groan
to the fall; the stones hurt him and never kill him. The rubble stays for good and holds whoever is behind it, blows and looks too.

| way | what brings it down |
| --- | --- |
| behind | he is through its middle |
| walk | he runs there, or whoever hunts him does |
| strike | he knocks the wedge out |

Signals: groan, grit, fall, wedge.

## Water: it rises (cove, drowned temple, flooded depth, sewer)

Something worth having lies on a ledge nobody can climb to, and the water carries him up. Every door of the room stays open.

| way | sign | what happens |
| --- | --- | --- |
| wheel | a dark line round the walls, just under the ledge | he turns it, and may turn it back; the room stays as he left it |
| plate | a dead man with a warning scratched beside him | the water comes, stands a while, and runs out by itself |
| low | bones on the bottom, hands stretched out | the room stands full: he dives for it, or lets the water out, and then the bones get up |

Signals: wheel, pours, drains, rattle.
