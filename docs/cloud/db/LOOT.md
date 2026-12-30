# Cloud DB part 3: loot worth the trip

Few things, each meant. A site dungeon's reward rooms and its boss give what the people who lived there left behind,
bounded per room, per site, per tier and by ceilings no hoard passes, the dragon's included. Everything goes through
`ItemLedger` commands and the one purse (docs/cloud/z/OWNERS.md). Player path: `docs/cloud/db/REACH.md` section
"Loot".

## What a player got before (traced on `claude/cloud-db-kinds` @ `18a1dfb3`)

Opening a reward room (`[E] Open it`, `LivingValley.site_dungeon_interact` -> `ValleySiteDungeons.use_point` ->
CommandBus `site_dungeon_progress` -> `ValleySession.record_site_dungeon_progress("loot_reward")`) did three things:

1. `SiteDungeonSave.loot_reward` marked the room looted (shared) and taken (per slot). No item.
2. `ValleyCausalRipples.on_site_dungeon_event` 3A rolled one random regional weapon
   (`LootRoller.roll_npc_weapon`, a "Site Guardian"'s heirloom of a random wealth tier) straight into the ledger
   with `ItemLedger.add_item` (not a command), and credited 40..120 cp to `ValleySurfaces` directly, whatever the kind.
3. Back in the scene, `ValleyGear.open_find` opened `LootBody.dungeon_chest`: `ItemSources.chest_plan(tier)` gear
   (tier 1: one weapon and two things, 12..60 cp; tier 3: two weapons, a piece of armour, three things, 120..420 cp)
   taken with `PlayerGear.take_new` (headless: all at once).

So every reward room of every kind gave 4 to 7 random items (a sword in a beast's nest, a spell staff in a mine) and
two purses of coin, and a boss gave a 150 cp bounty and nothing of its own. A shower.

## What a player gets now

When the site has a plan (the region on; `ValleySiteDungeons.roster()` gives the session the region roster), the
reward room's slice of the site's **manifest** is granted instead of both rolls above (the ripple's 3A and the old
chest stay shut when the DB loot answers; the boss and cleared bounties of 3B stay, they are the town's pay).

The manifest (`SiteLootRoller.manifest(plan, world_seed, catalogue)`) is drawn once per site from its plan:

| reward room kind | coin | goods | meant things (weighted; `none` keeps rooms sparse) |
|---|---|---|---|
| hoard | tier band x 1.0 x dwellers | 1 stack | set 3, unique 1, keepsake 2, relic 1, none 5 |
| cache | x 0.4 | 1 stack (the builders' stores) | tool 3, set 2, chart 2, keepsake 1, none 4 |
| relic | x 0.3 | - | unique 3, relic 4, keepsake 2, set 1, none 1 |
| lore | x 0.2 | - | lore 6, chart 3, none 1 |

A secret room draws once more. Who lived there (`dwellers`: the plan's faction, else the kind's builders) sets coin
and goods: bandits a cutthroat's purse (x1.5) and stolen cloth, fine goods and blades; smugglers casks and cloth;
forgefolk (mines, delve holds, siege tunnels) iron ingots and tools (x0.5 coin); a cult the altar's offerings and
relics; beasts hides, bones and what their victims carried (x0.3); the drowned pearls; makers stone and singing
shards; the fey glimmer; a dragon gold. The market's eight goods go into the purse's goods (sellable at any
market); the rest stay ledger stacks for crafting.

The boss hoard (`boss_hoards`, keyed by kind, 25 kinds and a default) is granted once per site to whoever gets there
first: when the boss is slain (`boss_slain` event) or when its room's reward is opened (a sneak can take it). It
holds coin (scaled by tier), the dwellers' goods and its things: a unique of the kind first (boss-only uniques
before the kind's own), then a relic, a set piece, a book.

### The meant things (data/themes/fantasy/dungeons/loot.json)

| class | what | count | what it does |
|---|---|---|---|
| unique | named arms and armour with a maker, an age and a past, found in fitting kinds (`Sorrowmere` in a barrow, `Coalbiter` in a mine, `Rimeglass` in an ice cavern, `Wyrmbane` and `The Drowned Kings' Torc` only in a dragon's hoard) | 22 (4 boss-only) | made at noble quality, promoted to a Chronicle item; once found gone from the world (`SiteLootBook.taken`): a second site that would give it gives its alternate, or "a clean outline in the dust" |
| relic of one place | a `uniques` row with `laid_in: <preset>`: made for one dungeon laid out by hand (HANDMADE.md), first in its boss hoard, never drawn elsewhere. It opens play by `tool` (one of the three tools' hooks, with its own `tool_line`), `feeds` (a meal feeds more, `SiteLoot.meal_k`) or `quiet` (some dwellers notice later, `DelveWits.quiet_k`) | 6 | as a unique |
| set | 5 sets of 3 pieces (Barrow-Warden's Harness, Deepdelver's Kit, Tide-Priest's Vestments, Stalker's Hides, Vault-Keeper's Regalia) | 15 | worn together each piece past the first turns 4% more of the set's blow (cut, crush, pierce or all), capped at 10% (`PlayerGear.turned`); a piece already held is swapped for another of the set |
| tool | grapnel, delver's dark-lantern, gaoler's key ring | 3 | new play: the key ring opens one key lock a site with no key; the grapnel opens a one-way door from its barred side (and the shortcut behind it); the lantern tells the level's unfound hidden way on arriving at a level. Never given twice |
| lore | 12 books, each for its kinds; the text goes into the journal when found | 12 | `book_teaches`: a boss species id (barrow_wight, naga, cave_troll, lich, rat_king, magma_wyrm, hag, basilisk, frost_wyrm) for the bosses part to read; this part builds no weakness |
| chart | a chart to another site of the roster the player has not charted | 1 row | the site's mouth goes on the map (`MapKnowledge` mark "chart:<site>", the fog round it lifted) |
| keepsake | 8 things a named person of the town wants back (Harl Tenpenny's brother's whistle, Old Wendel Marsh's wife's ring, Sister Odile's beads, ...) | 8 | a promise in the save; the owner asks in talk; returning it: the thanks (30..70 cp) into the purse, a Gift deed (standing with them and the town), a journal line; sold or lost: a Betray deed and the town hears; kept past 12 days: the owner stops asking (a lesser Betray deed), the thing is yours |
| relic | 9 relics by who lived there (a saint's finger-bone, a drowned idol, a dragon's shed scale) | 9 | valuable curios, worn at the neck or sold |

### The thing with a true line (class `history`, spec ledger P24)

One a dungeon, of every kind and size: a thing that has killed, and its line is a killing of **this** world's own
generated past. `SiteHistory` (game/world/dungeons/db/site_history.gd) reads the Chronicle's event log
(`events_since`, and `why_events` for the battle a commander fell in or the raid that killed a caravan's master) up to
the moment the first player joined, takes killer, victim, year, place and number out of the log's own sentence and puts
them into the row of `loot.json` `history` for that way of dying. Nothing is made up: a sentence that names no killer
gives no thing. The best kind the world has is told: a named person first (a caravan's master slain, a commander fallen,
a man hanged), then a battle or a plundered caravan, then a town put to the torch or a realm taken.

> The Axe That Killed Juta of Selunholt. Year 12: It killed Juta of Selunholt, a master of caravans from Dunarmar, when
> the Kingdom of Norawyn plundered the wagons.

- The card shows it under its year (`ItemCard.story`); the item carries `craft_profile.db` {event, how, killer, victim,
  year, place}, and "Named in the chronicle".
- Which killing: drawn by the site (RealmRng), among those not told yet; told ones stand in the one registry
  (`SiteLootBook.taken`, `hist:<event>`), so two dungeons of one world never tell the same.
- Where it lies: `SiteLootRoller._history_find`, inside the caps: it takes the place of a relic of nobody in particular,
  else the free place farthest in, else the boss's, else that of a set piece, book or chart.
- **A world without a killing** gives the catalogue's line (`h_plain`: "A Sword That Has Killed"). A New Journey begins in
  year 2 of an `old_empire`: of seeds 1 to 10 five have no killing by then (4, 5, 7, 8, 10); three tell of a realm taken
  (1, 2, 6), one of a plundered caravan (3), one of a burned town (9), none of a named person. After 20 years all ten
  have one, four of them a named person's.
- **In the default game** (no region) it lies with what the saint kept in the Sunken Vault: `VaultJourney.pack_for` takes
  the find down with the traveller, for the vault has no Chronicle, and `come_home` marks it told.
- For another place outside the roster, one call: `SiteHistory.give(session, slot, "<id>", "<the place's name>")` (once a
  world for that id; its result has `line` for a message).

## Bounds (data/dungeons/db/loot_rules.json)

Retuned by the ten-dungeon play test (docs/cloud/db/LOOT_TEN.md, `test_db_loot_ten`): ten ordinary dungeons find a
horse's worth and never a house in town (160..604 cp of coin and market goods over 36 runs); the dragon's road never
the manor. Room coin 3..16 cp by tier, a site's rooms 9..15 cp, a boss hoard at most 70 cp, the dragon's 400..700 cp
(ceiling 800; a site with it 900). Room things, uniques and set caps as before. The town's bounty for clearing a place goes by its size:
den 50, hold 90, delve 160, deep delve 250 (`caps.bounty`, `test_db_purse`; why: LOOT_TEN.md).

## The trophy: one thing taken from the body by hand

Small foes stay as they are, and a boss's hoard goes into the pack as before. Every boss leaves one thing more, which
lies with the body until a player takes it with the interact key ("[E] Take the oath-ring of Hrodgar the Ring-Giver").
It belongs to the place: whoever takes it first has it, once, for good. It lies there after a save, a week away, or a
body that is gone. A boss who goes his way by an ending (no body) leaves none, nor one an ending buries with his hoard;
one an ending fells does. A boss slain
before this was built has none.

It is a deed to show and a thing to sell: 0.5 to 1.0 of `VALUE_CP` (55 to 110 cp), the dragon's horn 3.0 (330 cp).
Class `trophy`, no room or hoard rolls it. There is no quest and no wall to hang it on yet.

For the figures' lane (`SiteTrophy`, game/world/dungeons/db/site_trophy.gd):

| what | name |
|---|---|
| the state to read | `SiteTrophy.state(session, site_id)` -> `{state, item, name, past, level, cell, species, piece}`; `state` is `""` (none), `"open"` (on the body, or lying there) or `"taken"` (draw the body without it) |
| the cheap question | `SiteTrophy.is_open(session, site_id) -> bool` |
| where it lies in the world | `ValleySiteDungeons._stand_world(slot, state.cell)`, on level `state.level` |
| in the body's file | `trophy: {item, piece}`: `item` wins over the catalogue when it is a `trophies` id; with a `piece` our plain stand-in (`TrophyStandIn`, a small box) is not drawn |
| the point | `life.points.trophy` `{bone, at}`: read as it stands (metres from the feet, turned as he faced) for the spot on the floor; the fallen pose is not known here, so a long body's thing may lie a little off |
| item ids | barrow_king `t_oath_ring`, pillar_troll `t_troll_tusk`, roost_dragon `t_dragon_horn`; the others in `loot.json` `trophies`, by `bosses` |

On the body's record in the bestiary (`rec`), for the figure to read:

| field | when |
|---|---|
| `rec.lies_at` | set as he falls: `Transform3D`, his feet in the world, turned as he faced |
| `rec.taken` | false as he falls, true once somebody has the thing |
| `rec.alone` | false as he falls; true when the level is built again without him while the thing still lies there: he is then fielded dead (his escort is not) so that his figure shows the thing alone; he cannot be struck, locked on, woken or counted |

Fielding him alone, and `LordShow.trophy_at(spec, lies_at, alone)` for the key's point, happen only once
`res://creatures/lord_show.gd` is in the tree and the body's file has `trophy.piece` (the order of the arguments and a
`Vector3` in the world are taken from the inbox; the class was not here to try). Until then the stand-in lies there.

The file is looked up by the boss row's `body`, else by the boss pack's species. Outdoor great beasts are not covered: the rule here is for bosses of
site dungeons.

## Code

| file | what |
|---|---|
| `game/world/dungeons/db/site_loot_catalog.gd` | `SiteLootCatalog`: the rules and the active theme's catalogue; `check()` the structural lint |
| `game/world/dungeons/db/site_loot_roller.gd` | `SiteLootRoller`: the manifest (RealmRng `STREAM_CNT_LOOT` only); `violations()`; planted fault `no_caps` |
| `game/world/dungeons/db/site_loot_grant.gd` | `SiteLootGrant`: ItemLedger commands `add_site_find`, `return_keepsake` (registered with CommandOps); makes the items (`craft_profile.db`) |
| `game/world/dungeons/db/site_loot_book.gd` | `SiteLootBook`: the world's and each slot's memory inside `SiteDungeonSave` |
| `game/world/dungeons/db/site_loot.gd` | `SiteLoot`: the live hooks (grant, keepsakes and talk, tools, lantern, charts, set ward) |
| `tools/dungeon_loot/loot_lint.py` | the data gate L01-L09 (in `data_tools_ci.sh`) |

One purse: `add_site_find` adds coin to the ledger slot's `coin` and goods to `<good>|fresh|common` stacks; the
caller then runs `ValleyPurse.reconcile(slot)`, which carries the ledger's change into `ValleySurfaces` (the
authority) and mirrors it back, the same road `add_loot_hoard`'s coin takes for errands and caravan raids.

## The one registry of uniques (API for the bosses part)

`SiteLootBook.taken` (DUNG 255 `loot.taken`) is the one place that says a one-of-a-kind thing has been taken. The
bosses part's `BossEncounterSim.boss_claim_relic` mints named relics on its own; to keep a boss relic and a site
unique from ever being the same thing twice, call before minting:

- `SiteLoot.claim_unique(session, id_or_name, where) -> bool`: true when claimed now (mint it), false when it was
  taken already (do not). `id_or_name` is a catalogue unique id (`u_wyrmbane`), a catalogue unique's name
  (`"Wyrmbane"`, case ignored) or any other relic's full name (kept as `name:<lower>`).
- `SiteLoot.unique_taken(session, id_or_name) -> bool`: the same question without claiming.

A site never grants a unique whose id or name is taken (its alternate, or nothing). Note: the boss sim's relic
prefixes include "Wyrmbane", the name of this catalogue's dragon-hoard blade; claiming the full relic name only
blocks that name, so the bosses part should claim `"Wyrmbane"` too when it mints a relic of that prefix, or rename.

## Hooks in live code (one line each, function-scoped)

| file | function | what |
|---|---|---|
| `game/scenes/valley/valley_session.gd` | `record_site_dungeon_progress` | `SiteLoot.after_progress`: the grant, its result as `loot` in the command result |
| `game/scenes/valley/valley_session.gd` | `record_site_dungeon_progress` | the two actions `trophy_lay`, `trophy_take` -> `SiteTrophy.apply` |
| `game/scenes/valley/valley_site_dungeons.gd` | `prefetch` (the slain list), `field_roster`, `layout_of` | `SiteTrophy.with_alone`, `left_out`, `is_alone` |
| `game/ui/models/site_dungeon_model.gd` | the site cards | one line while a trophy still lies there |
| `game/scenes/valley/valley_causal_ripples.gd` | `on_site_dungeon_event` | 3A skipped when the result has `loot` |
| `game/scenes/valley/valley_site_dungeons.gd` | `use_point` | `SiteLoot.tool_steps`: the key ring and the grapnel; `text` in the result |
| `game/scenes/valley/living_valley.gd` | `site_dungeon_interact` | `SiteLoot.on_reward`: the toast, charts on the map; the old chest only when no DB loot answered |
| `game/scenes/valley/living_valley.gd` | `_site_level_visited` | `SiteLoot.lantern_line` toast |
| `game/scenes/dungeon/vault_journey.gd` | `pack_for`, `_on_unsealed`, `come_home` | the thing with a true line goes down with him, into the pack with the saint's things, and is marked told |
| `game/scenes/valley/valley_talk.gd` | `_decorate`, `_scene_choice` | `SiteLoot.talk_decorate`, `SiteLoot.talk_choice` |
| `game/items/player_gear.gd` | `turned` | `+ SiteLoot.ward(...)` |
| `game/crafting/item_ledger.gd` | `register_command_ops`, `submit_command` | the two commands |
| `game/world/dungeons/site/site_dungeon_save.gd` | members, `save_shared_dict`, `load_shared_dict`, `to_dict`, `from_dict`, `state_hash` | the optional `loot` rows |

## Saves

`docs/SAVES.md`: DUNG `site_dungeons` optional `loot` (255: `taken`, `boss`; per slot: `promises`, `charted`,
`rings`), written only when not empty (a save with no loot is byte-equal to the old shape: `test_db_loot_roller`
LG6); LDGR items carry `craft_profile.db`.

## Proof

- `test_db_loot_rules` 15/15: the shipped data passes for all 25 kinds; 13 planted faults each turn it red (a junk
  shower of 60 goods, 3 goods stacks a room, a boss hoard past its cap, a dragon past the ceiling, 5 boss things,
  a unique with no past, a set of one base twice, a kind with no boss hoard, a keepsake reward past the cap, a value
  outside its band, an unknown tool, a dweller's coin past the room cap, more draws than a room holds).
- `test_db_loot_roller` 15/15: 900 manifests inside every cap; determinism by seed; fault `no_caps` caught; the
  dragon's hoard the biggest and bounded; the ledger grant; uniqueness across sites; all 5 sets worn together and
  warding; a tool not twice; a keepsake promised, returned (Gift) and sold (Betray); the save round trip and the old
  shape; the key ring once a site, the grapnel, the lantern; the boss hoard once (boss_slain, then the room); the
  uniques registry API (a name claimed elsewhere is never minted by a site).
- `test_db_history` 10/10: ten seeds, ten things, ten lines, every name, year and place searched in the log's raw text;
  the same seed the same thing; eight dungeons of one world tell eight killings; saved and loaded; 600 dungeons with
  exactly one each inside the caps; a killing after a player joined is not told; planted: a made-up victim, a wrong year.
- `test_db_trophy`: every boss has one; three bosses felled on real levels, saved, a week on, taken by the key road;
  a body fielded dead and alone, with a stand-in for `LordShow`;
  planted faults: a lost taken mark (had twice), a save without the row, a point that hangs on the body, a damaged row.
- `test_db_loot_reach` 8/8 (live, region on, ~3 min): see REACH.md.
- `tools/dungeon_loot` pytest 22/22 (L01-L09 planted faults) and `loot_lint` 0 errors.

## Open

- The kinds part's 12 kinds and their faction ids: keyed already (`dwellers.by_kind`, guessed `by_faction` ids
  such as `dragon`, `fey`, `insects`, `prisoners`, `sappers`); an unknown faction falls back to the kind's builders,
  so loot works the day they land. Check the exact faction ids then (loot_lint L05 will name any unmapped one).
- The bosses part reads `craft_profile.db.book_teaches` on a book in the pack; nothing reads it yet.
- The inventory card does not yet show the db row (set name and how many worn, the tool's use, the keepsake's
  owner): a PC UI lane line; the item's history already holds the past and the name.
- A keepsake owner must be one of Belorgard's cast; owners in the region's other settlements need their people in
  a PersonStore the talk reaches.
