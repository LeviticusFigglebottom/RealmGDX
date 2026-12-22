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
## Difficulty

Details: `docs/cloud/db/DIFFICULTY.md`. Proof: `game/world/dungeons/db/tests/test_delve_e2e.gd` (from the title, region
on, player keys only) and `test_delve_settings.gd` (unit, planted faults).

### The player's path

1. **Title -> New Journey.** The New Journey page lists "The places below" among the basic rules (beside "How hard a
   fight is"); its options read Lantern lit, Wayfarer, Old blood, No quarter, with the rule's player words under it.
   Left alone: Wayfarer's road. (Reachable: menu row; e2e NJ sets it on the page's model, `M6SchemaConfig.set_knob`.)
2. **Into the world (REALM_REGION=1).** The setting travels in the journey's overrides (saved, kept by Continue).
3. **Town talk.** Talk to someone in the settlement nearest a dungeon: the opening news line tells of it, in the
   setting, for you ("They say Padruig's Hall, the haunted manor by Draunbrook, is a small place, under the hour, and
   nothing a careful soul need fear."). (Reachable: the interact key on a resident; e2e checks the rumour lands in that
   settlement's news.)
4. **At the mouth.** Walk up to a dungeon entrance: the prompt is two lines, `[E] Go down into the <site> near <town>`
   and the reading: signs at the entrance, size, danger for you (or your party), the setting's name. (Reachable: the
   move keys and the prompt; e2e MOUTH.)
5. **Down.** The interact key: the level's dwellers carry the setting (wits, numbers, damage, tells). On each level
   reached first, the setting's supplies go into your pack with a toast. In Lantern lit a heavy blow is called
   ("Deserter draws back for a heavy blow!"). (Reachable; e2e IN.)
6. **Falling.** Go down in a fight below: after the down you wake a step out of the mouth you went in by, and the story
   is told (dragged out by a companion, found by someone from the town, thrown out robbed, held prisoner and escaped).
   The journal has it, the notice feed has a deed, the town tells it, the save keeps it for you and for the place.
   (Reachable; e2e FALL, SAVE.)

### What is reachable, only a panel, missing

| Thing | State |
|---|---|
| Choosing a setting | Live: New Journey's basic rules |
| Wits, numbers, damage, tells in a site dungeon | Live (region on); the barrow and the wild lairs are unchanged on purpose |
| Party scaling | Live for co-op slots below; companions/war band do not go below (missing: their bodies underground) |
| Reading at the mouth | Live, words in the prompt; the arch is not dressed with the signs (missing: PC dressing) |
| Town rumour | Live through SettlementTalk's news (one news line a talk) |
| Supplies | Live, once a level per player |
| Defeat story | Live, region on, in site levels; the barrow's own defeat path is unchanged |

### Photograph (PC, GPU)

- New Journey page, basic rules, the row "The places below" open on Old blood (its words under it), 16:9 and 21:9.
- Region on, seed of the e2e (`test_delve_e2e`, first mouth with dwellers near the start town): stand 3 m from the
  mouth facing it at dusk; the two-line prompt with the reading; the same with Old blood and No quarter (the danger
  band should climb).
- Below, Lantern lit, the entry room: the supplies toast on arrival; then stand by a pack: the "draws back for a heavy
  blow!" toast with the wind-up ring; compare the wind-up with No quarter (shorter, no call).
- After a fall: the hero a step out of the mouth, the story toast, then the journal page "Fallen in the ..." and the
  town's resident saying it.
- For the dressing lane: what the arch could show per band (0 cold hearth, 1 scattered old bones, 2 fresh claw marks, 3
  a warning post with a skull, 4 a heap of bones) and per faction (banners, chalk signs, webs...): words are in
  `data/themes/fantasy/dungeons/delve_text.json`.
