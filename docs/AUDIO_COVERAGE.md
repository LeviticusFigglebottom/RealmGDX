# Audio coverage audit report (audio_audit 1.0)

**Status: PASS** — 0 errors, 0 warnings, 17 info.

## Asset inventory

- Existing `sounds.json`: **146** entries (137 base cues after `_1`/`_2` variant folding): music 4, amb 20, loop 15, sfx 107
- On-disk audio files (`--assets`): **146** (missing: 0, orphan: 0)
- Requested `sound_requests.json`: **0** sounds — ; by priority: P1=0, P2=0, P3=0
- Requested by category: 

## Sources cross-referenced

- Combat: 8 weapon families (`combat/families.json`), 49 weapon/ammo rows (`combat/weapons.json`), 12 armour/flesh hit targets (`combat/gear_materials.json` + flesh), 4 hit zones
- Magic: 9 spell schools (`magic/substances.json`), 8 forms (`magic/forms.json`), 42 MatterSim interactions (`magic/interactions.json`)
- Monsters: 19 body types (`monsters/bodies.json` + humanoid)
- Biomes: 12 biome families across 37 biomes (`biomes/_index.json`)
- Surfaces: 26 unique cues across 9 surfaces (`spikes/m4_dungeon/surfaces/material_audio.gd`)

## Coverage summary

| Domain | Gate | Required | Existing | + Requested | Combined | Uncovered |
|---|---|---:|---:|---:|---:|---:|
| Weapon family phases (swing/hit/block/parry) | required | 32 | 32 | 0 | 32 | 0 |
| Armour material hits (incl. flesh & timber) | required | 12 | 12 | 0 | 12 | 0 |
| Spell schools (cast & impact) | required | 18 | 18 | 0 | 18 | 0 |
| MatterSim reactions | required | 7 | 7 | 0 | 7 | 0 |
| Creature & humanoid body types (hurt/death) | required | 38 | 38 | 0 | 38 | 0 |
| Biome family ambience beds | required | 12 | 12 | 0 | 12 | 0 |
| Short UI cue set | required | 7 | 7 | 0 | 7 | 0 |
| Material surfaces (`material_audio.gd`) | backlog | 26 | 11 | 0 | 11 | 15 |
| Spell forms (`magic/forms.json`) | backlog | 8 | 8 | 0 | 8 | 0 |

## Weapon family coverage

| Family | swing | hit | block | parry |
|---|---|---|---|---|
| `blade` | `wpn_swing_blade` | `hit_flesh`, `thud_cloth` (+3) | `clang_metal` | `combat_parry` |
| `short` | `wpn_swing_short` | `hit_flesh`, `thud_cloth` (+3) | `clang_metal` | `combat_parry` |
| `heavy` | `wpn_swing_heavy` | `hit_flesh`, `thud_cloth` (+3) | `clang_metal`, `impact_wood` | `combat_parry` |
| `blunt` | `wpn_swing_blunt` | `hit_flesh`, `thud_cloth` (+3) | `clang_metal`, `impact_wood` | `combat_parry` |
| `polearm` | `wpn_swing_polearm` | `hit_flesh`, `thud_cloth` (+3) | `clang_metal`, `impact_wood` | `combat_parry` |
| `ranged` | `wpn_ranged_release` | `hit_flesh`, `thud_cloth` (+3) | `impact_wood` | `combat_parry` |
| `thrown` | `wpn_thrown_release` | `hit_flesh`, `thud_cloth` (+3) | `impact_wood` | `combat_parry` |
| `unarmed` | `wpn_swing_unarmed` | `hit_flesh`, `thud_cloth` (+3) | `impact_wood` | `combat_parry` |

## Spell school coverage

| School | Rollout | cast | impact |
|---|---|---|---|
| `heat` (`school.heat`) | M9 | `spell_heat_cast` | `spell_heat_impact` |
| `cold` (`school.cold`) | M9 | `spell_cold_cast` | `spell_cold_impact` |
| `charge` (`school.charge`) | M9 | `spell_charge_cast` | `spell_charge_impact` |
| `water` (`school.water`) | M9 | `spell_water_cast` | `spell_water_impact` |
| `earth` (`school.earth`) | M9 | `spell_earth_cast` | `spell_earth_impact` |
| `air` (`school.air`) | post_M9 | `spell_air_cast` | `spell_air_impact` |
| `rot` (`school.rot`) | M9 | `spell_rot_cast` | `spell_rot_impact` |
| `sanctity` (`school.sanctity`) | M9 | `spell_sanctity_cast` | `spell_sanctity_impact` |
| `mind` (`school.mind`) | last | `spell_mind_cast` | `spell_mind_impact` |

## Armour material hit coverage

| Armour material | Existing | Requested |
|---|---|---|
| `flesh` | `hit_flesh` | — |
| `gear.fiber` | `thud_cloth` | — |
| `gear.hide` | `hit_leather` | — |
| `gear.hardened_hide` | `hit_leather` | — |
| `gear.fur` | `thud_cloth` | — |
| `gear.timber` | `impact_wood` | — |
| `gear.bone` | `hit_bone_chitin` | — |
| `gear.chitin` | `hit_bone_chitin` | — |
| `gear.ferrous` | `hit_plate` | — |
| `gear.ferrous_fine` | `hit_plate` | — |
| `gear.alloy_soft` | `hit_plate` | — |
| `gear.noble` | `hit_plate` | — |

## MatterSim reaction coverage

| Reaction | Existing | Requested |
|---|---|---|
| `ignition` | `matter_ignite` | — |
| `fire_spread` | `matter_fire_spread` | — |
| `quench_steam` | `matter_quench_steam` | — |
| `freeze` | `matter_freeze` | — |
| `electric_arc` | `matter_electric_arc` | — |
| `corrosion` | `matter_corrode` | — |
| `sanctity_ward` | `matter_sanctity_ward` | — |

## Creature & humanoid body type coverage

| Body type | Archetypes | hurt | death |
|---|---:|---|---|
| `humanoid` | 0 | `actor_humanoid_hurt` | `actor_humanoid_death` |
| `quadruped_canid` | 1 | `actor_beast_hurt` | `actor_beast_death` |
| `quadruped_heavy` | 1 | `actor_beast_hurt` | `actor_beast_death` |
| `quadruped_feline` | 1 | `actor_beast_hurt` | `actor_beast_death` |
| `biped_barony` | 12 | `actor_humanoid_hurt` | `actor_humanoid_death` |
| `biped_giant` | 1 | `actor_beast_hurt` | `actor_beast_death` |
| `serpentine` | 1 | `actor_reptile_hurt` | `actor_reptile_death` |
| `reptile_low` | 2 | `actor_reptile_hurt` | `actor_reptile_death` |
| `insectoid_8` | 1 | `actor_insect_hurt` | `actor_insect_death` |
| `insectoid_6_swarm` | 1 | `actor_insect_hurt` | `actor_insect_death` |
| `avian_large` | 1 | `actor_avian_hurt` | `actor_avian_death` |
| `dragon_winged` | 2 | `actor_reptile_hurt` | `actor_reptile_death` |
| `wyrm` | 1 | `actor_reptile_hurt` | `actor_reptile_death` |
| `amorphous` | 1 | `actor_ooze_hurt` | `actor_ooze_death` |
| `spirit` | 5 | `actor_spirit_hurt` | `actor_spirit_death` |
| `plant_mass` | 2 | `actor_construct_hurt` | `actor_construct_death` |
| `construct` | 2 | `actor_construct_hurt` | `actor_construct_death` |
| `aquatic` | 2 | `actor_ooze_hurt` | `actor_ooze_death` |
| `swarm_cloud` | 2 | `actor_insect_hurt` | `actor_insect_death` |

## UI cue coverage

| UI cue | Existing | Requested |
|---|---|---|
| `panel_open` | `ui_panel_open` | — |
| `panel_close` | `ui_panel_close` | — |
| `hover_click` | `ui_click` | — |
| `parchment_turn` | `page_turn` | — |
| `coin_clink` | `ui_coin_clink` | — |
| `toast_notice` | `ui_notice_chime` | — |
| `level_unlock` | `ui_level_unlock` | — |

## Biome family ambience coverage

| Family | Layer | Biomes | Existing `amb` | Requested `amb` |
|---|---|---:|---|---|
| `arcane` | surface | 3 | `amb_arcane` | — |
| `arid` | surface | 3 | `amb_arid` | — |
| `coastal` | surface | 3 | `amb_coastal` | — |
| `cold` | surface | 3 | `amb_cold` | — |
| `dark` | surface | 4 | `amb_dark` | — |
| `highland` | surface | 4 | `amb_highland` | — |
| `hot` | surface | 3 | `amb_hot` | — |
| `subterranean` | underground | 1 | `amb_hall`, `amb_tunnel`, `amb_crypt`, `amb_drains` | — |
| `temperate` | surface | 6 | `amb_temperate` | — |
| `tropical` | surface | 2 | `amb_tropical` | — |
| `volcanic` | surface | 2 | `amb_volcanic` | — |
| `wetland` | surface | 3 | `amb_wetland` | — |

## Material surface cue coverage (`material_audio.gd`)

| Surface | step | land | hit |
|---|---|---|---|
| `STONE` | `step_stone` (existing) | `land_stone` (existing) | `impact_stone` (MISSING) |
| `WOOD` | `step_wood` (existing) | `land_wood` (existing) | `impact_wood` (existing) |
| `SOIL` | `step_dirt` (existing) | `land_dirt` (MISSING) | `impact_dirt` (MISSING) |
| `MUD` | `step_mud` (MISSING) | `land_mud` (MISSING) | `impact_mud` (MISSING) |
| `METAL` | `step_metal` (MISSING) | `land_metal` (MISSING) | `clang_metal` (existing) |
| `GLASS` | `step_glass` (MISSING) | `land_glass` (MISSING) | `clink_glass` (MISSING) |
| `CLOTH` | `step_cloth` (MISSING) | `land_cloth` (MISSING) | `thud_cloth` (existing) |
| `GRASS` | `step_grass` (existing) | `land_grass` (MISSING) | `rustle_leaf` (MISSING) |
| `SEEP` | `step_water` (existing) | `splash` (existing) | `splash` (existing) |

## Errors (0)

- none

## Warnings (0)

- none

## Info (17)

- `I03` `sounds.json:no_music`: 58 legacy non-music entries in sounds.json omit 'no music' (read-only baseline)
- `I03` `sounds.json:loopable`: 9 legacy looping entries in sounds.json omit 'loopable' (read-only baseline)
- `I01` `surface:impact_stone`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_dirt`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:impact_dirt`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:step_mud`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_mud`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:impact_mud`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:step_metal`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_metal`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:step_glass`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_glass`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:clink_glass`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:step_cloth`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_cloth`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:land_grass`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json
- `I01` `surface:rustle_leaf`: deferred material_audio.gd surface cue: not in sounds.json or Batch 1 sound_requests.json

