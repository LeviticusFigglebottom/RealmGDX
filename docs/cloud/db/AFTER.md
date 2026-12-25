# Life after a site dungeon (cloud DB, part 5)

A dungeon the player cleared, or fought in and left half done, does not stand frozen. Over the following days it moves
along a small state machine chosen by its kind, its region and who lives near; the change is saved with the world,
held to caps, undone by the player, seen at the mouth and in the first room, and talked about in towns.

## The states

| State | Hostile | Moves on its own | What it means |
| --- | --- | --- | --- |
| `entered` | no | 60 % a day after 2 days | the player killed a pack and left the place not cleared |
| `cleared` | no | 45 % a day after 1 day | emptied by the player: up for grabs |
| `looted` | no | 20 % a day after 3 days | others came for what was left (only when a reward room was left full) |
| `resettled` | no | 6 % a day after 5 days | honest folk live or work there: a hermit, miners, herders, keepers, delvers, scholars, trappers, squatters, an outpost of the town |
| `guarded` | no | never | the town's watch, the lord, or wardens hold it |
| `quiet` | no | 5 % a day after 6 days | nobody wanted it, for now |
| `reinforced` | yes | never (waits for the player) | the survivors of a half-done fight called friends: every pack and the boss stand again |
| `haunted` | yes | never | the dead left lying got up again (only where at least 3 packs were left dead) |
| `retaken` | yes | never | another band moved into the empty halls, with a new pack plan |

Edges, per kind, are in `data/themes/fantasy/dungeons/after.json` (`default` per state, `kinds.<id>` replaces the
states it names). Today's 13 kinds and the 12 new ones (crypt, dragon_roost, beast_nest, insect_hive, oubliette,
smugglers_cove, haunted_manor, ice_cavern, fey_hollow, cult_shrine, siege_tunnel, vault_library) each have a
`cleared` table; any other kind falls back to the default. Some examples:

| Kind | After it is cleared |
| --- | --- |
| mine | miners reopen it (weight 5 near a town), retaken, looted, haunted if dead were left |
| ruin_hideout | the watch posts a guard or the town takes it as an outpost (near a town), retaken by bandits, looted |
| barrow, catacomb, crypt | grave robbers loot what was left, the dead rise, wardens seal it, retaken |
| dragon_roost | looted (everyone wants the hoard), the lord claims it (big sites), retaken by another great beast |
| insect_hive, beast_nest, warren | retaken: the hive regrows, a new beast moves in |
| vault_library | scholars come to read, looted, claimed by the lord |

Conditions an edge may carry (`if`): `reward_left` (a reward room of the plan is not emptied), `unburied` (at least
`caps.unburied_min_slain` packs were slain there), `near_town` (the roster has a near settlement), `big` (tier 4+).

## Regulated

`data/dungeons/db/after_rules.json`:

- `changes_per_day` 2 for the whole world; candidates that pass their daily roll are ordered by a hash of the day, so
  the cap favours no site.
- `cooldown_days` 2 between two changes of one site; `min_days` per state before it can move.
- `max_gen` 4: a site changes at most four times by itself, then it settles.
- `max_hostile` 3: when three sites are already held against the player, hostile outcomes are dropped from the
  tables (the friendly or quiet ones remain).
- `catch_up_days` 30: a long journey runs at most thirty days of changes.
- Talk: one line a conversation, `talk.per_day` 3 a day for each player slot, each change told `talk.repeats` 2 times
  (the least told first), only changes of the last `talk.fresh_days` 8 days.

## The player disrupts it

- Take the reward and nobody loots it (`looted` needs `reward_left`).
- Clear the newcomers, the risen dead or the reinforcements: the existing progress path fires `cleared` again, the
  row goes back to `cleared`, `secured` = 1, and the friendly outcomes (resettled, guarded) weigh `secured_bonus` (3)
  times more from then on: the town takes heart.
- Finish what you start: a site left half done for two days fills up again (`reinforced`).

## What changes in the place

`SiteAfterLive.on_days` acts on the site's shared save state (`SiteDungeonSave`, DUNG 255) and its plan:

- `looted`: every reward room of the plan is marked emptied (the chest is empty for everyone).
- `reinforced`, `haunted`, `retaken`: `packs_slain` emptied, `boss_slain` 0, `cleared` 0; the progress path's own
  `cleared` event fires again when they are slain.
- `haunted`, `retaken`: the plan's occupants are planned again for the new holder (`SiteDungeonPlanner._occupants`
  on a `SiteRng` of the plan's seed forked by the row's `occ`): the theme's `haunt_faction`, or a band of the kind's
  factions (kinds.json; else the theme's `newcomers` for the kind; else `default_newcomers`) other than the one there.
  The roster's plan for the site is replaced by an overlaid copy (`after_key`), so a level built from the old plan is
  built again the next time the player comes to the mouth (never under a player standing in it).

## Seen and heard

- The mouth: `[E] Go down into the Haunted Manor near Draunbrook (the watch of Draunbrook guards it)`.
- The first room of level 0: its banner toast adds the state's or the who's line ("The watch of Draunbrook keeps a
  post at the way in. A tired guard nods you through.").
- Town talk (any resident, Belorgard's or a region settlement's or a hamlet's, through `ResidentTalk._show`): one line
  of kind `site_after` naming the place ("The watch put a post at Padruig's Hall. Two men and a brazier, but it's
  something."). A site near the town that is talking is told first. After a second clearing: "They say goblins are
  gone from X. Second time it's been emptied."
- All text is theme data (`after.json` `text.state`, `text.who`, `cleared_again`), tokens `{site}`, `{near}`,
  `{faction}`, `{kind}`.

## Saved

`SiteDungeonSave.after` = `{day, sites: {site_id: {state, since, gen, who, faction, occ, clears, secured, prev}}}`,
written as `DUNG[255].site_dungeons.after` only when a site has a row (older saves stay byte-equal), read strictly
(unknown state, non-whole number, missing field: the section is refused). Row in `docs/SAVES.md`.

## Determinism

Pure model (`SiteAfter.step_day`): RealmRng `STREAM_TRV_NEWS` keyed by `hash("site_after|" + site_id)`, the day, and
the row's generation; talk picks on `STREAM_CNT_TEXT`. No global RNG, no player singletons. The same rows, days and
world seed give the same changes (test A5).

## Code

| File | What |
| --- | --- |
| `game/world/dungeons/db/site_after.gd` | `SiteAfter`: rules, tables, step_day, apply, on_entered, on_cleared, overlay_plan, save canon/read, data lint |
| `game/world/dungeons/db/site_after_live.gd` | `SiteAfterLive`: the session glue and what the player sees and hears |
| `data/dungeons/db/after_rules.json` | states, chances, caps, talk bounds (core, no theme words) |
| `data/themes/fantasy/dungeons/after.json` | tables per kind, who comes, newcomers, all text |

Hooks (each one or two lines, function-scoped):

| File | Function | Hook |
| --- | --- | --- |
| `game/world/dungeons/site/site_dungeon_save.gd` | `save_shared_dict`, `load_shared_dict` (+ `var after`) | the optional `after` field |
| `game/scenes/valley/valley_session.gd` | `record_site_dungeon_progress` | `SiteAfterLive.on_progress` |
| `game/scenes/valley/valley_session.gd` | `advance_world_days` | `SiteAfterLive.on_days` (summary `site_after`) |
| `game/scenes/valley/valley_session.gd` | `ensure_site_dungeon_roster` | `SiteAfterLive.overlay_roster` on its three returns |
| `game/scenes/valley/valley_site_dungeons.gd` | `roster` | `overlay_roster` |
| `game/scenes/valley/valley_site_dungeons.gd` | `prefetch` | `stale` -> drain + unmount |
| `game/scenes/valley/valley_site_dungeons.gd` | `banner` | `after_line` at level 0's entry |
| `game/scenes/valley/living_valley.gd` | `interact_prompt` (`dungeon_mouth`) | `SiteAfterLive.mouth_prompt` |
| `game/scenes/valley/living_valley.gd` | `site_dungeon_room_tick` | the banner toast adds `after_line` |
| `game/dialogue/resident_talk.gd` | `_show` | `SiteAfterLive.talk_decorate` |

## Tests

- `game/world/dungeons/db/tests/test_db_site_after.gd` (unit + ValleySession): lint clean for 25 kinds; 7 planted
  data faults and a zero cap caught; edges only along the tables, hostile states wait, `max_gen`; caps with forty eager
  sites (2 a day, 3 hostile, cool-down) and a planted raised cap seen; determinism; conditions; the player's
  re-clear and the secured bonus; the overlay plan (new faction's species only, deterministic); save shape, byte-equal
  without rows, 4 planted save faults refused; on a booted ValleySession: rows from progress commands, ten days of
  changes with their effects in the save, overlays in the roster, bounded talk, the Format-3 file round trip.
- `game/world/dungeons/db/tests/test_db_after_reach.gd` (end to end, REALM_REGION=1): New Journey, the mouth, packs
  slain over the CommandBus, nights at the Flagon, talk in Belorgard, the changed prompt and banner, the plan's key;
  then three more sites until one is taken by others: its new occupants, slain again, secured, the town's second
  word.

## A Chronicle-side version

This runs in GDScript over the session; `chronicle/` is untouched, so the world-vitality bands are unchanged. A
Chronicle-side version would need: a per-site state field next to `get_sites()`'s `occupant`/`occupant_faction`
(written by a `site_after` tick on the daily step, with the same caps), a deed for the player's clearing (today the
GDScript progress path knows it, the Chronicle does not), and the occupant faction change pushed back to the
Chronicle's site record so its rumours, quests and raids (lairs, bandit holds) follow who holds the place now.
