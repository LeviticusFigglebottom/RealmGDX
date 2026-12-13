# Audio coverage: existing dungeon audio, systemic gaps, and generation queue

`tools/audio_audit/audio_audit.py` cross-references what can happen in RealmGDX against `game/audio/sounds.json`, the on-disk `.mp3` assets in `game/audio/**`, and the prioritized Batch 1 request queue in `data/audio/sound_requests.json`.

## Why

`docs/GAPS.md` **G-26** and `GAME_PLAN.md` risk 12 flag audio variety as a known gap. The dungeon slice shipped with a cohesive underground soundscape (`game/audio/`), so the inn, cellar, and crypt feel alive—but stepping outdoors into M4 ("The Living Valley"), fighting with the 8 weapon families, casting across the 9 magic schools, or watching MatterSim fire spread across thatch currently has zero dedicated audio assets.

This audit keeps audio coverage data-driven: every weapon family, armour material, spell school, MatterSim reaction, creature body type, biome family, material surface, and UI cue is read directly from `data/**` and `spikes/m4_dungeon/surfaces/material_audio.gd` rather than maintained by hand.

## Existing inventory (`game/audio/`)

Auditing `game/audio/sounds.json` against on-disk files in `game/audio/**` (using `DungeonAudio.FOLDER` routing: `music` -> `music/`, `amb` -> `amb/`, `loop` and `sfx` -> `sfx/`):

| Kind | Folder | Entries in `sounds.json` | Files on disk | Base cues (after `_1`/`_2` folding) | Role today |
|---|---|---:|---:|---:|---|
| `music` | `game/audio/music/` | 4 | 4 | 4 | Inn, shop, dungeon, chapel themes |
| `amb` | `game/audio/amb/` | 9 | 9 | 9 | Indoor/underground room beds (`amb_hall`, `amb_tunnel`, `amb_inn`, `amb_shop`, `amb_gaol`, `amb_chapel`, `amb_crypt`, `amb_drains`, `amb_cellar`) |
| `loop` | `game/audio/sfx/` | 13 | 13 | 13 | Point loops (torch, brazier, hearth, water, flies, snore, murmurs, rat nest) |
| `sfx` | `game/audio/sfx/` | 45 | 45 | 36 | Drips, critters, doors, tavern/dice foley, `page_turn`, `splash`, 4 surface step sets (`wood`, `stone`, `dirt`, `water`), 2 landings (`stone`, `wood`) |
| **Total** | **`game/audio/`** | **71** | **71** | **62** | **58** files in `sfx/` (`45` sfx + `13` loop), `9` in `amb/`, `4` in `music/`; **0 missing, 0 orphans** |

### What existing assets cover vs what is missing

| Domain | Source | Gate | Required | Existing | + Batch 1 Requested | Combined | Uncovered |
|---|---|---|---:|---:|---:|---:|---:|
| Weapon family phases (`swing`, `hit`, `block`, `parry`) | `data/combat/families.json` (8 families) | required | 32 | 0 | 32 | 32 | 0 |
| Armour material hits (incl. `flesh` & `gear.timber`) | `data/combat/gear_materials.json` | required | 12 | 0 | 12 | 12 | 0 |
| Spell schools (`cast` & `impact`) | `data/magic/substances.json` (9 schools) | required | 18 | 0 | 18 | 18 | 0 |
| MatterSim reactions | `data/magic/interactions.json` | required | 7 | 0 | 7 | 7 | 0 |
| Creature & humanoid body types (`hurt` & `death`) | `data/monsters/bodies.json` (18 plans) + `humanoid` | required | 38 | 0 | 38 | 38 | 0 |
| Biome family ambience beds | `data/biomes/_index.json` (12 families, 37 biomes) | required | 12 | 1 | 11 | 12 | 0 |
| Short UI cue set | UI actions (`panel_open`, `panel_close`, `hover_click`, `parchment_turn`, `coin_clink`, `toast_notice`, `level_unlock`) | required | 7 | 1 | 6 | 7 | 0 |
| Material surfaces (`step`, `land`, `hit`) | `spikes/m4_dungeon/surfaces/material_audio.gd` (9 surfaces, 26 unique cues) | backlog | 26 | 7 | 4 | 11 | 15 |
| Spell forms (`touch`, `bolt`, `cone`, `wave`, `rune`, `aura`, `ward`, `summon`) | `data/magic/forms.json` | backlog | 8 | 0 | 8 | 8 | 0 |

Existing assets already cover:
- **Subterranean ambience (`1/12` biome families):** `amb_hall`, `amb_tunnel`, `amb_crypt`, and `amb_drains` cover `underdeep` (`subterranean`). All **11 surface biome families** had no outdoor ambience bed.
- **UI parchment turn (`1/7` UI cues):** `page_turn` already exists in `sounds.json`, so Batch 1 does not duplicate it.
- **Material surfaces (`7/26` cues):** `step_stone` (`_1..3`), `land_stone`, `step_wood` (`_1..3`), `land_wood`, `step_dirt` (`_1..2`), `step_water` (`_1..2`), and `splash` (used for both `SEEP.land` and `SEEP.hit`).

## Prioritized Batch 1 request queue (`data/audio/sound_requests.json`)

Batch 1 holds **75 sounds** ordered strictly **most-heard first** (`P1` -> `P2` -> `P3`), so the PC generator can run either the core 29 (`P1`), the core + M9/overland 61 (`P1 + P2`), or all 75 (`P1 + P2 + P3`):

- **By kind:** `62` `sfx`, `2` `loop`, `11` `amb`
- **By priority:** `P1 = 29` (core loop), `P2 = 32` (M9 magic, MatterSim, common monsters, M8 overland biomes), `P3 = 14` (post-M9 magic, rarer body types, catalogue biomes)
- **By category:** `combat` 16, `magic` 18, `actor` 16, `biome` 11, `matter` 7, `ui` 6, `surface` 1 *(plus 3 combat hit/block cues intentionally named to match `MaterialAudio.SURFACE_SFX` verbatim: `thud_cloth`, `clang_metal`, `impact_wood`)*

### Priority breakdown

1. **Priority 1 — Core Gameplay Loop (29 sounds):**
   - **Outdoor terrain (1):** `step_grass` (the top missing M4 Living Valley footstep; stone, wood, dirt, and water already exist).
   - **Core UI (5):** `ui_click`, `ui_panel_open`, `ui_panel_close`, `ui_coin_clink`, `ui_notice_chime` (`page_turn` already exists).
   - **Weapon family swings/releases (8):** one dedicated cue per family in `data/combat/families.json` — `wpn_swing_blade`, `wpn_swing_short`, `wpn_swing_heavy`, `wpn_swing_blunt`, `wpn_swing_polearm`, `wpn_ranged_release`, `wpn_thrown_release`, `wpn_swing_unarmed`.
   - **Armour material hits (5):** `hit_flesh` (unarmoured), `thud_cloth` (`gear.fiber`, `gear.fur` + `CLOTH.hit`), `hit_leather` (`gear.hide`, `gear.hardened_hide`), `hit_plate` (`gear.ferrous`, `gear.ferrous_fine`, `gear.alloy_soft`, `gear.noble`), `hit_bone_chitin` (`gear.bone`, `gear.chitin`).
   - **Block & parry (3):** `clang_metal` (metal weapon/buckler block + `METAL.hit`), `impact_wood` (wooden shield/haft block + `gear.timber` + `WOOD.hit`), `combat_parry` (bright steel-on-steel parry clash).
   - **Humanoid hurt & death (2):** `actor_humanoid_hurt`, `actor_humanoid_death` (covers `humanoid` and `biped_barony`).
   - **Fire MatterSim core (2):** `matter_ignite` (fuel ignition one-shot) and `matter_fire_spread` (roaring spreading fire loop).
   - **M4 valley outdoor ambience (3):** `amb_temperate`, `amb_highland`, `amb_wetland`.

2. **Priority 2 — M9 Magic, MatterSim Reactions, Core Monsters & Overland Biomes (32 sounds):**
   - **UI milestone cue (1):** `ui_level_unlock`.
   - **M9 spell schools cast & impact (14):** `heat` (Pyre), `cold` (Rime), `charge` (Tempest), `water` (Tidecraft), `earth` (Earthcraft), `rot` (Canker), and `sanctity` (Litany) — each with dedicated `spell_<id>_cast` and `spell_<id>_impact`.
   - **MatterSim reactions (5):** `matter_quench_steam`, `matter_freeze`, `matter_electric_arc`, `matter_corrode`, `matter_sanctity_ward` (`loop`).
   - **Common monster body groups (8):** `actor_beast_hurt/death` (`quadruped_canid`, `quadruped_feline`, `quadruped_heavy`, `biped_giant`), `actor_reptile_hurt/death` (`serpentine`, `reptile_low`, `dragon_winged`, `wyrm`), `actor_insect_hurt/death` (`insectoid_8`, `insectoid_6_swarm`, `swarm_cloud`), `actor_spirit_hurt/death` (`spirit`).
   - **M8 overland biome families (4):** `amb_dark`, `amb_coastal`, `amb_cold`, `amb_arid`.

3. **Priority 3 — Breadth, Post-M9 Magic & Exotic Catalogue Biomes (14 sounds):**
   - **Post-M9 / late spell schools (4):** `spell_air_cast/impact` (Galecraft), `spell_mind_cast/impact` (Glamour).
   - **Rarer monster body groups (6):** `actor_avian_hurt/death` (`avian_large`), `actor_ooze_hurt/death` (`amorphous`, `aquatic`), `actor_construct_hurt/death` (`construct`, `plant_mass`).
   - **Exotic catalogue biome families (4):** `amb_hot`, `amb_volcanic`, `amb_arcane`, `amb_tropical`.

### Deferred Batch 2 backlog (tracked as `I01`, non-blocking)

To keep Batch 1 focused around ~60–75 sounds, the following secondary assets are tracked for Batch 2:
- **15 remaining `material_audio.gd` surface cues:** `step_mud`, `impact_stone`, `step_metal`, `land_dirt`, `impact_dirt`, `land_mud`, `impact_mud`, `land_metal`, `step_glass`, `land_glass`, `clink_glass`, `step_cloth`, `land_cloth`, `land_grass`, `rustle_leaf`.
- **Combat hit specialization & variants:** dedicated `hit_mail` (chainmail rattle separate from `hit_plate`), `hit_plate_dent` (blunt gong), `combat_guard_break`, `hit_arrow_impact`, and `_2`/`_3` random variants for frequent swings/hits/steps.
- **Spell form sweeteners:** sustained `aura` pulse loop, `rune` arming/trigger chime, and `summon` materialization cue.
- **Day/night & weather ambience layers:** dedicated night beds per surface biome family (crickets/owls/howls from each biome JSON's `ambience.night`) and rain/storm beds on thatch vs stone.
- **Bark voice audio:** `MaterialAudio.voice_bark()` already synthesizes deterministic syllable pitch contours (G-26) and requires zero recorded VO.

## Prompt & schema conventions (PC generator ready)

`data/audio/sound_requests.json` mirrors `game/audio/sounds.json` so the PC audio generator (`tools/audio/gen_audio.py`, ElevenLabs) can consume `"sounds"` directly and ignore or strip the extra audit fields (`category`, `priority`, `covers`) when merging completed tracks into `game/audio/sounds.json`:

| Field | Required | Rule enforced by `audio_audit.py` |
|---|---|---|
| `name` | yes | `^[a-z][a-z0-9_]*$`, unique inside `sound_requests.json`, zero collision with `game/audio/sounds.json` |
| `kind` | yes | `sfx` (`game/audio/sfx/`), `loop` (`game/audio/sfx/`, positioned loop), `amb` (`game/audio/amb/`, area bed loop), or `music` (`game/audio/music/`) |
| `seconds` | yes | Positive and bounded by kind: `sfx` `[0.1, 10]`, `loop` `[2, 30]`, `amb` `[10, 60]`, `music` `[30, 300]` |
| `influence` | optional | Number in `(0, 1]` (used on `amb` beds, matching `sounds.json` `0.4`–`0.45`) |
| `prompt` | yes | Plain descriptive English matching `sounds.json` tone: **must** include `"no music"` for `sfx`/`loop`/`amb`; **must** include `"loopable"` or `"seamless loop"` for `amb`/`loop`; human/spirit/mind vocalizations include `"no words"` |
| `category` | yes | One of `combat`, `magic`, `matter`, `surface`, `actor`, `biome`, `ui` |
| `priority` | yes | Integer `1`, `2`, or `3`, ordered non-decreasing (`1` -> `2` -> `3`, most-heard first) |
| `covers` | yes | Non-empty list of typed coverage tags (`weapon:<fam>:<phase>`, `armour:<mat>`, `spell:<id>:<phase>`, `spell_form:<form>`, `matter:<rxn>`, `surface:<cue>`, `body:<plan>:<phase>`, `biome:<fam>`, `ui:<cue>`) |

## Running the audit tool

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/audio_audit/tests
python3 -I tools/audio_audit/audio_audit.py \
  --data data \
  --sounds game/audio/sounds.json \
  --assets game/audio \
  --requests data/audio/sound_requests.json \
  --out /tmp/audio.md \
  --json /tmp/audio.json \
  --strict
```

Python 3.11+ standard library only (`pytest` for tests). Strictly read-only on `data/**`, `game/**`, and `spikes/**` (never writes into `game/**`).

| Option | Meaning |
|---|---|
| `--data DIR` | Design data root (default `data`) |
| `--sounds PATH` | Existing `game/audio/sounds.json` |
| `--assets DIR` | Existing `game/audio` directory to verify `.mp3` files and detect orphans |
| `--requests PATH` | Request manifest (`data/audio/sound_requests.json`) to validate and union with existing coverage |
| `--surfaces PATH` | Path to `material_audio.gd` (auto-discovered relative to `--data` if omitted) |
| `--out PATH` | Write Markdown report to this path |
| `--json PATH` | Write machine-readable JSON summary and findings |
| `--strict` | Exit 1 if any error (`E01`–`E12`) is reported |

**Exit codes:** `0` clean (or non-strict report written); `1` `--strict` with at least one error; `2` missing or malformed JSON input.

### Diagnostic codes

- **Errors (fail `--strict`):** `E01` missing on-disk audio asset · `E02` duplicate sound name · `E03` collision between `sound_requests.json` and `sounds.json` · `E04` schema error · `E05` non-positive or out-of-bounds `seconds` · `E06` prompt hygiene violation (`"no music"` / `"loopable"`) · `E07` uncovered weapon family phase or armour material · `E08` uncovered spell school cast/impact · `E09` uncovered body type hurt/death · `E10` uncovered MatterSim reaction · `E11` uncovered biome family ambience or UI cue · `E12` unknown target in `covers` or non-`amb` covering a biome family.
- **Warnings (never fail):** `W01` orphan audio file on disk · `W02` requests out of priority order · `W03` request name shadows a variant base cue in `sounds.json`.
- **Info (never fail):** `I01` deferred Batch 2 `material_audio.gd` surface cue · `I02` unmapped spell form · `I03` legacy prompt hygiene summary on read-only `game/audio/sounds.json`.

## CI

Add these two gates to `tools/ci/data_tools_ci.sh` after the `save_audit` gates (do not edit `tools/ci/` in this job):

```bash
gate "audio_audit tests"                                          pytest_suite tools/audio_audit/tests
gate "audio_audit coverage (--strict)"                            $PY -I -B tools/audio_audit/audio_audit.py --data data --sounds game/audio/sounds.json --assets game/audio --requests data/audio/sound_requests.json --out "$OUT/audio.md" --json "$OUT/audio.json" --strict
```
