# Senses, calls and the parts of a scene (DB, 29 December 2026)

The owner: foes do not notice him until he walks in. Why it was so: every body noticed him at 9 m and no further, all round it, however he
went and whatever light he carried; and on the ordinary setting nobody ever called anybody (`call_m` 0).

**Which places.** `SiteSense.on(plan)`: a plan with `senses: 1`, or one in which any pack has a `scene`. No planner writes either today, so
every journey begun, every generated place and the barrow of the home keep what they had (test SE1). Numbers: `data/dungeons/db/senses.json`;
words: the theme's `dungeons/senses_text.json`; code: `game/world/dungeons/db/site_sense.gd`, `scene_parts.gd`, five short calls in
`dungeon_bestiary.gd`, one line in `valley_site_dungeons.gd` (`SceneParts.seat`), one in `living_valley.gd` (`lit`: a torch in his hand).

| | |
|---|---|
| **sight** | a clear line before it: 16 m when he walks, 18 when he runs, 8 when he creeps; out of the corner of its eye not half of that; behind its back nothing; without a light of his own 0.7 of it |
| **hearing** | by the way sound goes, round corners and through open doors, never through a shut one or the rock: 1.6 m when he creeps or stands, 7.5 walking, 12 running, 16 at a sprint |
| **the call** | whoever finds him calls. Who stands in its room knows at once; on the ordinary setting at most two others within 14 m of way come, when the sound has reached them (it goes 14 m a second). Lantern-lit: nobody; the harder settings 3 and 5, from 20 and 28 m. Nobody calls twice in 40 s, nor whoever was called: one cry does not empty a level |
| **struck** | a body that knew of nobody and is hit cries out while it lives; whoever stands within 9 m, sees it and does not sleep comes, also when it falls at once. For an arrow that holds in **every** place (the weapons lane's rule of e642390ab2, taken over: `SiteSense.struck`); where there are senses, for a blade too, and there a back turned sees nothing: a sentinel felled out of sight falls unheard |
| **lost** | neither seen nor heard for 2.5 s: it goes to where it last KNEW him, not to where he is, looks about for four seconds, and goes home |

The setting's wits (`wake_mult`) and what quiets him (`quiet`) still weigh on all of it. A sleeper and a back turned stay with `PostHold`.

## For whoever writes scenes (SiteScenes, the PC's dungeons lane)
`at`, `doing`, `asleep`, `unaware` and `walk` as you have them: nothing to change. Two more words a pack's `scene` may say, played here because
they need the body's own step:

- `"waits": true`, or `{"deep": 0.5, "near_m": 1.4}`: they stand still and know of nobody until he is so far into the room (a share of its
  depth from the door he comes in by) or so near to one of them; a sound and a line first, 0.9 s before they come.
- `"odds": "a"` on one pack and `"odds": "b"` on another of the same room: they fight each other while he is within 26 m, for real: about
  fourteen blows and one falls (it counts as fallen, `_on_site_hit`; he gets nothing for it). They notice him at not half the distance. Whoever
  does turns on him; the others go on. With nobody by they stand, so he always finds them at it.
- A body that hears a call has `rec.hark` until it goes (one to two seconds): a round should stand still for that long.
- `PostHold.first_blow(rec)` gives the first blow on whoever is asleep or unaware its double weight; `SiteScenes.make` does not call it yet.

## Proof
`test_db_senses` 19 of 19 (on a built crypt, tier 3), with planted: a body that never forgets, a shut door between them, deaf companions. Not played by a person.
How it changes the share of foes who know him before he is in the room: `FORMULA.md` (follows).

## For whoever joins it with `prod-weapons-r29`
`DungeonBestiary._struck_from_the_dark`, `STRUCK_SEEN_M`, `planted_deaf` and the two lines that call it go; `SiteSense.struck`, `.planted_deaf` stand for them
(called at the end of `_damage_occupant`). In `test_bow_draw` BWR plants `SiteSense.planted_deaf`.

## Beside it
A room that is held (SitePosts) was laid with a line of sight for every cell of its floor: 20.9 s of a level's worker in a crypt of tier 3, 1.1 s now, the same bodies on the
same cells in seven of seven levels.
