# REACH: the second theme (`prehistoric`) from Title to the walked world (B5 / M10)

## 00. 30 December: outside the camp, and what still belongs to the first theme (branch `claude/cloud-t-r29`)

**What was wrong.** Beyond the last tent stood the default valley's three wolves and three stags. They were real, and nothing in the camp
knew of them: the player had bare hands, a dead deer was worth nothing, no place out there had a name. A blow at a clansman was
told in the words of a town with a watch.

**What a player can do now**, all by keys, all of it data on a small generic part (`ThemeQuarry`, `ThemeLife.give_gear`, `ThemeLife.wrong`,
`"found"` in `world_sites.json`):

| | Where | What |
|---|---|---|
| Spears | the knapping stone (`forge_yard`), "Look over the points on the stone" | a long spear and three throwing-spears, lent once; another for a flint core. Made without a forge: no smith, no metal in their names |
| The hunt | the deer hollow, about (138, 92), half a minute's run south-east | the hollow is found once and remembered. Crouched he gets to 8 m; two throws bring a stag down. The key cuts it up: 90 minutes, three bundles of meat. The herd is whole again after four mornings |
| The fight | where the wolves lie up, about (118, 136) | the three wolves against the long spear: 18 to 27 blows, 15 to 36 of 100 health left (two runs); without locking on, he lost. Their teeth are Kael's: a string of amber |
| A place | the old stones at (136, 152) | found, walked round, something left in the bowl |
| A wrong | the camp | a blow: "The talk at the fire has stopped." Nira takes a gift for it. A killing: four hides laid before the lodge, she asks for no work till then, and people say so. Who keeps a place of the camp cannot be killed |

People ask and answer about all of it (where the deer stand, where the wolves sleep), and speak of it afterwards. F5 and F9 keep the dead dead.

**Two faults a player would have met, cured:**
- **A turf house caught him for good.** Its doorway was lower than he is: walking from the great fire to Nira he pushed in and no key got
  him out. A hide hangs in the doorway of every small dwelling now (`"door_hide"` of a cone or a dome).
- **Whoever followed a dead clansman was called Thirza Stroud.** `overrides/ai/town_lives.json` has the theme's names.

**What still spoke like the first theme, cured in words and data:**

| | Was | Now |
|---|---|---|
| New Journey's page | six worlds of realms and lords, their forecast, "about 40 settlements", rules on notices, toll-takers, trade | none of it is offered (`new_journey:world`, and a list of the rules that do something in the camp). The page names the setting |
| After a blow | "the cry reaches ... of the watch", warrants | the theme's `wrongs` |
| The guard's call | "Enough! In the name of the watch!" | "Enough! We do not do that here!" |
| Calls across the camp | "Gate's shut", "Are you a knight?", "A copper says that crow goes first." | 79 kinds of call in the clan's own words (`dialogue/barks.json`) |
| The key help, F1 | a map, spells, a pocket to pick, a character page | only keys that answer in the camp |
| Sound | a bell struck the hours over a camp with no belfry; the knapper rang on an anvil | no bell; stone on stone (`overrides/audio/people.json`) |
| The guests' chest of the Flagon | an oak chest with iron bands by the long hearth | not there |

**The Flagon's new hall** (its bar, pots, cask, guest book, dice, singer): not offered and not met; the camp's sweep finds no word of it.

**For the PC, bodies and pictures of the first theme that are still seen or heard there** (read from the code, not looked at):
1. The long spear and the throwing-spears are the default theme's models, with a forged head. Wanted: flint, bone and sinew.
2. People and the hero wear the default town's cloth. Ukko's basket, the mugs at the hearth and the props in hands are the town's.
3. The hero's own portrait and dress on the inventory page.
4. The lean-to in the hollow and the wolves' ring of stones reuse camp buildings. A den, bones and trodden earth would say more.
5. The river landing with its lamp post; the roads' surface; wild flowers and field plants of the farmland on the "eastern slopes".
6. The music is the score of the default people (lute, pipes, strings).
7. The hides in the doorways are new: do they read as a door by day and with the fire behind them?

**Seen, not cured:** a struck man's cry is joined to his quirk ("Mother! Not that there's a hide in it for me."), in both themes; the
rule "One life, one save" speaks of an heir, whom the camp has not; the advanced page's "What these rules will grow" still counts
settlements.

**To photograph** (seed 9, Prehistoric): the knapping stone at the start; the hollow from the lean-to at (138, 92) with the stags; a stag
down and the spear in it; the wolves at (105, 133) at dusk; the old stones; a tent's doorway by day and at 21:00.

**Proof:** `test_camp_wild_e2e`, `test_camp_wrong_e2e`, `test_camp_no_trap` (red on the old houses), and a new row in `test_camp_e2e`.

## 0. Now: a small world of its own (row 14, branch `claude/cloud-t-world2`)

Sections 1 to 6 below are the earlier parts, kept as history. Where they differ from this section, this one is true:
the default town no longer stands under the second theme, and its notice board, market stall and inn are not offered.

**The path.** Title, New Journey, Setting: Prehistoric, Begin. The player arrives in the clan's camp in the valley:
the long hearth where the default town has its inn, a great fire, eleven dwellings no two alike, the knapping floor,
the spring, trading mats, the speaking stone, a log bridge, the fish weir, and the barter ring, bone lodge, totem ring,
pit-house, drying racks, birch stand and the outcasts' fire by the path.

**The daily loop**, all on the interact key:

| | Where | What |
|---|---|---|
| Eat, sleep | the long hearth | meat into the pot; guest furs from dusk, "sit until dusk" before that; a night saves and wakes at first light |
| Talk | anyone in the camp | greeting, what they have heard you did, and questions of their own |
| Barter | the ring | whole goods for whole goods at the Chronicle's worths; no coin is reachable |
| Work, day 1 | Nira at the bone lodge | "The Bare Racks": three baskets from the weir, then **hang them for the clan or set them down before the outcasts' child** |
| Work, day 2 | Ukko, or Nira | racks full: the outcasts' fire is dead, "small tracks" lead north (bring them home, or leave them). Child fed: raise a roof, in the camp or out by the path |
| Work, day 3 | Ukko, or Nira | racks full: wolves came in by the side where the outcasts' fire used to be (**light it again, or feed them**). Child fed: the store is thin (**open the winter stones, or ask Ketu where he fished**) |
| Work, day 4 | Nira | by the night's weather. Foul: Sana's hut is down (**two hides of yours, or the covers off the racks**). Fair: deer at the ford (**send the hunters, or keep them home**) |
| Work, day 5 | Nira | by the store. Six baskets or more: **eat it or keep it**. Fewer: **who waits, hunters or old ones, or your own meat for all** |
| After | weir, birch stand, racks | a day's catch while the store is under nine, rack poles every third day; a basket hung unasked at any time; Ketu's blades at the ring |

**The store** (`quests/work.json` `store`, `mornings`) is one number, shown on Nira's and Ukko's cards ("On the racks: four
baskets"). It starts at 5, holds 14. Every morning one basket is eaten, one more after a storm or snow and in winter when
there is plenty; wolves, open racks and a feast take from it; the weir, hunters and good neighbours add to it. It
decides what day 5 asks, whether fish are still paid for, and what Ukko, Nira, Mara and Ruk say. The weir gives two baskets
a day in a storm, five once Ketu has shown his side of it.

**What people say.** Everybody has their own line about each deed and five days of their own besides (113 rows: work, one
another, the weather, the night before). Nothing is heard twice on one day, from anybody (`LineMemory`, pool `life`):
talk, answers, greetings, keepers' cards and calls across the camp share it. A line that says "yesterday" or "for a day"
waits until it is true (`hours`, `days`); `test_camp_days_e2e` reads every row for that.

**Goods are the only pay** (SPEC P68, `test_camp_pay_e2e`):

| In the default town | In the camp |
|---|---|
| wages | the clan's work is paid in hides and meat; the button says how much |
| the inn's bed | the first night is a guest's; after that a night costs the fire something you carry (peat, fish, poles, meat or flint). One night may be owed; then the furs are shut until a basket or the like settles it |
| rent | two hides buy a sleeping-place of your own by the fire; no night costs anything after |
| fines | take two baskets off Ukko's racks and they are counted in the night: nobody trades with you until you lay two hides before Nira's lodge, or hang three baskets |
| horses | **off**: there is no horse, stable or horse price in the camp |

Also off, so nothing there can name or take coin: the market stalls, the default town's inn, its watch with arrest and
fines, the assize, taxes and collectors, caravans, the counting house and the ferry, buying a house. The words for coin
are on the sweep's list whatever the theme's own files say.

"Coin words" are looked for in every text drawn over four days, on the journal, the pack, the keys' page, the pause menu
and its settings, and on New Journey's own page once the setting is chosen. That page then has no "How you want to begin"
row and no "Where you begin": the lives they offer are the default town's, with its trades and a purse. A town lists what it
has (`new_journey:experience`, `new_journey:origin` in `offers`), so the default theme's page is as it was.

**A hand on the stone** (P66, P69): by the totems stands a slab with the clan's hands, painted by the theme's own operation
`cave_paint` (its code module, `game/themes/prehistoric/prehistoric_ops.gd`). Once the first work is done the player may lay
a hand on it: the stone is painted anew with one more, it stays through save and load, and somebody brings it up. The lodge,
the pit-house and the totems are built by that module's operations too.

What was chosen shows: other racks stand, a fire is dead or a mended tent stands, one more offer is at the ring,
keepers' words change, and people bring it up in talk and call it across the camp.

**How it is data** (no theme is named in code; `theme_lint branches` = 0):

| File in `data/themes/<theme>/` | Read by | Says |
|---|---|---|
| `structures/town.json` | `ThemeTown` | what stands at each site of the start town (a type, `absent`, `keep`), ground, and three lists of what the town **has**: `offers`, `keys`, `systems`. A list, not a blocklist: whatever the default town gains later stays out by itself |
| `structures/ops.json`, `theme.json` types | `ThemeOpRegistry` | the buildings, as data steps (new: cone, dome, gable, lean, arch, scatter, flame) |
| `structures/world_sites.json` | `ThemeSites` | the places with a use, their keepers, words, `when` |
| `quests/work.json` | `ThemeLife` | arrival, goals, works with ends, the store and the mornings, mentions, people's own days, questions |
| `words/ui.json`, `words/town.json`, `dialogue/` | `UiStrings`, `ThemeData.word`, `TextGrammar` | whole sentences |
| `words/terms.json` | `ThemeWording` | **names and single nouns only**, laid over drawn text |
| `overrides/ai/*.json` | `DataPacks` theme layer | who lives here, their hours and places |

A theme without `structures/town.json` (the default one, always) gets the town exactly as before.

**The sweep and the honest debt.** `test_camp_e2e` reads every text as it is drawn through two days, the pages, the
Title and a Continue (193 different texts), and fails on any of 367 words and names taken from the default theme's own
data (people, places, building types, coin, months, peoples, gods, feasts); a planted line is caught. It also reads all
lines the camp's people may greet, part or mutter with, drawn that day or not.

25 different texts passed through the overlay in that run (`ThemeWording.overlaid`). It counts what a control asked for,
also on pages that were not open: the calendar drawer is not drawn here. No whole sentence is replaced; what was put
right in them is a name or a noun:
- 14 for a **month** (clock, save rows, feast days): `calendar_season_hud.gd`, the pause menu and the save list print
  the default theme's month table. Owed: read `chronicle/calendar.json` of the active theme there, and the overlay goes.
- 7 for a **place** ("Belorgard", "West River Bend & Watermill"): the home town's name is in the Chronicle's record.
- 2 for the **hero's name**, which New Journey picked from the default pools.
- 1 for "Purse" on the pack line of the HUD.
- 1 for the town's name in a developer's line that players do not see.

**New Journey** offers a setting only when it has a world of its own: `ThemeRegistry.has_world` asks for
`structures/town.json` (the default theme always counts). The others stay registered, so a save made in one still loads.
With one setting left the row is not shown.

**A mod changes it.** `tools/mod_lint/examples/shore_traders`: see `docs/MODDING.md` section 10 and `REACH_MODS.md`.

**Owed, for the full second world after the slice:**
- Its look: sky, light, seasons, the terrain's own palette, and people's clothes and faces (the default town's rigs).
- The Chronicle's own names (rulers, realms, towns; C++ `chronicle/theme/theme.cpp`). They are kept away from the
  player here: the rumour, chronicle, ledger and codex pages are not offered.
- New Journey's first page (presets, rules, the forecast) speaks in the default theme's words before Begin, but of no coin.
- The country beyond the camp is off (`country: false`): no roads out, no other settlement, no dungeon.
- (Until 30 December only wolves were a danger, and only to the racks: see section 00.) After the fifth day the clan's work repeats; the store goes on.
- The other half of each day's choices is proved by the rules (`test_camp_days_e2e` W8), not walked by keys.
- The river landing by the weir is still the default town's jetty, with its lamp post.
- On a fresh start of the game the Title's Continue line names a camp save by the record ("Belorgard", "Ciderfall"):
  no setting is chosen yet when it is drawn.
- Everything here is headless, but for one software render (llvmpipe, compatibility renderer / NOT GPU-verified): the
  camp stands as laid out and nothing of the default town is in view. Grass and flowers came out flat blue and red
  there, over the default valley's own plants: to be looked at on a GPU.

**New Journey under a setting with a town of its own** has no "How you want to begin" and no "Where you begin": both rows are
drawn only when the setting's `offers` name them, so "Rule a Realm" cannot be chosen, and one chosen before is set aside
when the setting changes. There is no other switch to lead from above on this tree (`test_camp_days_e2e` W0).

**For the PC to photograph** (seed 9, Quick Begin with Prehistoric):
0. The fire by the path (-43, 28) at 21:00 after "light it again"; the winter stones (-52, 2) at 10:00; Nira's card with
   "On the racks".
1. The arrival card and the first view of the camp, dusk.
2. From the great fire at 10:00, one turn round: the eleven dwellings, the long hearth. Do they read as one place?
3. Inside view of the long hearth from (-22, -20) at 21:00: its fire, the guest furs.
4. The barter ring (-26, 30), its card open. The bone lodge (-44, 14) and totem ring (-41, -22), 10:00 and 22:00.
5. The racks (24, -20) bare, then after hanging three baskets; the same spot, same hour.
6. The outcasts' fire (-43, 28) at 22:00; the next morning, dead.
7. The fish weir (-66, 36) and the log bridge, from the bank: does the water meet them?
8. The tent in the north (-14, -66), and Ketu's mended tent (-16, 39) after they come home.
9. The Stone of Hands (about (-30, -31), 10:00) before and after the hand is laid on it: do the hands read as hands?
10. With the mod on: the shell shelter (14, 18), 10:00, and Suri's card.

---

# Earlier parts (history)

Cloud lead T, part `theme`, branch `claude/cloud-t-theme`, audited at `c416fbbc` (`claude/trial-stage3`).
Headless Linux; anything rendered is llvmpipe / NOT GPU-verified. Earlier ranked audit (lane c-theme):
`docs/prod/theme/AUDIT.md`; machine counts: `docs/prod/theme/FINDINGS.md`. This file is the player's path.

## 1. The path today (before this part)

| Step | What the player does | State at `c416fbbc` |
|---|---|---|
| Title | New Journey | reachable |
| New Journey, "Your realm" page | "Setting" row of buttons (`ThemeSelectButton_<id>`) | **reachable**: Fantasy, Prehistoric, Steampunk buttons. `MainMenu.select_theme` switches `ThemeRegistry`, `SchemaConfig.theme_id`, the wizard skin |
| Begin | `launch_new_world()` -> `start_world` signal -> `RealmLauncher.start_world_scene` | **reachable**: `theme_id` rides the session config into `LivingValley.configure` -> `ValleySession.boot` -> `set_theme_id` -> `GameSession.theme_id` -> `ThemeData.set_active` (probe: menu -> valley gives `ThemeData.active_id() == "prehistoric"`, 48 s boot on 4 shared cores) |
| The walked world | walk, talk, trade, board | **fantasy in all but the UI skin.** `data/themes/prehistoric/` did not exist, so every `ThemeData` read fell back to `data/themes/fantasy/`: the notice board showed "The Empty Sacks of ..." (fantasy `quests/text_kinds.json`), the chronicle tags and months, settlement service words, hamlet roles were fantasy |
| Barter | - | **headless only**: `BarterPriceEngine` (`game/themes/barter_price_engine.gd`) quotes and executes slot trades in `test_m10_second_theme_gate.gd` / `test_m10_prehistoric_session_e2e.gd`; no person, place or prompt in the world offers it |
| Own buildings | - | **headless / capture only**: `ThemePlannerCore.build_structure_in_volume` builds the lodge, pit-dwelling and totem ring into a stand-alone `VoxelVolume` (`game/themes/tools/capture_m10_prehistoric.gd`); nothing places them in the valley |
| Own operation | - | **headless only**: `prehistoric_ops.gd` registers GDScript builder ops into a `ThemeOpRegistry` the world never creates. GAME_PLAN 4.12 names the prehistoric ops `hide_tent`, `post_ring`, `cave_paint`: none exists |
| Own quests / words | - | **fixtures only**: `game/themes/tests/fixtures/prehistoric/` (chronicle tags + calendar, quest prose/names/contracts/branches, services, hamlet roles, furnish archetypes) is served only when a test calls `ThemeData.set_pack_root` |
| Save / load | save, Continue | **reachable**: `theme_id` is in the RLMSAVE header and TRVL; reload restores it (`test_m10_prehistoric_session_e2e.gd`) |

## 2. Where core assumed fantasy (found on the path)

Theme-name branches (`if theme == ...`), the B5 hard gate:
- `game/scenes/menu/main_menu.gd` `_build_theme_ui_for_pack`: `if pid == "fantasy"` (skin choice).
- `game/scenes/menu/main_menu.gd` `_theme_tagline_for_pack`: `match id: "fantasy" / "prehistoric" / "steampunk"` (taglines in code).
- `game/scenes/launcher.gd` save routing: `saved_theme == "fantasy"` (TRVL fallback).
- theme_lint counted 2 branches at its audit; both in `game/scenes` (report-only scope, so never gated).

Hardcoded theme ids and theme packs (not branches, but the second theme cannot appear without editing them):
- `PrehistoricThemePack.register_into(reg)` called by name in `main_menu.gd` (`build_default_theme_registry`),
  `game/ui/world_hud_orchestrator.gd` (`_ensure_theme_registry`) and `game/ui/models/theme_choice_model.gd`
  (`build_registry`); the steampunk pack by a literal `res://themes/steampunk/...` path in all three.
- `main_menu.gd registered_theme_ids()`: a literal order `["fantasy", "prehistoric", "steampunk"]`.
- `"fantasy"` default literals: `main_menu.gd`, `launcher.gd` (4), `schema_config.gd` (2), `valley_session.gd` (2),
  `living_valley.gd`, `world_hud_orchestrator.gd` (4), `realm_travel_signpost.gd` (2), `realm_collectors.gd`,
  `realm_watch.gd`, `text_grammar.gd`, `post_m14_session.gd`, `bubble_ai_director.gd`, and a `"theme_id": "fantasy"`
  label in the export dict of ~60 showcase sims (`game/{world,crafting,livelihoods,travel,people,politics,combat,...}/*_sim.gd`).

Hardcoded fantasy data paths still read in the walked world (owed; most are PC-lane files):
- `game/ui/hud/calendar_season_hud.gd:509,528` (`themes/fantasy/cultures/...`; PC lane `game/ui/`).
- `game/scenes/valley/journey_start.gd:174` (`themes/fantasy/cultures/%s.json`).
- `game/world/dungeons/site/site_dungeon_story.gd:17-19`, `site_dungeon_entrance.gd:18`, `site_dungeon_planner.gd:14`.
- `game/themes/fantasy/fantasy_adapter.gd` (the default theme's own adapter; fine).

Folder-granular theme reads (a theme that ships one file of a folder loses the rest):
- `game/quests/quest_data.gd` and `game/quests/m5_quest_catalog.gd` resolve the whole `quests/` folder, so a
  theme with only `quests/director_prose.json` would have had no `text_kinds.json`.
- `game/dialogue/text_grammar.gd`: one shared grammar for `themes/<DataPacks.active_theme()>/dialogue`, built once
  per process; it does not follow `ThemeData.set_active` (two theme ids: `ThemeData` vs `DataPacks`).
- `game/ui/ui_skin.gd` `ThemeData.dir_path("ui")` (folder fallback; fine for a theme with no `ui/`).

Fantasy content in the walked valley (hand-authored, PC lanes; not data a theme can replace today):
- `game/scenes/valley/valley_landscape_builder.gd` `SITE_RECORDS`/`SITE_NAMES`/landmarks: the Sunken Flagon tavern,
  smithy, granary, watchtower, barrow, mill, by literal id (AUDIT finding 4/7).
- `game/scenes/valley/valley_deeds_presenter.gd`: board, granary, stall and arrest cards' words ("The Notice Board",
  "coppers", "Lift something", "Steel against the watch").
- `game/scenes/valley/living_valley.gd interact_prompt`: "Enter the Sunken Flagon", "The tithe granary".
- Residents' names: Chronicle's compiled theme stand-in `chronicle/theme/theme.cpp` (C++; AUDIT finding 5).
- The voxel palette of the valley itself (`voxel_palette.gd` and builders; AUDIT finding 3).

## 3. The path after this part (branch `claude/cloud-t-theme`)

| Step | What the player does | Now |
|---|---|---|
| New Journey, "Your realm" | press **Prehistoric** in the Setting row | the row is built from `ThemeRegistry.build_default()`: the default pack, every `data/themes/<id>/theme.json`, every `res://themes/<id>/<id>_pack.gd`; tooltip = the pack's `description` |
| Begin | | the valley boots under the theme (session, GameSession, ThemeData agree) |
| The walked world | walk west of the green (about 26-66 m west, 14-40 m south of the village centre) | **four theme places stand there**: Barter Ring (`barter_ring`, built by the data op `post_ring`), Mammoth-Bone Lodge, Winter Pit-Dwelling, Totem Hearth-Ring: the theme's own building types from `theme.json`, built by `ThemePlannerCore` + the theme's ops, on clear level ground off roads and water, with trimesh collision |
| Barter | walk to the ring, `[E] Barter with Ama Two-Rivers` | the card lists what you carry (a newcomer's pack from `economy/exchange.json`) and three trades at today's worth (the live Chronicle's relative prices, `BarterPriceEngine`); a button trades goods for goods: no currency, purse and Chronicle untouched |
| Its quest | at the lodge, `[E] Ask Hunt-Mother Nira what the clan needs` | the card offers the clan's work (the board's open Chronicle quest, worded by the theme's `quests/text_kinds.json`: "Before First Frost at Halorias", "... Sledges"); its button puts it in the journal |
| Its words | board, journal, chronicle | quest titles, offers, objectives, nouns (`quests/nouns.json`), chronicle tag labels and months, service cards, hamlet roles: the theme's |
| Its operation | - | `post_ring` is declared in `data/themes/prehistoric/structures/ops.json` and run by `ThemeOpRegistry.register_data_ops` (no script), when the ring is built |
| Save / load | quick save, Continue | theme id and the goods carried (PLYR subsystem `theme_sites`) come back |

Generic pieces added to core (no theme named; `theme_lint branches` = 0):
- `ThemeRegistry.build_default()`, `data_theme_ids()`, `ordered_ids()`: one discovery for menu, HUD, theme-choice model.
- `ThemeData.over_default()` / `merge_over()`: a theme document marked `"layer": "over_default"` names only what it
  changes; `QuestData` and `M5QuestCatalog` read theme quest files per file.
- `ThemeOpRegistry.register_data_ops()` / `register_pack_data_ops()`: builder ops as data steps (box, clear, disc,
  ring, posts, line, light, anchor); a pack names its file in `structures.data_ops`.
- `ThemeSites` + `ThemeSitesLedger` (`game/world/theme_sites/`): the active theme's `structures/world_sites.json` in
  the walked world; uses `exchange` (barter by `economy/exchange.json`), `work` (quest board hook), `look`.
- `ShippedCache.data_key()` hashes only the default theme's folder (a second theme reaches the key via
  `DataPacks.content_key()`), so adding a theme keeps the default journey's shipped caches.
- The three theme branches are gone (pack `description`, named skin from the pack's `ui_skin.id`,
  `ThemeData.DEFAULT_ID`); default-id literals in menu/launcher/HUD/session use `ThemeData.DEFAULT_ID`.

## 3b. Second pass (lead T's list)

| Lead item | What the player meets now | Generic core piece (no theme named) |
|---|---|---|
| Barter across the valley | the market stall's "Trade for a measure of food" button pays in goods (the first good in `pays_with` that covers the price, at base worths); selling at the market is paid in the theme's numeraire good (smoked meat); the coin purse does not move | `ValleySurfaces.exchange` (null = the old coin rules) bound by `ValleySession._bind_theme_exchange()` from `economy/exchange.json` mode `barter`; `ThemeSitesLedger.can_pay / settle_buy / settle_sell / worth_cp`; `ValleySurfaces.can_pay`; the region-on settlement stalls go through the same canonical buy/sell |
| People | the valley's 18-strong cast carries the theme's names ("Mara Hearth-Keeper", "Chief Torak of the Red Ochre"), its places too ("the long hearth", "the drying racks"); hamlet kin are named by the theme's name rules | `ValleyPeople.themed_cast()` over `people/names.json` `cast`; `HamletPeople._rules()` takes the theme's `names` rules when shipped |
| Words | greetings and barks are the theme's (`dialogue/greeting.json`, `barks.json`), every symbol it does not word is the default's; the town's board, granary and stall cards and prompts read "The Speaking Stone", "The Drying Racks", "Trade at the trading ground" | `TextGrammar.shared()` follows `ThemeData` and layers the theme's dialogue folder over the default's (symbol by symbol, lexicon merged); `ThemeData.word(key, fallback)` over `words/town.json` |
| Hardcoded paths | holiday banners, the journey-start culture and the site dungeons' text/species/kinds/entrances follow the active theme (default theme's copy when it ships none) | `ThemeData.load_json` in `calendar_season_hud.gd`, `journey_start.gd`, `site_dungeon_{entrance,planner,story}.gd` (their caches follow the theme) |

**Resident names from the Chronicle (C++): written up, skipped.** The Chronicle's own notables, rulers, settlements
and realms are named inside `chronicle/theme/theme.cpp` (compiled stand-in) and baked into the Chronicle's event
lines (`"DEATH %s (%s) dies aged ..."`) and person records before GDScript sees them. A GDScript rename layer would
have to rewrite every event line, quest giver, rumour and board text the Chronicle feeds, keyed by person id, and
would drift from saves and the state hash. The clean fix is a data-driven name grammar read by `chronicle/theme`
(C++), which needs the toolchain rebuild and PC DLLs. So: the valley cast and hamlet kin (GDScript) carry the
theme's names; Chronicle notables ("Gisla of Caelunholt") and settlement names ("Halorias", "Belorgard") do not.

## 4. Still not reachable for a second theme (owed, with owner)

- The hand-authored valley town is still there under every theme: Sunken Flagon, smithy, granary, watchtower,
  barrow, mill (`valley_landscape_builder.gd` SITE_RECORDS, valley_world; PC lanes / settlement planner). The
  theme's places stand beside it; a theme cannot yet replace or hide the default town (AUDIT finding 4/7).
- Fantasy words on the valley's cards and prompts that do not yet read `ThemeData.word` (arrest card, "coppers" in
  some toasts, the Flagon interior, the orientation quest "The Road In" (`OrientationLine`)); the board, granary,
  stall cards and the town prompts now do (pass 2).
- The good a shortage quest names comes from the Chronicle's core good id ("grain"), not the theme's goods.
- Chronicle notables' and settlements' names: Chronicle's compiled stand-in (`chronicle/theme/theme.cpp`, C++; 3b).
- Dialogue: only greetings and a few barks are worded by the theme (layered); the rest of the grammar is the
  default's until the theme writes it.
- Valley voxel palette (code ramps), sky/biome look: unchanged (AUDIT finding 3).
- The `"theme_id": "fantasy"` export labels of ~60 showcase sims (labels only, not branches).
- Under a barter theme the market (buy/sell) is barter, but the inn's rent, fines, wages, horse prices, the
  realm's collector and the Flagon still use coin (they do not go through the market's canonical buy/sell).

## 5. What the PC must photograph (llvmpipe here; NOT GPU-verified)

Start: Title -> New Journey -> "Your realm" page -> press **Prehistoric** in the Setting row -> preset Old Empire,
seed 9 -> Begin (Quick Begin is fine). The journey opens at dusk (start hour of the journey); take the day shots
after one sleep or with the dev clock at 10:00.

1. **New Journey, Setting row** with Prehistoric pressed (and its tooltip hovered): the theme choice.
2. **Barter Ring**, day 10:00, from about 12 m south-east of it, looking north-west (village centre (0,0) -> ring
   near (-26, 30) in world x,z): posts, bone caps, hide awnings, ochre stone. Check it sits on the ground (no float,
   no sink) and clear of the road.
3. **Mammoth-Bone Lodge** near (-44, 14) and **Winter Pit-Dwelling** near (-40, 40), day 10:00, each from its door
   side; walk in to check the collision (trimesh) lets you enter and does not trap you.
4. **Totem Hearth-Ring**: near (-60, 30) or the first clear ground outward (it moved to about (-66, 24) on seed 9);
   one shot at day 10:00 and one at night 22:00 (hearth light colour from the theme's ember shade).
5. **The barter card**: stand at the ring, the prompt "[E] Barter with Ama Two-Rivers" visible; press E; the card
   with "You carry" and the three trades; press the first; the toast and the updated card.
6b. **The market stall card** (village market square near the stalls, a keeper at the stall, day): "Trade for a
   measure of food", pressed; the toast "You trade 0.2 knapped flint cores for a measure of food."; the HUD purse
   unchanged.
6c. **Talk to Mara Hearth-Keeper** (the long hearth / Flagon, evening): her name and a greeting from the theme.
6. **The lodge card and the journal**: "[E] Ask Hunt-Mother Nira what the clan needs", the card with the clan's
   work, pressed; then the journal showing "Before First Frost at ..." (theme words).
7. **The notice board** in the village: the prompt "[E] Read the speaking stone", the card "The Speaking Stone",
   titles in the theme's words.
8. A **wide shot** from the green looking west at dusk, all four places with the default town at the edge: the
   look the second theme has today (judge whether it reads as one place).

## 6. Tests and gates (this part)

- `game/themes/tests/test_b5_second_theme_journey.gd` (new, CI): 24 checks J1-J11 (pass 2 adds the market under
  barter, the theme's people and words) from New Journey by the menu's
  Setting button, Begin, the interact key and card buttons.
- `game/themes/tests/test_theme_data_layers_ops.gd` (new, CI): over_default layers, QuestData per file, data ops
  with planted bad steps, discovery.
- `tools/theme_lint/theme_lint.py branches` (T03, new, data_tools_ci): no theme branch and no non-default theme
  named, in any scope; planted faults in `tools/theme_lint/tests/test_theme_lint.py`.
- `test_m10_prehistoric_session_e2e` and `test_m10_second_theme_gate` now read the data theme (registered in CI).
