# Reach: data packs, from the mods folder to the walked world (cloud T, part `modkit`, Milestone B8)

The bar is the lane's: a pack counts only where a player meets it, starting from Title, New Journey, into the world.
This page traces that path, says what was reachable, panel-only or missing before this part, what was closed, and
what is still missing. The worked example is `tools/mod_lint/examples/heathland_kit` (data only, no code); the proof
is `game/tests/modkit/test_modkit_pack_e2e.gd` (33 checks, from the Mod Manager model through New Journey).

## 1. The player's path

| Step | What the player does | What answers | State |
|---|---|---|---|
| 1 | Puts the pack folder in the mods folder: `user://mods/<id>/` (or the folder `REALM_MODS_DIR` names) | `DataPacks` discovers folders; nothing loads until enabled | reachable (file system; no in-game installer) |
| 2 | Title, the **Mods** link | `MainMenu.open_mod_manager`: the Realm Ledger with its mods page alone, over `SettingsModsSaveModel` | reachable (Stage 3 C5) |
| 3 | Reads the list: each pack valid or not, staged, loaded, its errors; clashes between packs | `mod_pack_cards`, `mod_conflict_cards` | reachable |
| 4 | Turns the pack on; the list is kept | `set_pack_enabled`, `write_enabled_manifest` write `enabled.json` (host only; a guest cannot) | reachable |
| 5 | Restarts the game | packs are read once at start (`DataPacks._ensure`); the page says a restart is needed | reachable (restart is the rule, by design) |
| 6 | New Journey: the realm's rules (advanced tier) | `WorldSetupModel` / `M6SchemaConfig`; `biomes.enabled` and `biomes.weights` accept a pack's biome ids | **was missing, closed here** (see 3.1) |
| 7 | Into the world | `ValleySession.boot`; registries read through `DataRoot.load_json` (layered) | reachable; per kind below |

## 2. The six kinds: before this part

| Kind | Registry reads the pack row? | Reached the walked world? |
|---|---|---|
| Biome | yes: `BiomeLoader`, `RegionPlanInputs.load_biomes`, `SettlementPlanner.biome_settlement`, the spawn picker | **no**. Default valley (region off): the four hamlets and two zones are fixed in `ValleyMap.HAMLET_SLOTS` / `EXTRA_ZONES`. Region on (`REALM_REGION=1`): the planner could place it, but New Journey refused the id in `biomes.enabled` twice: `GameSession._load_schema_for_validation` listed only shipped biome files, and the Chronicle (C++ `Knobs`) checks the shipped `biomes/_index.json`. |
| Culture | yes: `cultures/_index.json`, `cultures/<id>.json`, the theme's words | partly: the settlement picker's origin list and the opening's holiday (`JourneyStart.core_holidays`) read it; a Chronicle settlement never has it (see 4). |
| Building | yes: `StructureRegistry.load_catalog` lists a pack type | **no**: a type no native builder owns had `builder_for` = "" (cannot plan or build) and the settlement planner used the type id as the grown model, so nothing could raise it. |
| Quest | yes for templates and kinds (`QuestData`, `M5QuestCatalog`) | **no**: quests are the Chronicle's situations made playable; kinds are append-only and tied to code (`quest_kinds_m4`, `situation_kinds`). No row a pack can write puts a new quest on the board. |
| Item | yes: `monsters/loot.json` items and hoards (`CraftingData`) | **no**: nothing a player does rolls a hoard a pack adds (the valley's hoards are named in code: bandit, raid). |
| Spell | yes: `magic/spells.json` (`MagicData`, `M9SpellComposer.catalogue_spells`) | **panel only**: the World Codex lists catalogue spells; the player's spell key cycles the three fixed `ValleySpellCaster.SPELLS`. |

## 3. Closed here (generic core changes, no theme branch)

1. **Pack biomes in New Journey.** `GameSession` lists biome files through `DataPacks.files_at`, so a pack's biome is
   a valid `biomes.enabled` / `biomes.weights` id. `DataPacks.chronicle_value` keeps, for the Chronicle only, the ids
   the shipped index has (an emptied set is `all`); the full value still drives the region plan. Applied in
   `GameSession.create_world`, `JourneyKnobs.chronicle_sets` and `M6SchemaConfig._to_chronicle_json_value`.
   No C++ change, no rebuild.
2. **Building types with no code.** A type row may name `"model"`: an existing type a native builder owns.
   `StructureRegistry.model_of` / `builder_for` / `plan_for` / `lot_size_for` raise the pack type as its model
   (the plan keeps `registry_type_id` = the pack id), and `SettlementPlanner` grows the model for a pack type in a
   trade's work list (one line; for every shipped type `model_of` is the type itself).
3. **Errands: quests a pack writes.** `data/quests/errands.json` ships empty; a pack adds rows (its own words, a goal:
   a market good brought to the board, a reward: money, a loot hoard, a spell). `ValleyErrands` posts them on
   Belorgard's notice board (`ValleyQuestBoard.notices`), takes one into the journal (`accept`) and hands it in
   (`turn_in`; the board card offers "Hand in" when the goods are in the pack). The journal entry is the state, so
   there is no new save field.
4. **Items reach the inventory**: an errand's reward `hoard` is rolled into the player's ItemLedger
   (`add_loot_hoard`, the ledger's own seeded stream).
5. **Spells become castable**: `ValleySpellCaster.spells_of(slot)` is the three spells plus every catalogue spell the
   slot learned from a finished errand; the spell key's cycle selects it (toast "<name> is ready.") and a cast goes
   through `MagicSystem`'s validation like the others.

## 4. After this part

| Kind | Default valley (region off) | Region on (`REALM_REGION=1`) | Proof (test_modkit_pack_e2e) |
|---|---|---|---|
| Biome | registry, spawn picker; **not on the ground** (fixed hamlets) | New Journey's `biomes.enabled` plans the country's hamlets on it (the hub keeps Belorgard's own ground) | M2, M3 |
| Culture | origin list, opening holiday | hamlets of its home biome that the Chronicle does not name take it (`SettlementPlanner.culture_of`) | M4 |
| Building | **not placed** (fixed structure lists) | placed in the outlying settlements of a trade that lists it, raised as its model | M5 |
| Quest | on Belorgard's notice board, journal, hand-in | same | M6 |
| Item | in the inventory from the errand's reward | same | M7 |
| Spell | learned from the errand, selected with the spell key, cast | same | M8 |

M1 proves the Mod Manager turns the pack on and the restart loads it; M9 that turning it off removes all six.

## 5. Still missing (honest list)

- **Region off was the default** when this was written. Since then every new journey has the country (`RegionSwitch.NEW_JOURNEYS`),
  so a pack's land, buildings, people, deep places and beasts are in the walked world with no switch (section 10).
- **Cultures named by the Chronicle** and **errand goals of more kinds**: closed since, section 9.
- **No in-game installer**: the player copies the folder into the mods folder by hand (the Mods page opens it).
- **Rendering**: llvmpipe / NOT GPU-verified. Nothing here was seen on a GPU.

## 6. What the PC must photograph

1. Title, **Mods**: the heathland kit listed as valid, turned on, "restart" note (1080p and 2560x1080).
2. Restart, New Journey, Advanced rules, Biomes: `biomes.enabled` = Ember Heath (region on: `REALM_REGION=1`).
3. In the valley, Belorgard's notice board card: "Take on: Peat for the hearth (n days)"; after buying 2 timber at
   the market stall, "Hand in: Peat for the hearth"; the toast with the done line.
4. Inventory after the hand-in: the Heath Charm row.
5. Press the spell cycle key until "Peat Spark is ready."; cast at a cottage wall (fire tracer colour, scorch).
6. Region on: ride to an outlying heath hamlet: the heath palette (heather purple, peat brown, gorse yellow) and a
   peat shed (the barn model) among its work buildings.

## 7. A mod that changes the second theme's world (row 14)

`tools/mod_lint/examples/shore_traders`, data only (`"themes"` keeps it to that theme). Turned on by the player as
players do it: Title, **Mods**, **Turn on**, **Keep these for next start**, and a new start of the game. By keys this was
broken: Enter on a button of the Mods page moved the focus to the title behind it and the press was lost. `PadNav` now
leaves the focus alone while a page drawn over its own holds it.

What it adds: the shell shelter in the camp at about (14, 18), Suri who lives there and her words, a piece of work with
two ends, a good told anew (strings of shells), an offer at the barter ring, two things people say about what you did
with the shells, and a question to ask others about her. `game/themes/tests/test_camp_mod_e2e.gd` turns it on by keys and meets each of
them in play; turned off, nothing of it is left. In that test the new start is a drop of every data cache, not a new process.

## 8. A world, a story and a kind of dungeon from a mod (V173, V177, V176)

All three are in the worked example, `tools/mod_lint/examples/heathland_kit`; how to write one is `docs/MODDING.md` 8.7 to 8.9.

| | Where the player meets it | Before | Now | Proof |
|---|---|---|---|---|
| Preset (`config/presets/burnt_moors.json`) | New Journey, a seventh card after the game's six | `config/` was closed to packs | a pack may add a file there, never change one of the six; a broken one is not offered and the page says which, whose and why | `test_pack_preset_e2e`, `test_pack_preset_off_e2e` |
| Story line (`stories/lines/last_dry_peat.json`) | asked for at the Flagon, then map pins, cards and the journal | only the game's folder was read | packs' lines are read, checked as the game's are (two stages and one ending are enough), a broken one is left out with words in the log | `test_pack_story_play` |
| Dungeon kind (`peat_cutting`) | a mouth in the wide country, its prompt, its banner | no code change was needed | same | `test_pack_dungeon_e2e` (region on: `REALM_REGION=1`) |

**When the mod is off again.** A journey begun in a mod's world keeps the whole preset in its save (`TRVL` `pack_preset`),
opens by those rules, says "... comes from the mod ..., which is off. This journey keeps its rules and goes on.", and saves
and opens again without it. With the mod on it follows the mod, also when the mod has changed. A mod's story sleeps: nobody
waits, it holds none of the three places, the journal says why; with the mod on it goes on at the same meeting. A dungeon of
a mod's kind is planned anew from what is there, so with the mod off that place becomes one of the game's kinds. One somebody had been in kept its plan in the save and stayed a place of a
kind nobody knew; closed in section 10.

**Not done:** the Mods page does not list a story that was left out (the log does). A preset for another setting only is not
offered while the page is first drawn under the default setting; choosing the setting draws it anew.

**To photograph:** New Journey with the seventh card (1080p and 2560x1080), and the same page with a broken preset's line;
the peat cutting's mouth and first room with `REALM_REGION=1`, seed 1 (slot 2, the abandoned mine at about (-600, -670), "The Quiet Diggings").

## 8. What a maker and a player are told (branch `claude/cloud-t-world2`)

| | Where | Proof |
|---|---|---|
| Where the mods folder lies, and a button that opens it | the Mods page's first card: the path as this system writes it, **Open the mods folder** (mouse, keys, pad; without a screen it only names the folder). The guide gives the Windows and Linux paths | `test_pack_refs` R4 |
| **Turn on** by Enter | the Mods page | `test_camp_mod_e2e` K1 |
| Which rows need the wide country, and that every new journey has it (until `NEW_JOURNEYS` was set: that no setting turned it on) | the guide, section 8; `mod_lint` "Good to know"; the pack's card (rule: `wide_country` in `data/packs/registries.json`) | `test_pack_refs` R4, `test_refs.py` |
| A row that names a good, item, hoard or spell that is not there is refused | the game (`game/core/packs/data_pack_refs.gd`) and `mod_lint` (`packlib/refs.py`), by one rule (`refs` in `registries.json`) | `test_pack_refs` R1, `test_refs.py`, planted in both |
| An errand that pays less than its goods cost at the base price | a warning of `mod_lint`; the kit's errand pays 120 | `test_refs.py`; prices held equal by `test_pack_refs` R2 |
| A pack that could not be used, or not whole | one line on the title, over the corner links | `test_pack_refs` R3 |

Stories (`stories/lines`) name no goods today; the second setting's works, places and offers do, and are checked.

## 9. A mod's people and land in the world, errands of four kinds (branch `claude/cloud-t-packs2`; V174, V175, L-248, L-254, L-458)

### One table of culture numbers (`game/core/culture_registry.gd`)

The Chronicle knows a culture by a number. Seven places turned it into a name, in two different orders and with three
different ways out for a number or an id they did not know:

| Place | Before | Now |
|---|---|---|
| `HamletPlanAdapter.culture_id`, `CottageGrammar._culture_id` | a list in the code (index order); an unknown id was hearthfolk, in silence | `CultureRegistry.builders_of` |
| `SettlementPlanner.facts_from` | the same list, for v2 worlds too, whose numbers are sorted by text: a v2 town was built as another people's | `id_of` |
| `HeraldryGenerator.culture_id_from_index` (some 35 callers) | sorted by text, for classic worlds too | `id_of` |
| `M4BiomeData.resolve_culture_id` | no map: a number was the land's usual people | `id_of` |
| `M6SpawnPicker._culture_meta_for` | the index with packs' rows, wrapped round | `id_of` |
| `CultureDress.resolve_id(int)` | a place in the sorted people list | left: its numbers are draws, not the Chronicle's; an unknown id is said in the log |

The order is the core's: v2 = the ids sorted by text (SIM_CONTRACT 14.3); classic = the rows of the index, as the walked
towns had it. Packs' peoples come after, sorted by id; in a classic world they take the last of its `culture.count` seats.
What changes without a mod: arms and house records in a classic world follow the people who live there (they named another),
and with the country on a v2 world's towns are the people the Chronicle settled there. The Chronicle and the shipped caches do not change.

### How the Chronicle is told, without a change in `chronicle/`

The C++ core reads data beside the schema it is handed. For a v2 world with mods' peoples or lands
`CultureRegistry.told` writes such a folder in the user's directory: the game's files, the mods' rows after them (their ids
tagged so that they sort last), and the schema with `culture.enabled` starting from them. That rule is marked `staged`
there, so its value stays out of the save's rule table, which the core checks against a compiled list. The save keeps the record
(`TRVL` `pack_peoples`) and the folder is made anew from it. **No DLL is to be rebuilt.**

### Proof

| | What | Where |
|---|---|---|
| V174 | the table and every reader; the Chronicle founds towns of the Heathkin (v2 and classic); saved, mod off, opened, lived on, saved, opened; a later mod adds nobody | `test_pack_people_table` |
| V174, V175 | New Journey by its buttons with the country on: into a town of theirs, then onto the Ember Heath: ground, plants, name | `test_pack_country_e2e` |
| L-248 | the four kinds of errand from the board, by key and card, over a quick save and load | `test_pack_errands_e2e` |
| refused | a kind there is not, a townsman, place or den nobody has, a people or a land without its file | the three above, `tools/mod_lint/tests/test_refs.py` |

### Not done

- `l10n/` and the rules' defaults stay closed, with the reasons and what to use instead in `docs/MODDING.md` 8.10. The third
  thing in L-458, the dungeon's own cache key, needs nothing: that cache lives in memory (`SiteLive._cache`) and packs change only at a start.
- Laws, dishes and the crime tables of a mod's people: those houses' models know a fixed list of ids (`CcData.CULTURE_IDS`,
  `CulinaryBrewingSim.REGIONAL_TRADITIONS`) and take another people's for the rest.
- Barns, halls and wells on a mod's land are of the common materials: `M4BiomeData` knows the materials of a fixed list of lands
  and builds as on the meadow elsewhere, on most of the game's own lands too. The houses follow the land's and the people's files.
- With the mod off, the people of such a town are named by the plain rules when their faces are made anew; the town's name stays.

### To photograph (`REALM_REGION=1`)

Seed 5, `world.generator` v2, `culture.enabled` heathkin alone, `biomes.weights` ember_heath 6: Ithomund at (-540, 260), a grain
town of the Heathkin on the heath itself (61 buildings); Uliamund at (140, -560) and Asharmere at (340, 560); the open heath
round the point `test_pack_country_e2e` prints. By day, for the heather and the gorse.

## 10. A mod's whole stay (branch `claude/cloud-t-mod30`)

The example mod brings a kind of beast too, and one test walks its whole stay: met in a new world, saved, taken out, lived without, put
back. `docs/MODDING.md`, "From a copy to a world and back", is the same walk for a maker; 8.11 is the beast.

| | Before | Now |
|---|---|---|
| A kind of beast | `WildMonsters` read a land's `monsters[]`, `species.json` and `creatures/<id>.json` through the layers already; nobody had tried | the smoulderback, data only: own way of living, numbers, lair, body (`extends`), hoard and words. No theme or mod is named in core |
| A pack's row in a land of the game's | `monsters` had no key, so a pack replaced the whole list | merged by `species` |
| A beast that names a way of living, lair, item or kind there is not | loaded, and never met | refused with words (`refs`), by game and `mod_lint`; one without a body or a home is a warning of `mod_lint` |
| The kit's realm, The Burnt Moors | rules only: its own land and people were not asked for | v2 history, `biomes.weights`, `culture.weights`: whoever picks the card meets the mod |
| Opened without the mod | told only of a mod's preset, people or land | the save names every mod it was played with and what each brought (`TRVL` `packs_played`, `PackRoll`) |
| An errand of the mod, the mod off | the journal went on asking for it, and no board would take it | it says that it waits; with the mod on it has its own words again |
| A dungeon of the mod's kind that had been entered, the mod off | its plan was laid from the save: a kind without words, light or moods | today's plan stands there; the save keeps the other for when the mod is on again. A save made down there opens at the entrance of the place that stands there now |
| A mod's realm that asks for the mod's own people (`culture.enabled`) | the Chronicle was told the list without them, and settled the game's | the folder it is handed names them (`PackPresets.whole_doc`) |
| The looks of a mod's land, the mod off | none, so the start town's | those of the neighbour the kept row names (`CultureRegistry.kept_land`) |

Proof: `test_pack_whole_e2e` (four starts of the game), `test_refs.py`, `test_heathland_kit.py`, `test_pack_refs`.

**Limits.** The smoulderback's body is the great boar's, `extends`: smaller, peat-black, ash or turf, with glowing bristles and no bones or
clips of its own; its blows set nothing alight, for no beast's do in the open. No errand can ask for one kind of beast (`clear` takes the
valley's two dens). A lair he emptied is lived in again once the journey is opened anew: `WildMonsters.cleared` is not saved, for the
game's own lairs too. The land of a mod that is off keeps its shape and its place on the map; only its looks, names and beasts go.

**To photograph** (New Journey, The Burnt Moors, seed 3; no switch): by day, at (-39, 300) looking south to the smoulder bed at (-39, 324), and
one of them close by, for the coals in its crest, by day and at dusk; the mouth of The Black Cutting of Quenuven at (-409, -620) and its
first room; then the mod off and Continue: the notice with its three lines (does it fit at 1080p and 2560x1080?) and the same ground in the
meadow's colours.
