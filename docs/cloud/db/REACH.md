# Cloud DB: what the player reaches

The player's path from Title, New Journey, into the world, to each part of lane DB. (This branch writes the "Life
after" section; the other parts add theirs.)

## Life after

**Reachable (region on, `REALM_REGION=1`).** Title -> New Journey -> the Living Valley -> walk to a dungeon mouth in
the country (the mouths of `region.design.entrances`) -> `[E] Go down into the <site> near <settlement>` -> fight
(each pack that falls goes over the CommandBus: `site_dungeon_progress` / `slay`) -> the site is cleared (the boss
and every guard and lair pack) -> back up by the mouth -> the days pass (nights at the Flagon, waiting, a journey:
each midnight `ValleySession.advance_world_days` runs `SiteAfterLive.on_days`) -> the site moves on:

1. **At the mouth** the prompt says what changed: `[E] Go down into the Haunted Manor near Draunbrook (the watch of
   Draunbrook guards it)`, `(miners work it again)`, `(goblins hold it now)`, `(the dead walk it)`, `(dug over by
   robbers since)`.
2. **Inside**, the first room's banner toast adds the line of what it has become; a site taken by others has its new
   holders standing, with their own pack plan, and the site is no longer cleared; a looted site's chests are empty.
3. **In town**, any resident the player talks to may open with one line of the news, naming the place (one a
   conversation, three a day, each change twice, the freshest and nearest first).
4. **The player answers it**: clear the newcomers (or the risen dead, or the reinforcements) and the place is cleared
   again, secured, and the town says so; take the reward and nobody loots it; finish a fight you start, or the
   survivors fill the gaps in two days.

**Proved** by `game/world/dungeons/db/tests/test_db_after_reach.gd` (player commands only; CI-registered) and
`game/world/dungeons/db/tests/test_db_site_after.gd` (model, caps, planted faults, save, ValleySession).

**Only a panel / not yet:**

- Friendly holders (miners, a hermit, the watch, scholars) are words, not bodies: nobody stands in the level. The
  look is the PC's: see below.
- No journal entry or map mark for a change (talk, prompt and banner only).
- Region off (the default): the region's dungeons do not exist, so neither does their life after; the Hollowbone
  Barrow (slot 0) is not part of it.
- The Chronicle does not know (its `get_sites()` occupant stays the plan's); see AFTER.md "A Chronicle-side version".
- The prompt names the POI ("Haunted Manor near Draunbrook") while the banner and talk use the plan's title
  ("Padruig's Hall"): two names for one place, older than this part.

**For the PC to photograph** (region on, seed of a fresh New Journey; the e2e prints each line it checks):

- The mouth of `site_1` (first entrance, slot 1; the e2e stands the player at its `mouth`, facing the arch) before
  anything happened, and after one night at the Flagon once it is cleared (prompt with the note).
- The first room of the same site after the change, at the banner toast.
- The site taken by others in the e2e's AR8: the Ruined Tower near Fenothas (Kasir's Steeple), retaken by the
  restless dead after the third night; mouth prompt `(the restless dead hold it now)`, and its newcomers below
  (their 3 packs stand on the deeper levels; level 0 fields none).
- What the PC should make visible (look, not code): a guarded mouth wants a brazier and a guard; a resettled mine
  lamps in the adit and a cart; an outpost a banner over the way in; a looted barrow spoil heaps and an open lid; a
  haunted crypt a cold mist at the mouth at night. Keys of `after.json` `text.who` and `text.state` name them.

## Proof

**What the bots prove, and how far.** Three proof bots (novice, steady, expert; `docs/cloud/db/BOTS.md`) play a
sample of every dungeon kind and size from its mouth, as a player: they walk only where `SiteDungeonWalk` says a body
can stand (shut doors shut), use what is in reach through `ValleySiteDungeons.use_point` / `use_s_point` / `take_link`
(every effect over the CommandBus, `site_dungeon_progress`), and fight the level's own `DungeonBestiary` with the
journey's own hero (`ItemLedger` gear, `DungeonFight.perform_swing`, `RigActor.receive_hit`), reading tells only as
the HUD shows them. The level is mounted as the valley mounts it (`ValleySiteDungeons.mount` in a dungeon slot of a
small stand-in world, `DelveBotWorld`), in a booted New Journey session (slot 0); the bots do not walk from the title
screen to the mouth (the other parts' end-to-end tests do that): they start at the mouth.

**Proved by** `game/world/dungeons/db/tests/test_db_bots.gd` (CI, `test_db_bots`): the CI sample cleared within the
bands, every band's planted fault caught, the save is the bots' own count (over the bus), determinism, and the kill of
a guard of the boss's own kind no longer marks the boss slain (BT7). The full run: `run_db_bots.gd` (BOTS.md
"Results").

**Measured** (full run, 13 kinds x 3 sizes x 3 skills, `wayfarer` = the place as it is):

<!-- bots:reach -->
(filled from the full run)
<!-- /bots:reach -->

**Not yet:** the twelve new kinds, the den, bosses' phases, the loot manifest and the named delve settings are not on
this branch: the bots read them from the data once merged (BT1 plants a kind and a den band; `--setting=` takes a
setting). Bows, spells, shields' bash, sneaking, companions and the party are not played; the bots carry a fixed kit
(bots.json) rather than buying it in town.
