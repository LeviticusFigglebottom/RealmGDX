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

## Captive: somebody calls from a cage (warren, hideout, gaol, shrine)

Only where goblins, outlaws or a cult keep the first level. He calls when the hero comes near, and says where the key is.

| way | the key | freed |
| --- | --- | --- |
| guard | on the belt of one of them: off a dead man, or off one who has not noticed | goes with him to the daylight |
| nail | on a post in the guards' room | goes with him, slowly: he is lame |
| own | on a belt | he is one of theirs: walks out by himself, and no guard touches him |

Unlocked, he names another way (a wall that is none, or the one behind the chief). The hasp broken, he is free as well and everybody in
earshot comes. One of them standing over him for a breath hurts him, twice kills him. The cage stays shut and out of every way.
Out by any way with him near: he goes home, and the village says so; or that he was carried up dead.

Signals: far, near, key, opens, broken, guard, hurt, falls.

## Gate: it drops behind him (hideout, hold, warren, cove, shrine, gaol)

A hall where some of them lie, a gate drawn up over the way in, and a taut rope along the wall. The rope cut first, nothing ever falls.

| way | what lets it fall |
| --- | --- |
| cross | he crosses the middle; the sleepers were awake |
| bait | he takes the purse in the middle; the sleepers were awake |
| watch | the first of them who notices him pulls the rope; kill or pass them unseen and it stays up |

In every way: also as soon as one of them is awake while he is in the hall. The winch stands at the far end: four seconds at it raise the
gate for good, whoever lets go starts again. From outside a chain raises it at once. Out by any other way, or carried out, it is up when he comes back.

Signals: rope, cut, drops, guard, winch, rises, holds.

## The joint: how another kind is added

One row in `moments.json`, its words in `moments_text.json`, and one script `game/world/dungeons/db/moment_<kind>.gd` that
`extends "res://world/dungeons/db/site_moments_live.gd"`. Nothing else knows its name. `plan.moment` is `{kind, play, level, room, ...}`:
only words, numbers, lists and tables (it goes through a save).

The row: `kinds` (kinds of dungeon), `plays` (each `{id, ...}`: one way it goes; two places of a country take different ones), `town`
(pairs `[how, key]`: which mark makes the village say which list under `town`).

| static, pure, on the worker | |
| --- | --- |
| `deal(plan, play) -> Dictionary` | where in this plan it may happen: `{kind, play: <id>, level, room, ...}`; `{}` when nowhere |
| `lay(m, C, out) -> void` | on the built level: fills `out.points[id] = {kind, cell, room}` (cell with the level's origin), `out.rows` (more bodies, `role = "moment"`), any other key. `C` is `SitePostsLive.ground`: `cells, avoid, mouth, origin, rooms, vol, plan`. No points: no moment |
| `apply(session, slot, site_id, plan, how, has: Callable) -> Dictionary` | may the mark `how` be set: `{ok, why, post, undoes: [hows], passes: bool}`; `undoes` takes other marks away, `passes` sets none itself |
| `faults(prep, m, cut_off: Callable) -> Array` | for MO2 and MO3: what is wrong on the built level. `cut_off.call(prep, {lo, hi})` names the rooms and links one cannot come to with that box shut |

| in play | |
| --- | --- |
| `_man()` | mounted, or built again after a load: stands everything as `stands(how)` has it |
| `step()` | each physics tick: what sets it off |
| `use_points()`, `prompt(id)`, `use(id, player_slot)` | what he can press now, the line, what it does |
| `goes_out(fell)` | he leaves the place by any way, or is carried out |
| `_send("post", Moments.tag(kind, how), player_slot)` | the one way a mark is set, spent and undone (bus op `site_dungeon_progress`); the save keeps it |
| `_tell(text)`, `sounded.emit(what, where)`, `_draw()` | said to him; for AU; to be seen |

Cells to world: `best.cell_to_world(c)`; a child of the node stands at `(c + local_off) * S`, for the node is at the slot's origin.
To shut a way for everybody: `best._walls.fill_box`, `best.paths.shut_door(id, lo, hi)` and a `StaticBody3D`, as `moment_gallery.gd` `_shut`
does; to open it again `best.paths.open_door(id)`, the cells put back, the body freed.
Tests: `test_site_moments.gd` (every kind of itself), `test_site_moments_played.gd` (by keys; `-- kinds=<kind>`).
