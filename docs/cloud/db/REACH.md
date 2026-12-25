# Cloud DB: what the player reaches

The bar: a system counts only when a player meets it from Title, New Journey, by real input. The player's path to
each part of lane DB, one section a part.

## Kinds and sizes

Path: Title -> New Journey -> the world (region on) -> walk (or travel) to a dungeon mouth of the region -> the
interact prompt at the mouth names the place by the dungeon's own title (as its banner does), and its second line,
the reading of lane DB's difficulty part, carries the kind and the size band from `SiteSize`
(`[E] Go down into Fenunmere Court` / `Old bones scattered at the threshold: a haunted manor; a hold, one level
down: under the half hour; ...`) ->
the interact key -> level 0's entry room; the way-in toast ends with the kind and band ("A haunted manor, a hold").
Proof: `game/scenes/valley/tests/test_db_kinds_e2e.gd` (player commands only: teleport to stand, the interact key).

| system | reachable | only a panel / test | missing |
|---|---|---|---|
| the twelve new kinds (crypt, dragon_roost, beast_nest, insect_hive, oubliette, smugglers_cove, haunted_manor, ice_cavern, fey_hollow, cult_shrine, siege_tunnel, vault_library) | with `REALM_REGION=1`: the region's eleven dungeon POIs map to them (`kinds.json` `poi_kind`, biome-family bias); every new kind turns up over region-like sites (`test_db_kinds` K1) | atlas / Chronicle rosters map more POIs (crypt, mausoleum_row, smugglers_cove, wolf_den, dragon_skeleton, ...) | POIs like `crypt` or `smugglers_cove` are not tagged `dungeon_entry` in `_pois.json`, so the region never places them as dungeons; tagging them moves the pinned region plan digests (a region-lane decision). A smugglers' cove reaches the region only through coastal cave mouths and sinkholes. |
| their rooms, dwellers, hazards, puzzles, rewards, story | yes, as every site dungeon: purposes in the banners, occupants fought, traps sprung, puzzles and secrets by lane S's points, notice / rumour / journal lines from `site_text.json` | room blueprints (furniture) are data only | the builder does not yet realize blueprint props (PC dungeons lane, see `docs/cloud/s/REACH.md`); bodies listed in KINDS.md are stand-ins |
| size bands (den, hold, delve, deep delve) | yes: the mouth prompt and the way-in toast name the band | the entrance piece's width and waymark cairns (`SiteDungeonEntrance`, `test_site_dungeon_entrance` P1, `test_db_kinds` K3) | the region's mouths are RegionSites prefabs, not `SiteDungeonEntrance` pieces: no live code builds the entrance pieces yet (only `game/world/dungeons/tools/site_entrance_frames.gd`), so the piece's size does not show in the world until the region lane mounts them; deep delves need `dungeon.depth` 5-6 (advanced knob; default [1, 3]) |
| the twelve entrance pieces | test / picture tool only (`site_entrance_frames.gd`) | 25 recipes build, walk and stay in budget (`test_site_dungeon_entrance`) | mounting entrance pieces at region mouths (region lane, PC); the look (llvmpipe here, NOT GPU-verified) |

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
- (mended: one name everywhere, DIFFICULTY.md "One place, one name") The prompt named the POI ("Haunted Manor near Draunbrook") while the banner and talk used the plan's title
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
## Loot

Traced 2026-12-22 on `claude/cloud-db-loot` (base `claude/cloud-db-kinds` @ `18a1dfb3`). Details: `LOOT.md`.

### The path

1. Title -> New Journey -> the walked valley (`living_valley.tscn`). **The region is off by default**
   (`REALM_REGION=1` turns it on); with it off there is no site dungeon and none of this is reachable (the
   Hollowbone Barrow keeps its own hoards).
2. With the region on: walk to a dungeon mouth, `[E]` enters level 0 (`SettlementEntrances.interact`).
3. In a reward room: `[E] Open it` -> `ValleySiteDungeons.use_point` -> CommandBus `site_dungeon_progress`
   `loot_reward` -> `ValleySession.record_site_dungeon_progress` -> `SiteLoot.after_progress` -> ItemLedger
   `add_site_find` -> `ValleyPurse.reconcile`. A toast says what was taken ("You take The Gutter-King's Knife,
   127 cp, 2 tools and blades, 1 fine goods."); a boss room first says its hoard's line ("The band's strongbox,
   under the chief's bed."). A keepsake adds who wants it ("Mastersmith Orin Forge in Belorgard would want this
   back."); a book goes into the journal; a chart puts its site's mouth on the map.
4. Killing the boss (the pack `slay` over the bus, `boss_slain`) grants the boss hoard if its room was not opened
   first; then the room says "The hoard here is already yours."
5. In Belorgard, talking to the keepsake's owner: they ask for it ("That is my master's mark...") and the menu offers
   "I found something of yours: A master's hallmark punch." Choosing it gives it home: their thanks into the purse,
   a Gift deed (they and the town think better of you), a journal line. Selling or losing it, or keeping it 12 days,
   is settled the next time you talk to anyone (a Betray deed, a journal line).
6. With the key ring in the pack, `[E]` on a lock without its key opens it (once a site); with the grapnel, `[E]` on
   a door barred from this side opens it; with the lantern, arriving at a level tells its hidden way.
7. Wearing two or three pieces of one set turns more of its blow (the inventory screen's "Turns cuts ..." line
   reads `PlayerGear.turned`, so it shows the set's ward).

### Reachable, panel-only, missing

| system | reachable | only a panel / test | missing |
|---|---|---|---|
| reward room loot (coin, goods, meant things by kind and dwellers) | yes, region on: `[E] Open it` | - | a default-on region (lead/PC decision) |
| boss hoard by kind | yes: boss slain, or its room opened | - | the bosses part's fights decide `boss_slain`; the hoard waits for either |
| uniques gone from the world once found | yes (save `taken`) | - | a Chronicle line when one is found (the item is promoted to a Chronicle item already) |
| sets and their ward | yes, worn from the inventory | - | the card does not name the set or count pieces worn (PC UI lane) |
| tools (key ring, grapnel, lantern) | yes, by `[E]` and on arriving at a level | - | the card does not say what the tool does (PC UI lane) |
| books (lore, `book_teaches`) | yes: found -> journal | - | the bosses part reads `book_teaches` |
| charts | yes: the mouth on the map (`MapKnowledge`) | - | - |
| keepsakes returned / kept / sold | yes: talk to the owner in Belorgard | - | owners only among Belorgard's cast |
| the old random chest and the ripple's weapon | no longer, where a site has a plan | - | - |

### Proof: `test_db_loot_reach` (live, REALM_REGION=1, seed 1, ~3 min; CI-registered)

Player commands only (teleport to stand as the S reach test does, the mouth's interact key, the interact key on
reward points and stairs, the talk's `talk_to` and `choose`): DL0-DL1 into slot 1 (a tier 1 ruin hideout of
bandits); DL2 two reward rooms gave 2 meant things into the ledger (the ledger grew by exactly those, each with its
row and past) and 148 cp into the purse (120 -> 268), the ledger's coin reading the same; DL3 the boss room gave
the ruin hideout's hoard with The Gutter-King's Knife, taken from the world; DL4 a second press gives nothing; DL5
out by the mouth, into slot 2 (a mine), down its stair: a master's hallmark punch, Mastersmith Orin Forge promised in
the save; DL6 talking to him offers it back, the choice gives it home: +55 cp, "returned" in the save (round-trips),
a Gift deed. 8/8.

### What the PC should photograph (llvmpipe here is not a look)

1. `REALM_REGION=1`, seed 1, New Journey: walk to the first dungeon mouth (slot 1, the ruin hideout; its mouth is
   `ValleyWorld.region.design.entrances[0]`), `[E]`, then the reward room L0R05 ("[E] Open it"): the toast "You take A jade figure from across
   the sea, 21 cp, 2 fine goods." at the HUD's toast line, readable at 16:9 and 21:9. Daylight outside, any hour.
2. Same site, the boss room L0R03: the two-sentence toast (hoard line then the take); then the inventory screen with
   The Gutter-King's Knife selected: its card (name; whether it shows the maker and the past is the UI lane's to judge).
3. Slot 2 (the mine), level 1, room L1R05: the keepsake toast naming Mastersmith Orin Forge; then in Belorgard at
   the smithy by day, talk to Orin Forge: the ask line and the menu row "I found something of yours: A master's
   hallmark punch."; choose it: his thanks line in the dialogue panel.
4. Any site with a set piece, worn: the inventory screen's "Turns cuts / points / blows" line before and after
   putting on a second piece of the set (the numbers rise, by 4 points a piece past the first for the set's kind of blow).

## Bosses

Region on (`REALM_REGION=1`) only, like every site dungeon. Proof: `test_db_bosses_e2e` (seed 1, New Journey, player
commands only: set down at a stand, the interact key, the melee swing, the valley's combat frame), 10/10;
`test_db_bosses_unit` 19/19 (planted faults). Details: `docs/cloud/db/BOSSES.md`.

| What | Before DB | Now | How the player gets there |
| --- | --- | --- | --- |
| A boss in a site dungeon | the boss pack was a stronger body of the faction, nothing else (no phases, no name); `BossEncounterSim` (3 chronicle bosses) reachable only through the tactical combat panel, never in a dungeon | **live**: 23 bosses keyed by kind, faction and body; 2-3 phases by health, signature tells every 3rd wind-up, the room acts (adds, dark, collapse, flood, fire, ward) | walk to a mouth, E; down the stairs (E at a stair); walk into the boss room: its name and intro on the HUD (toast) |
| Learning its weakness | - | **live**: rumour ("Rumours?" to any resident), record (next to the boss room), survivor (level 0 entry room); saved per player | talk to a resident and pick "Rumours?"; or `[E] Read ...` / `[E] Hear ... out` in the dungeon |
| The weakness in the fight | - | **live**: weak type x1.5, open while winding x1.6, tells +0.3 s with the answer, one ward anchor fewer, endings that need it | automatic once learnt |
| Another way out | - | **live**: bargain, rest, trick, starve (3 days), spare (phase 3 of a person), free, leave; saved for everyone; coin through the one purse; deed, journal, town talk | `[E] <the ending's prompt>` at the dais (or at the boss for spare/leave, at the way in for a seal) |
| Names in the Chronicle | `BossEncounterSim` deeds only for its own panel bosses | **live**: a named boss slain: deed history by name, `BossEncounterSim.record_live_kill` (Chronicle `submit_deed`, triumph notice), its relic into the ItemLedger, the weapon's slay record named | kill it |
| The dragon over a region | - | **data-ready, pure tested**: prices x1.12-1.15 at its town, raid days, talk, tribute, news when slain; live once a `dragon_roost` site exists (kinds part) | travel to the roost's town: dearer bread, talk of it |

Not reachable / open:
- The dragon, the hive queen, the gaoler, the grey lady, the rime wight, the thorn queen and the sapper captain wait
  for their kinds (`dragon_roost`, `insect_hive`, `oubliette`, `haunted_manor`, `ice_cavern`, `fey_hollow`,
  `siege_tunnel`); their data is valid and keyed now (BU2).
- No HUD element of its own: lines go to the toast stack (`DungeonBestiary.notice`); the cues are a signal with no
  sound or look yet (PC lane). The record and the survivor have no prop; the held escort stands idle in the room.
- Raids are talk and a price bump, not a notice of their own; a sealed boss is starved only when its level is next
  mounted after 3 days.

PC photographs (seed 1, region on): slot 1 (Black Wenna of the Crooked Road, ruin hideout, level 0): the survivor in
the entry room; the boss room at the intro; phase 2 (the escort out, "side doors bang open"); phase 3 (fire patches on
the floor). Slot 3 (Quorrin, spire, level 3): the ward anchors in phase 2 and the roof dust in phase 3.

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

**Measured** (full run on the merged lane, partial at the handoff):

<!-- bots:reach -->
191 runs (16 kinds of 25, all 4 size bands, all 3 skills; delve setting `wayfarer`; rows in
`docs/cloud/db/bots_rows.jsonl`). The other 9 kinds and the three other settings were not run before the handoff
(see BOTS.md "Run status").

| size | skill | runs | cleared | deaths/run | mean min (cleared) | band min | supplies/run | puzzles skipped | bosses slain |
|---|---|---|---|---|---|---|---|---|---|
| den | novice | 16 | 5 | 3.1 | 0.7 | 3.0-8.0 | 3.4 | 0 | 5 of 16 |
| den | steady | 16 | 11 | 1.9 | 1.8 | 3.0-8.0 | 6.1 | 0 | 11 of 16 |
| den | expert | 16 | 14 | 0.2 | 1.5 | 3.0-8.0 | 3.7 | 0 | 15 of 16 |
| hold | novice | 16 | 1 | 3.8 | 1.9 | 10.0-30.0 | 3.4 | 4 | 2 of 16 |
| hold | steady | 16 | 5 | 2.5 | 3.0 | 10.0-30.0 | 6.5 | 0 | 6 of 16 |
| hold | expert | 16 | 13 | 0.5 | 3.1 | 10.0-30.0 | 4.9 | 0 | 13 of 16 |
| delve | novice | 16 | 2 | 3.6 | 6.8 | 30.0-90.0 | 5.1 | 4 | 3 of 16 |
| delve | steady | 16 | 3 | 2.2 | 9.9 | 30.0-90.0 | 8.2 | 2 | 3 of 16 |
| delve | expert | 16 | 4 | 1.1 | 12.4 | 30.0-90.0 | 9.0 | 1 | 4 of 16 |
| deep_delve | novice | 16 | 0 | 4.0 | 0.0 | 90.0-180.0 | 7.6 | 1 | 0 of 16 |
| deep_delve | steady | 16 | 0 | 1.7 | 0.0 | 90.0-180.0 | 10.2 | 2 | 1 of 16 |
| deep_delve | expert | 15 | 0 | 0.5 | 0.0 | 90.0-180.0 | 11.1 | 2 | 3 of 15 |

0 deaths by a blow with no tell on screen (7,548 blows taken); the longest empty dead end is 1 room, never more than 3
empty rooms in a row; 2 runs stuck (a deep delve's expert). Steady could not clear 10 of 32 tier-1 samples (each with
a tier-2/3 boss: barrow wight, werewolf, cave troll, hag, cave bear ...): BOTS.md "Listed for their owner".
<!-- /bots:reach -->

**Not yet:** the bots start at the mouth (the door's hold, `SiteDescent`, and the walk there are the other parts'
e2e tests'); bows, spells, shields' bash, sneaking, companions and the party are not played; the bots carry a fixed kit
(bots.json) plus the setting's supplies rather than buying it in town; a boss's "other way out" (bargain, trick, starve)
is not tried: bots fight.
