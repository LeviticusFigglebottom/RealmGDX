# Cloud DB: what a player can reach

The bar: a system counts only when a player meets it from Title, New Journey, by real input. Other parts of lane DB
add their own sections here.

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
