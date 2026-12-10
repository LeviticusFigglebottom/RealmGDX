# REALM: Monster ecology (`MONSTERS.md`)

*Status: v1 draft, 2026-12-10. Owns GAME_PLAN §4.10 ("Enemies and monster ecology, a gap"). Data: `data/monsters/` (core-facing, tags and roles) and `data/themes/fantasy/monsters/` (names, rumours, cultures). Tables marked (generated) are produced from the data; the JSON is canonical.*

---

## 1. What this is for

Monsters in REALM are not stat blocks that wait in rooms. They are **populations that live in the same world as the people**: they breed in lairs, hunt game and sheep, raid when they are hungry, move when forests are cut or towns burn, feed on battlefields and plague pits, and rise from ground the living have cursed. The player meets them up close (Bubble tier), but their numbers, hunger and history are World-tier facts that show up as prices, rumours, palisades and burned dens.

How the pillars apply:

- **P1 Physics → deed → world.** Every monster has at least one *hook* into MatterSim (fire, cold, charge, water, rot, sanctity, mind, shove, corrosion, brittleness), so the environment kills as often as the blade. Monster acts that matter (a drake lighting a roof, a giant's boulder through a house) become Deeds with a culprit. Killing, robbing or sparing monsters are Deeds as well.

- **P2 Problems, not a quest board.** Lairs grow and raid without the player, and every raid, rising or haunting seeds a Situation (`threat`, `missing_person`, `shortage`, `feud`, `heresy`, `lost_item`, `caravan_missing`, `debt`, `fire`). Each has a visible remediation that NPCs attempt (bounties, palisades, burial parties, consecration, boar hunts).

- **P3 Every number is visible.** Lair growth has 5 visible stages. Raids leave torn fences and price rises. Hunger shows as wolves in daylight; migration shows as tracks crossing roads and rumours. Every species has a list of **tells** that warn the player before contact.

- **P4 Nobody is the same within reach.** Individuals are jittered and marked. Lairs at stage 3 or above promote a notable monster (a Person row with a monster body token) that has a name and an epithet earned from a real Event. Ghosts and revenants wear the `NpcLook` of the real dead person they were.

- **P6 Theme is data.** Core code sees archetype and species *tokens*, families, tags, substances and weapon families. Names, rumours and cultures live in the theme pack.

- **P7 Configurable.** Every random choice names its stream and knob (§12).

**Tone (owner decision 3).** Each species has `tone {whimsy, dread}`. Spawn weights multiply species tone by the biome's tone and by `content.whimsy` / `content.dark_places`, so the meadow gets hedge goblins and hearth drakes while the necropolis gets risen hosts. The spectrum runs from pixies and hearth drakes (whimsy 0.95–1.0) to plague lords and wendigos (dread 1.0). Following STYLE_RULES C2/C3, every dark monster keeps one warm or human detail (the goblin priest's sermon, the deserters' unsent letters, the ghost who only wants justice), and every whimsical one keeps one sinister note (the pixies curse you if you use iron; the hearth drake is an arsonist when wronged).

---

## 2. Files

```
data/monsters/_index.json        file list, counts, proposed lint
data/monsters/palette.json       89 monster palette groups (kit 'monsters'), ramps light->dark
data/monsters/materials.json     27 MatterSim materials (hide, scale, web, slime, ectoplasm, ember core...)
data/monsters/bodies.json        18 voxel body plans + scale rules + humanoid proportions
data/monsters/behaviours.json    33 behaviours (Bubble state machines + World Party orders)
data/monsters/archetypes.json    39 archetypes
data/monsters/species.json       106 species (9 new, not yet in any biome table)
data/monsters/lairs.json         83 lair kinds in 11 classes, stage dressing, clear outcomes
data/monsters/loot.json          121 items, 45 hoards, loot rules
data/monsters/ecology.json       growth, packs as Parties, raids, migration, competition, worldgen, encounters
data/monsters/sim_responses.json 79 responses to the simulation
data/themes/fantasy/monsters/species.json  names, plurals, group nouns, blurbs, rumour templates
data/themes/fantasy/monsters/items.json    loot names + instance grammar ("{owner}'s ring")
data/themes/fantasy/monsters/lairs.json    lair names + naming grammar
data/monsters/tribes.json                  core tribe facts: faction kind, species, culture_ref or recruit_bias, layout
data/themes/fantasy/monsters/tribes.json   tribe nouns: names, kit prose, dress, barks
data/themes/fantasy/monsters/names.json    notable monster names + epithets earned from events
```

**Relationship to the biome registry.** `data/biomes/*.json monsters[]` rows stay canonical for where a species lives (`weight`, `lair`, `night_only`). `species.json` copies them into `habitat`, `lairs` and `night_only`, and a lint (proposed in `_index.json`) keeps the two equal. All 97 species named by biomes are defined here, and all 75 biome lair tokens are declared in `lairs.json`.

---

## 3. The model in one page

```
species ──► archetype ──► body plan (bodies.json)  ── voxels via CharacterKit / CritterModels ops
   │            │      └─► behaviours (behaviours.json) ── Bubble FSM + World Party order
   │            └─► stats, temperament [8 traits], weak/resist, world {strength, growth_r, raid, migrate}
   ├─► hooks (MatterSim / physics)        ├─► tells (P3 warnings)       ├─► loot (loot.json)
   └─► lairs ──► lairs.json (class, capacity, stage dressing, hoard, on_cleared)
World tier:  Lair Site (population, threat) ──P8 growth──► stage ──► Party(MonsterPack) ──P4──► Hunt / Raid / Travel / Flee
             sim_responses: Events + settlement/province state ──► spawn / grow / migrate / wake / curse ──► Situations
```

**Monsters use the people code wherever possible:**

- Temperament is the same 8-trait vector in the same order (`[bold, kind, honest, greedy, pious, ambitious, loyal, hot]`). Notable monsters are Person rows with a monster body token, so they make decisions, hold grudges (Relationship rows) and remember the player (Info rows) with no special code.

- Intelligent monsters (goblins, centaurs, cults, outlaws) are Factions (`MonsterTribe`, `BanditCompany`, `Cult`) with core facts in `data/monsters/tribes.json` (goblins use the real culture `data/cultures/goblin_warren.json`; outlaws and cults recruit locals who keep their birth culture; centaurs ride on `steppe_riders` customs) and nouns in the theme `tribes.json`. They trade, ally, hire out and fall apart like anyone else.

- Humanoid monsters fight with the shared Action FSM and stances (GAME_PLAN §4.6). Bold leans Press and Timid leans Guard, read from temperament.

---

## 4. Archetypes (generated)

| Archetype | Body | Size | Tier | Social / group | Diet | Activity | Core behaviours | Species |
|---|---|---|---|---|---|---|---|---|
| `pack_hunter` | quadruped_canid | medium | 1 | pack [3, 8] | carnivore | crepuscular | den_life, hunt_pack, patrol_territory, raid_settlement | `wolf`, `carrion_hound` |
| `lone_stalker` | quadruped_feline | large | 2 | solitary [1, 3] | carnivore | crepuscular | stalk_ambush, patrol_territory, den_life, raid_settlement | `lion` |
| `great_beast` | quadruped_heavy | large | 2 | solitary [1, 2] | omnivore | diurnal | den_life, forage, guard_lair, hibernate | `dire_boar`, `cave_bear`, `yeti` |
| `water_ambusher` | reptile_low | large | 2 | solitary [1, 4] | carnivore | any | water_ambush, den_life, guard_lair | `crocodile`, `swamp_croc`, `giant_serpent` |
| `deep_lurker` | aquatic | huge | 3 | solitary [1, 1] | carnivore | any | water_ambush, guard_lair | `pike_monster`, `sea_serpent`, `kraken_spawn` |
| `burrower` | serpentine | huge | 3 | solitary [1, 2] | carnivore | any | burrow_strike, forage | `sand_wyrm` |
| `hive` | insectoid_6_swarm | small | 2 | colony [20, 200] | omnivore | diurnal | nest_brood, swarm, guard_lair, forage | `giant_termite`, `wasp_queen` |
| `swarm` | swarm_cloud | tiny | 1 | swarm [12, 60] | scavenger | crepuscular | swarm, scavenge_dead, den_life, flee_fire | `bat_swarm`, `crow_murder`, `gloom_moth` |
| `web_weaver` | insectoid_8 | large | 2 | group [1, 6] | carnivore | nocturnal | web_trap, den_life, nest_brood, guard_lair | `giant_spider`, `ettercap` |
| `sky_raptor` | avian_large | large | 2 | pair [1, 4] | carnivore | diurnal | swoop_carry, guard_lair, nest_brood, raid_settlement | `griffin`, `harpy`, `roc`, `thunderbird` |
| `shapeshifter` | biped_barony | large | 3 | solitary [1, 3] | carnivore | nocturnal | stalk_ambush, hunt_pack, raid_settlement | `were_jaguar`, `werewolf` |
| `vermin_horde` | swarm_cloud | small | 1 | swarm [10, 80] | omnivore | nocturnal | swarm, forage, raid_settlement, flee_fire | `giant_rat`, `rat_king` |
| `bloodsucker` | aquatic | small | 1 | group [3, 12] | blood | any | water_ambush | `giant_leech` |
| `goblinkin` | biped_barony | medium | 1 | tribe [4, 40] | omnivore | nocturnal | tribal_life, steal_trinkets, raid_settlement, den_life | `hedge_goblin`, `goblin_tribe` |
| `troll` | biped_barony | huge | 3 | solitary [1, 3] | omnivore | nocturnal | toll_keeper, guard_lair, sun_stone, raid_settlement | `hill_troll`, `cave_troll` |
| `giant` | biped_giant | colossal | 4 | solitary [1, 2] | omnivore | diurnal | guard_lair, raid_settlement, forage, bargain | `stone_giant`, `frost_giant`, `chalk_giant` |
| `wyvern` | dragon_winged | huge | 3 | solitary [1, 2] | carnivore | diurnal | swoop_carry, guard_lair, raid_settlement, nest_brood | `canyon_wyvern` |
| `drake` | dragon_winged | huge | 4 | solitary [1, 1] | carnivore | diurnal | guard_lair, raid_settlement, nest_brood, bargain | `salamander_drake`, `river_drake`, `prism_drake`, `hearth_drake` |
| `great_wyrm` | wyrm | colossal | 5 | solitary [1, 1] | carnivore | any | guard_lair, burrow_strike, bargain | `frost_wyrm`, `magma_wyrm` |
| `restless_dead` | biped_barony | large | 1 | horde [3, 20] | flesh | nocturnal | rise_at_night, forage, raid_settlement, scavenge_dead | `skeleton`, `skeleton_host`, `ghoul`, `ash_ghoul`, `bog_body`, `drowned_dead`, `mummy`, `mammoth_revenant` |
| `barrow_lord` | biped_barony | large | 3 | warband [1, 8] | none | nocturnal | guard_lair, rise_at_night, formation_fight, haunt_site | `barrow_wight`, `draugr`, `ice_wight`, `kurgan_guardian`, `revenant_soldier` |
| `arch_undead` | biped_barony | large | 5 | solitary [1, 1] | souls | nocturnal | guard_lair, possess_or_charm, curse, bargain | `lich`, `plague_lord`, `bone_dragon` |
| `dread_hound` | spirit | medium | 2 | pack [1, 5] | fear | nocturnal | hunt_pack, haunt_site, possess_or_charm | `black_dog`, `moor_hound`, `hyena_spirit`, `blight_hound` |
| `hunger_spirit` | spirit | huge | 4 | solitary [1, 1] | flesh | nocturnal | stalk_ambush, possess_or_charm, lure_victim | `wendigo` |
| `haunting` | spirit | large | 2 | solitary [1, 3] | none | nocturnal | haunt_site, possess_or_charm | `restless_ghost`, `echo_spirit`, `shard_wraith` |
| `lure_light` | spirit | tiny | 1 | group [1, 7] | none | nocturnal | lure_victim | `will_o_wisp`, `arcane_wisp` |
| `water_fey` | biped_barony | large | 3 | solitary [1, 3] | flesh | any | lure_victim, bargain, guard_lair, possess_or_charm | `nixie`, `kelpie`, `marsh_kelpie`, `naga`, `siren` |
| `trickster_fey` | biped_barony | small | 1 | group [1, 12] | none | any | steal_trinkets, lure_victim, bargain, flee_iron | `pixie_swarm`, `redcap`, `huldra` |
| `wild_guardian` | plant_mass | huge | 3 | solitary [1, 6] | light | any | guard_lair, bargain, curse, patrol_territory | `flood_spirit`, `leshy`, `green_man`, `woodwose`, `myconid` |
| `hag` | biped_barony | large | 3 | solitary [1, 3] | flesh | nocturnal | curse, bargain, lure_victim, guard_lair | `hag`, `bog_hag` |
| `elemental` | spirit | large | 3 | solitary [1, 3] | element | any | elemental_drift, drawn_to_fire, guard_lair | `djinn`, `fire_elemental`, `wind_elemental` |
| `construct` | construct | large | 2 | solitary [1, 4] | none | any | guard_lair, mimic_object | `crystal_golem`, `obsidian_golem`, `scarecrow_thing` |
| `ooze` | amorphous | large | 2 | solitary [1, 4] | omnivore | any | forage, water_ambush, mimic_object | `ooze`, `rot_hulk` |
| `plant_horror` | plant_mass | large | 2 | group [1, 6] | light | any | guard_lair, call_allies, web_trap | `vine_horror`, `shrieker` |
| `outlaw_band` | biped_barony | large | 1 | band [4, 30] | omnivore | any | tribal_life, raid_settlement, den_life | `bandit`, `deserters`, `grave_robbers`, `raiders`, `pirates`, `smugglers`, `wreckers` |
| `cult` | biped_barony | large | 2 | band [5, 40] | omnivore | nocturnal | tribal_life, curse, raid_settlement | `serpent_cult`, `bone_cult` |
| `horse_folk` | biped_barony | large | 2 | tribe [4, 20] | grazer | diurnal | tribal_life, hunt_pack, raid_settlement, bargain | `centaur_band` |
| `gaze_beast` | reptile_low | large | 3 | solitary [1, 2] | minerals | diurnal | guard_lair, stalk_ambush | `basilisk` |
| `mimic` | construct | medium | 1 | solitary [1, 1] | flesh | any | mimic_object, guard_lair | `mimic` |

Stats are relative to an average adult person (health 100, damage 20 per hit, walk 1.4 m/s). `weak`/`resist` multiply incoming damage per substance (`heat cold charge water earth rot sanctity mind`) or **physical damage type** (`cut pierce crush`, the types COMBAT's damage formula uses; each weapon family's `damage_mix` in data/combat/families.json splits a hit between them, so a mace (blunt, crush 1.0) and a maul wreck skeletons while a bearded axe (heavy, cut 0.85) does not); 0 means immune. Reconciled 2026-12-10: keys were weapon families, which broke when COMBAT split `blunt` out of `heavy`. Special weakness tags are `bane_iron`, `bane_metal`, `reflected_gaze` and `salt`.

---

## 5. Species catalogue (generated)

Sorted from whimsy to dread. *Tier* runs 1 (a village nuisance) to 5 (a problem for a whole region). **NEW** marks species that no biome table has yet; §13 lists the rows to add.

| Species | Name (theme) | Archetype | Family | Tier | Whimsy / dread | Signature hook | Lairs |
|---|---|---|---|---|---|---|---|
| `pixie_swarm` | Pixie | trickster_fey | fey | 1 | 1.00 / 0.10 | harmless unless iron is used on them | fairy_ring |
| `hearth_drake` **NEW** | Hearth Drake | drake | dragon | 1 | 0.95 / 0.10 | warms a house it likes (buildings it lives in never get damp) | chimney |
| `hedge_goblin` | Hedge Goblin | goblinkin | goblinoid | 1 | 0.90 / 0.10 | torches thatch when cornered: a goblin chase can start a town fire (P1) | warren |
| `woodwose` | Woodwose | wild_guardian | fey | 2 | 0.80 / 0.20 | flees iron; pacified by gifts | giant_tree |
| `myconid` | Myconid | wild_guardian | fey | 3 | 0.80 / 0.30 | spores calm or enrage everyone nearby (fungal_forest spore_visions) | mushroom_hollow |
| `arcane_wisp` | Arcane Wisp | lure_light | spirit | 1 | 0.70 / 0.30 | drains Will (mana) when near | gravity_well |
| `chalk_giant` | Chalk Giant | giant | giant | 4 | 0.70 / 0.30 | the hill figure walks if not scoured for 7 years (chalk_downs hill_figures) | chalk_figure |
| `djinn` | Djinn | elemental | spirit | 4 | 0.70 / 0.30 | grants a wish worded exactly as you said it | mirage_pool |
| `griffin` | Griffin | sky_raptor | beast | 3 | 0.60 / 0.20 | carries off livestock | eyrie |
| `mimic` **NEW** | Mimic | mimic | aberration | 1 | 0.70 / 0.30 | dungeon_kit chest verbatim | dungeon_room |
| `wasp_queen` | Blossom Wasp | hive | beast | 2 | 0.60 / 0.20 | Flame scatters the swarm | hive |
| `centaur_band` | Centaur | horse_folk | humanoid | 2 | 0.60 / 0.30 | fire arrows set the steppe alight (grass_fire_fronts) | nomad_camp |
| `crystal_golem` | Crystal Golem | construct | construct | 2 | 0.60 / 0.30 | conducts Storm: arcs chain between golems and spires | geode_grotto |
| `giant_termite` | Giant Termite | hive | beast | 2 | 0.50 / 0.20 | Flame bursts the mound (its galleries are fuel) | termite_cathedral |
| `prism_drake` | Prism Drake | drake | dragon | 4 | 0.60 / 0.30 | light-beam breath focused through its crystal throat: ignites at range | resonance_spire |
| `smugglers` | Smuggler | outlaw_band | humanoid | 1 | 0.60 / 0.30 | faction party at night | smugglers_cove |
| `wind_elemental` | Wind Elemental | elemental | elemental | 3 | 0.60 / 0.30 | gusts shove off isles (low_gravity makes it worse) | isle_top |
| `yeti` | Yeti | great_beast | beast | 3 | 0.60 / 0.30 | frost breath freezes water: puddles, the river, soaked cloaks | ice_cave |
| `gloom_moth` **NEW** | Gloom Moth | swarm | beast | 1 | 0.70 / 0.40 | drawn to lamps and torches | moth_roost |
| `huldra` | Huldra | trickster_fey | fey | 2 | 0.70 / 0.40 | charms lone travellers; cow-tail tell | glade |
| `dire_boar` **NEW** | Dire Boar | great_beast | beast | 2 | 0.50 / 0.30 | NEW species (no biome row yet). The whimsical-dangerous farm pest: a sounder of boar destr | wallow |
| `pike_monster` | Lake Pike | deep_lurker | beast | 2 | 0.40 / 0.20 | attacks boats | deep_water |
| `stone_giant` | Stone Giant | giant | giant | 4 | 0.50 / 0.30 | a thrown boulder that smashes a house is the giant's Deed: towns remember | giant_grave |
| `echo_spirit` | Echo | haunting | spirit | 2 | 0.60 / 0.40 | copies the last spell cast near it and casts it back | resonance_spire |
| `goblin_tribe` | Goblin | goblinkin | goblinoid | 2 | 0.60 / 0.40 | their torches light the Underdeep: follow the light, or snuff it | warren |
| `green_man` | Green Man | wild_guardian | fey | 4 | 0.60 / 0.40 | regrows from moss | giant_tree |
| `hill_troll` | Hill Troll | troll | giant | 3 | 0.60 / 0.40 | turns to stone at noon | troll_bridge |
| `nixie` | Nixie | water_fey | fey | 3 | 0.60 / 0.40 | drags swimmers; Tide spells strengthen her | lake |
| `lion` | Lion | lone_stalker | beast | 2 | 0.40 / 0.30 | hunts at dusk near waterholes | kopje |
| `flood_spirit` | River Spirit | wild_guardian | spirit | 3 | 0.50 / 0.40 | angered when floodgates are closed for profit (policy): floods the hoarder | floodgate |
| `naga` | Naga | water_fey | aberration | 3 | 0.50 / 0.40 | guards the oasis spring | spring_pool |
| `pirates` | Pirate | outlaw_band | humanoid | 1 | 0.50 / 0.40 | faction raiders by boat | smugglers_cove |
| `will_o_wisp` | Will-o'-the-Wisp | lure_light | spirit | 1 | 0.60 / 0.50 | the drowning is the kill | bog_pool |
| `bandit` | Bandit | outlaw_band | humanoid | 1 | 0.40 / 0.40 | ambush from ledges | bandit_camp, cliff_dwellings |
| `bat_swarm` | Bat Swarm | swarm | beast | 1 | 0.40 / 0.40 | swarm at dusk; fire scatters | sinkhole |
| `giant_rat` **NEW** | Giant Rat | vermin_horde | beast | 1 | 0.40 / 0.40 | NEW species. Lives where people fail: famine, plague, abandoned towns. Rat-tail bounties a | rat_warren |
| `leshy` | Leshy | wild_guardian | fey | 3 | 0.50 / 0.50 | paths loop back on themselves unless you wear your coat inside-out (a folk remedy that rea | giant_tree |
| `river_drake` | River Drake | drake | dragon | 3 | 0.40 / 0.40 | water breath soaks everything: Storm casters love it, armoured knights hate it | channel |
| `roc` | Roc | sky_raptor | beast | 4 | 0.40 / 0.40 | it can carry YOU off and drop you on another isle | eyrie |
| `thunderbird` | Thunderbird | sky_raptor | beast | 4 | 0.40 / 0.40 | lightning from its wings, arcs along soaked ground and metal | eyrie |
| `fire_elemental` | Fire Elemental | elemental | elemental | 3 | 0.40 / 0.50 | Tide extinguishes it | sulfur_vent |
| `frost_giant` | Frost Giant | giant | giant | 4 | 0.40 / 0.50 | frost aura freezes soaked foes | giant_grave |
| `shrieker` | Shrieker | plant_horror | aberration | 2 | 0.40 / 0.50 | screams to summon others when light or movement is near | spore_hollow |
| `skeleton` | Skeleton | restless_dead | undead | 1 | 0.40 / 0.50 | bones re-knit unless smashed with a crushing weapon (mace, maul, hammer) or blessed | crypt |
| `cave_bear` | Cave Bear | great_beast | beast | 2 | 0.30 / 0.40 | fire near its cave makes it charge, not flee | cave_mouth |
| `giant_leech` | Giant Leech | bloodsucker | beast | 1 | 0.30 / 0.40 | drains; salt repels | bog_pool |
| `wolf` | Wolf | pack_hunter | beast | 1 | 0.30 / 0.40 | avoids fire | wolf_den |
| `crow_murder` **NEW** | Crow Murder | swarm | beast | 1 | 0.40 / 0.60 | NEW species. The world's most honest messenger: crows are a P3 display of death. They stri | rookery |
| `kelpie` | Kelpie | water_fey | fey | 3 | 0.40 / 0.60 | appears as a fine wet horse | loch |
| `marsh_kelpie` | Marsh Kelpie | water_fey | fey | 3 | 0.40 / 0.60 | drags riders into the incoming tide | creek |
| `siren` | Siren | water_fey | fey | 3 | 0.40 / 0.60 | song charms boat crews | skerry |
| `canyon_wyvern` | Canyon Wyvern | wyvern | dragon | 3 | 0.30 / 0.50 | poison | cave_mouth |
| `cave_troll` | Cave Troll | troll | giant | 3 | 0.30 / 0.50 | sunlight stiffens: -60% speed in daylight | cave_mouth |
| `crocodile` | Crocodile | water_ambusher | beast | 2 | 0.20 / 0.40 | ambush | channel |
| `harpy` | Harpy | sky_raptor | beast | 2 | 0.30 / 0.50 | shove-off-cliff attacks: coastal_cliffs gales add to it | eyrie |
| `obsidian_golem` | Obsidian Golem | construct | construct | 2 | 0.30 / 0.50 | crushing weapons shatter it | obsidian_quarry |
| `ooze` | Ooze | ooze | aberration | 2 | 0.30 / 0.50 | corrodes metal (armour resist matters): iron armour visibly pits | pool |
| `raiders` | Raider | outlaw_band | humanoid | 1 | 0.30 / 0.50 | camel raiders | bandit_camp |
| `salamander_drake` | Salamander Drake | drake | dragon | 4 | 0.30 / 0.50 | breathes fire: ignites fuel (towns, forests, YOU if oiled) | lava_tube |
| `scarecrow_thing` | Scarecrow Thing | construct | construct | 2 | 0.40 / 0.70 | straw body: burns fast | field_edge |
| `deserters` | Deserter | outlaw_band | humanoid | 1 | 0.30 / 0.60 | sympathetic target beat template | bandit_camp |
| `draugr` | Draugr | barrow_lord | undead | 3 | 0.30 / 0.60 | frost touch | barrow |
| `frost_wyrm` | Frost Wyrm | great_wyrm | dragon | 5 | 0.30 / 0.60 | breath freezes soaked targets solid and builds ice bridges/walls | deep_crevasse |
| `giant_serpent` | Giant Serpent | water_ambusher | beast | 3 | 0.20 / 0.50 | Frost slows it to a crawl: freeze it and walk away | cenote |
| `grave_robbers` | Grave Robber | outlaw_band | humanoid | 1 | 0.30 / 0.60 | faction party digging barrows | bandit_camp |
| `hyena_spirit` | Laughing Spirit | dread_hound | spirit | 2 | 0.30 / 0.60 | laughter fear aura | bone_pit |
| `ice_wight` | Ice Wight | barrow_lord | undead | 3 | 0.30 / 0.60 | freezes water around it: ice bridges, frozen doors | ice_cave |
| `kurgan_guardian` | Kurgan Guardian | barrow_lord | undead | 4 | 0.20 / 0.50 | a stone statue on the mound wakes only if the mound is robbed | kurgan |
| `mummy` | Mummy | restless_dead | undead | 2 | 0.30 / 0.60 | resin linen burns fast: Flame x2 | buried_city |
| `restless_ghost` **NEW** | Restless Ghost | haunting | spirit | 2 | 0.30 / 0.60 | the ghost of a real Person from the Event log (murdered, executed unjustly, unburied) | haunt |
| `sand_wyrm` | Sand Wyrm | burrower | beast | 3 | 0.20 / 0.50 | walking (not running) and standing still hide you | dune_sea |
| `sea_serpent` | Sea Serpent | deep_lurker | beast | 3 | 0.20 / 0.50 | attacks boats in surf | sea_cave |
| `swamp_croc` | Swamp Crocodile | water_ambusher | beast | 2 | 0.20 / 0.50 | ambush from water | channel |
| `vine_horror` | Vine Horror | plant_horror | aberration | 2 | 0.30 / 0.60 | blades cut it (mon_vine) | liana_curtain |
| `basilisk` | Basilisk | gaze_beast | beast | 3 | 0.20 / 0.60 | soaked targets petrify in one gaze (the water hardens into stone) | cave_mouth |
| `ettercap` | Ettercap | web_weaver | aberration | 2 | 0.20 / 0.60 | webs are low-hardness cloth: Flame clears them | web_hollow |
| `giant_spider` | Giant Spider | web_weaver | beast | 2 | 0.20 / 0.60 | webs are MatterSim voxels: Flame clears a corridor | web_hollow |
| `magma_wyrm` | Magma Wyrm | great_wyrm | dragon | 5 | 0.20 / 0.60 | Frost on a fissure seals its exit: trap it, or trap yourself | lava_tube |
| `mammoth_revenant` | Mammoth Revenant | restless_dead | undead | 3 | 0.20 / 0.60 | wakes as the permafrost thaws | mammoth_graveyard |
| `were_jaguar` | Were-Jaguar | shapeshifter | beast | 3 | 0.20 / 0.60 | night hunter | ruin |
| `ash_ghoul` | Ash Ghoul | restless_dead | undead | 1 | 0.20 / 0.70 | Tide turns its crust to mud: it falls apart | buried_village |
| `barrow_wight` | Barrow-Wight | barrow_lord | undead | 3 | 0.20 / 0.70 | chilling touch | barrow |
| `black_dog` | Black Dog | dread_hound | spirit | 2 | 0.20 / 0.70 | seen before a death in the parish (it is a real forecast: the sim schedules it before Nota | crossroads |
| `bog_body` | Bog Body | restless_dead | undead | 1 | 0.20 / 0.70 | Storm deals x2, Flame only steams it | bog_body_site |
| `drowned_dead` | Drowned Dead | restless_dead | undead | 1 | 0.20 / 0.70 | Storm x2 | shipwreck, cave_river, drowned_village, tidal_creek |
| `moor_hound` | Moor Hound | dread_hound | spirit | 2 | 0.20 / 0.70 | black dog packs; fear | tor |
| `rat_king` **NEW** | Rat King | vermin_horde | beast | 2 | 0.20 / 0.70 | DEM_Illness weight +x in its settlement | rat_warren |
| `shard_wraith` | Shard Wraith | haunting | spirit | 2 | 0.20 / 0.70 | invisible except in obsidian, water or a polished blade | glass_garden |
| `skeleton_host` | Risen Host | restless_dead | undead | 1 | 0.20 / 0.70 | the necropolis wakes on moonless nights | mausoleum_row |
| `wreckers` | Wrecker | outlaw_band | humanoid | 1 | 0.20 / 0.70 | faction; lure ships with false lights | wreckers_light |
| `hag` | Hag | hag | fey | 3 | 0.30 / 0.80 | curses | witch_hut |
| `kraken_spawn` | Kraken Spawn | deep_lurker | aberration | 3 | 0.10 / 0.60 | drags boats; Storm stuns it | deep_channel |
| `carrion_hound` | Carrion Hound | pack_hunter | beast | 1 | 0.10 / 0.70 | packs follow armies | bone_pit |
| `rot_hulk` | Rot Hulk | ooze | aberration | 3 | 0.10 / 0.70 | Rot spells heal it; Flame hurts x2 | rot_log |
| `bog_hag` | Bog Hag | hag | fey | 3 | 0.20 / 0.80 | curses | witch_hut |
| `serpent_cult` | Serpent Cultist | cult | humanoid | 2 | 0.20 / 0.80 | cultists with sacrificial altars | overgrown_ziggurat |
| `bone_dragon` | Bone Dragon | arch_undead | undead | 5 | 0.10 / 0.80 | a fossil dragon animated by a cult | dragon_skeleton |
| `ghoul` | Ghoul | restless_dead | undead | 2 | 0.10 / 0.80 | repelled by sanctity | bone_pit, plague_village, crypt |
| `revenant_soldier` | Revenant Soldier | barrow_lord | undead | 3 | 0.10 / 0.80 | fights in formation | battlefield |
| `werewolf` | Werewolf | shapeshifter | beast | 3 | 0.10 / 0.80 | silver weakness | wolf_den |
| `bone_cult` **NEW** | Bone Cultist | cult | humanoid | 2 | 0.10 / 0.90 | NEW faction. Serves liches; animates the bone dragon (badlands). | necromancer_tower, crypt, sacrificial_altar |
| `lich` | Lich | arch_undead | undead | 5 | 0.10 / 0.90 | cannot die while its phylactery (hidden in a barrow) survives | necromancer_tower |
| `redcap` | Redcap | trickster_fey | fey | 3 | 0.10 / 0.90 | re-dyes its cap in the blood of victims | ruined_tower, tor |
| `blight_hound` | Blight Hound | dread_hound | aberration | 2 | 0.00 / 0.90 | Rot breath corrodes armour (resist matters) | blight_heart |
| `plague_lord` | Plague Lord | arch_undead | undead | 5 | 0.00 / 1.00 | its lair is the blight heart | blight_heart |
| `wendigo` | Wendigo | hunger_spirit | spirit | 4 | 0.00 / 1.00 | those who eat human flesh in famine become wendigo (a sim event) | frozen_lake |

### 5.1 Physics that makes them distinct (selected)

These are the MatterSim chains the player can discover. Each one is data in `hooks`.

- **Fire.** Webs (`mon_web`, ignite 200 °C, hardness 0.08) burn in seconds, and so do scarecrow things (straw) and mummies (resin linen, Flame ×2). Termite cathedrals burst. Wolves and most beasts hold back at torchlight, but cave bears charge it. Salamander drakes and fire elementals *ignite fuel*, so a drake over a thatched town becomes a town fire with a culprit (owner decision 8, `town_fire_sparks`). Hedge goblins torch thatch when cornered.
- **Water / Tide.** It extinguishes fire elementals and stuns salamander drakes, and it turns ash ghouls' crust to mud. Nixies, nagas, river drakes and river spirits are *strengthened* by it, so never cast Tide at a nixie.
- **Charge / Storm.** Soaked targets conduct. Bog bodies and the drowned are always soaked (Storm ×2), kraken spawn are stunned, crystal golems pass arcs from golem to golem and to the spires, and a thunderbird is a living charge source. A river drake's breath soaks a whole squad, which sets up the Storm combo, *and* your own armoured knight.
- **Cold / Frost.** Giant serpents and crocodiles are cold-blooded and slow down. Frost seals the magma wyrm's fissures (trap it, or trap yourself). Frost giants, frost wyrms, yetis and draugr freeze soaked targets. Ice wights melt into meltwater that floods their own cave.
- **Rot / corrosion.** Oozes and blight hounds corrode metal armour (armour `resist` matters), so leather beats iron in the Underdeep. The rot hulk is *healed* by Rot. Ooze jelly in a jar rots prison bars.
- **Sanctity.** The risen dead are made of `mon_gravebone` (sanctity −0.4), so consecrated ground corrodes them through the existing MatterSim sanctity rule. Ghosts are made of ectoplasm (sanctity −0.6). The bone dragon shatters on holy ground.
- **Mind.** Black dogs, moor hounds and the laughing spirits project fear auras. Sirens and huldras charm, and so do myconid spores (calm *or* enrage). Bold, Pious and Calm characters resist.
- **Shove and height.** Harpies, wind elementals and gales shove you off cliffs and isles. Griffins and rocs carry you off and drop you. The environment does the killing (lure_light and water_fey work the same way with deep water and bog).
- **Brittleness.** Obsidian golems (brittle 0.92) shatter under crushing weapons (blunt family) or thermal shock (Flame, then Frost). Skeletons re-knit unless smashed. Chalk giants crumble under hammers and soak up rain.
- **Light.** Trolls turn to stone at noon, cave trolls stiffen in sunlight, gloom moths put out lamps, shriekers scream at torches, and shard wraiths are visible only in reflections. The basilisk's gaze can be turned back by a mirror or a polished shield, and a soaked target petrifies in one look.

---

## 6. Behaviours (generated)

| Behaviour | World order | States | What the player sees | Stream |
|---|---|---|---|---|
| `den_life` | – | sleep → guard → forage_out → return → groom → play(young) | sleepers lie in heaps (anchor 'sleeper'); a guard sits at the mouth facing out | `bubble.local` |
| `forage` | Hunt | wander → sniff → eat → carry_home | carcasses with gnaw marks; trampled crops | `monsters.raids` |
| `hunt_pack` | Hunt | track → surround → harry → lunge → drag_down → feed → break_off | howls answer each other before an attack; shapes pacing at the edge of torchlight | `combat.local` |
| `stalk_ambush` | Hunt | stalk → freeze → pounce → drag → retreat_to_cover | birds go quiet; a tail twitch in the grass | `combat.local` |
| `water_ambush` | Hunt | submerge → drift_closer → lunge → drag_under → death_roll | two eyes and nostrils on the surface; a V-shaped ripple | `combat.local` |
| `web_trap` | Patrol | spin → wait_above → descend → wrap → store_prey | web sheets across paths (they burn in seconds); wrapped bundles hanging (sometimes a missing person, alive) | `bubble.local` |
| `swoop_carry` | Hunt | circle → stoop → grab → climb → drop → return_to_eyrie | a shadow crossing the ground; missing livestock and wool on cliff ledges | `combat.local` |
| `burrow_strike` | Hunt | listen → tunnel → burst → swallow → dive | a travelling bulge in the dunes; sand pouring into a hole | `combat.local` |
| `guard_lair` | Patrol | watch → warn → charge → return | warning display (roar, rattle, rear up) before attacking; the hoard glints behind it | `combat.local` |
| `patrol_territory` | Patrol | walk_loop → mark → challenge → fight_rival | claw marks on trees at shoulder height; scent-marked stones | `monsters.raids` |
| `raid_settlement` | Raid | approach_at_night → probe_edge → seize → withdraw | torn fences and missing sheep in the morning (Event + rumour); watch fires lit on the village edge | `monsters.raids` |
| `scavenge_dead` | Hunt | home_in → feed → squabble → flee_when_buried | circling carrion birds you can see from a mile off; packs on the battlefield at dusk | `monsters.raids` |
| `lure_victim` | Hunt | show → retreat_ahead → wait_at_hazard → pounce_or_vanish | a light or voice that keeps its distance; it always moves toward water or edges | `bubble.local` |
| `haunt_site` | Patrol | replay → wail → dim_lights → move_object → rest_if_resolved | candles gutter (light kinds dim); the same scene repeats at the same hour | `bubble.local` |
| `rise_at_night` | Patrol | dormant → stir → rise → wander → return | disturbed earth in the morning; graves found open | `monsters.lairs` |
| `formation_fight` | Patrol | form_up → advance → hold → wheel → break_when_captain_falls | rusted standards still raised; they halt and dress ranks | `combat.local` |
| `tribal_life` | Raid | work → eat → drink → argue → worship → sleep → raid_party | their own architecture (warren doors, totem poles); they trade with the desperate | `people.decisions` |
| `flee_fire` | Flee | notice → back_off → circle → flee | wolves stop at the edge of the firelight; a burning den empties | `combat.local` |
| `drawn_to_fire` | Hunt | seek_heat → bathe → spread | sightings follow the smoke column; smithies attract them at night | `monsters.raids` |
| `flee_iron` | Flee | notice_iron → recoil → bargain_or_flee | horseshoes nailed over every door in fey country (settlement dressing); they halt at the threshold | `combat.local` |
| `bargain` | – | approach → offer → accept/refuse → enforce | dialogue option, not a combat; a debt Info row that will be called in | `people.decisions` |
| `curse` | – | mark → curse → gloat | a hex mark on the door (witchwood quirk hex_marks); the household's crops visibly wither | `people.decisions` |
| `steal_trinkets` | Raid | sneak → snatch → giggle → run_to_hoard | missing tools; a villager blames a neighbour (feud seed); a hoard of spoons in the warren | `bubble.local` |
| `swarm` | Hunt | orbit → dive → engulf → scatter → reform | a dark cloud at dusk; a humming you hear before you see | `combat.local` |
| `hibernate` | – | fatten → den_up → sleep → wake_hungry | no tracks in snow; early-spring attacks spike (rumours) | `monsters.lairs` |
| `sun_stone` | – | night_active → seek_shade → stiffen → stone | statues of trolls on hillsides are real (and wake at dusk); a troll racing the dawn | `bubble.local` |
| `mimic_object` | – | disguised → notice → spring | one thing slightly wrong: a chest in a place no chest should be, a scarecrow facing the wrong way (C3) | `bubble.local` |
| `call_allies` | – | alarm → wait | a sound you learn to dread; silence the caller first | `combat.local` |
| `nest_brood` | – | lay → guard → hatch | eggs, cocoons or comb visible in the lair (stage 2+) | `monsters.lairs` |
| `toll_keeper` | – | wait → challenge → accept_toll → fight | a heap of tolls under the bridge; a dialogue before a fight | `people.decisions` |
| `follow_army` | Escort | shadow → wait → feed_after_battle | carrion birds above a marching column: armies can be spotted from far off | `monsters.raids` |
| `possess_or_charm` | – | gaze → whisper → compel | companions turn and walk toward it; screen vignette and muffled sound when charmed | `combat.local` |
| `elemental_drift` | Travel | drift → feed → flare | weather that moves against the wind; fires that start in a line | `monsters.raids` |

At the Bubble tier these behaviours run at 4–10 Hz on `LocalRng` (`bubble.local` / `combat.local`), which is outside the determinism contract. Anything that matters (a kill, a theft, a fire, a rescue) leaves the Bubble as a Deed. At the World tier only the Party `order` exists, and its decisions draw on `MON_*` streams.

---

## 7. Bodies: voxel construction

Monsters follow the one rule in STYLE_RULES: **combine operations, never draw raw voxels.** Every plan in `bodies.json` names the reference builder it extends:

| Plan | Base builder | Grid @ voxel | Parts (rig) | Notes |
|---|---|---|---|---|
| `quadruped_canid` | CritterModels.rat (lofted rig) scaled to 1/32 | 14×18×34 @ 1/32 | body, head, jaw, leg_fl, leg_fr, leg_bl, leg_br, tail | Hackles: back voxels rise 1 when hostile (a visible tell). Eye group switches to eye-shine at night. |
| `quadruped_heavy` | CharacterKit._ell/_limb at world grain | 18×22×30 @ 1/16 | body, head, jaw, leg_fl, leg_fr, leg_bl, leg_br | Bears, boars, mammoths, lions at large scale. Huge shoulders, low head. |
| `quadruped_feline` | loft rig at 1/32 | 12×16×40 @ 1/32 | body, head, leg_fl, leg_fr, leg_bl, leg_br, tail | Big cats and were-jaguars in beast form: long low body, heavy forelegs, rope tail. |
| `biped_barony` | CharacterKit / VillagerBuilder / SkeletonBuilder / GoblinPriestBuilder | 13×26×8 @ 1/16 | body, head, hand_l, hand_r, leg_l, leg_r | Uses the Character Rig milestone (M2) unchanged: anything humanoid fights with the same Action FSM and stances |
| `biped_giant` | CharacterKit at 1/16 (huge) or 1/8 (colossal) | 40×96×24 @ 1/16 | body, head, arm_l, arm_r, leg_l, leg_r | Footprints: stamp a 1-voxel-deep print decal in soil (P3: you see where it went). |
| `serpentine` | CritterModels.loft along a polyline | 10×10×120 @ 1/32 | head, seg_1..seg_N | Snakes, nagas (lower half), sea serpents, wyrms without legs: a lofted body along a spline of 12-40 stations. |
| `reptile_low` | loft rig at 1/32 | 16×8×64 @ 1/32 | body, head, jaw, tail, leg_fl, leg_fr, leg_bl, leg_br | Crocodiles and basilisks: long low armoured body, splayed legs. |
| `insectoid_8` | CritterModels.spider + _legs | 30×14×30 @ 1/32 | cephalo, abdomen, leg_1..8 | Giant spiders, ettercaps (biped variant): CritterModels.spider at 1/32 instead of 1/160. |
| `insectoid_6_swarm` | CritterModels flipbook | 24×16×24 @ 1/160 | flipbook / material | A swarm is one AI agent with N flipbook instances (boids around a point). |
| `avian_large` | CritterModels.bat (plate wings) at 1/32 or 1/16 | 60×20×36 @ 1/32 | body, head, wing_l, wing_r, tail, talons | Griffins, harpies, rocs, thunderbirds: plate wings on a lofted body. |
| `dragon_winged` | composite: quadruped_heavy + serpentine neck/tail + plate wings | 48×30×80 @ 1/16 | body, neck, head, jaw, wing_l, wing_r, tail_1..6 | Drakes and wyverns: quadruped_heavy body (or two-legged for wyverns) + avian plate wings + serpentine neck/tai |
| `wyrm` | serpentine + quadruped forelegs | 24×24×220 @ 1/16 | head, seg_1..26, foreleg_l, foreleg_r | Great wyrms (frost, magma): serpentine at huge scale with two stubby forelegs and a crest. |
| `amorphous` | MatterSim liquid region + VoxelLiquid mesh | 16×10×16 @ 1/16 | flipbook / material | Cut damage splits an ooze into two smaller ones (crush and Flame do not): a lesson the player learns once. |
| `spirit` | NpcAssembler look rendered in 'ecto' ramp (ghost) or particle core (wisp) | 13×26×8 @ 1/16 | body, head | A restless ghost wears the clothes of a real dead person from the Event log (P4: never generic). |
| `plant_mass` | Flora.oak/mushrooms recipes split into parts | 24×40×24 @ 1/16 | trunk, crown, limb_l, limb_r | Green men, leshies, vine horrors, shriekers, myconids: Flora ops (trunk, crown, mushrooms) animated as parts. |
| `construct` | dungeon_kit chest / masonry blocks as parts | 20×34×14 @ 1/16 | body, head, arm_l, arm_r, leg_l, leg_r | Golems and walking objects: blocky ell/box parts of mineral materials; mimics are a reference chest kit with a |
| `aquatic` | loft rig | 12×14×48 @ 1/32 | body, jaw, tail, tentacle_1..8 | Pike-monsters, kraken spawn, leeches: lofted fish/tentacle bodies; mostly seen as a shape under the surface. |
| `swarm_cloud` | CritterModels.bat / rat | 0×0×0 @ 1/128 | flipbook / material | Bat swarms, crow murders, rat tides: one agent, N small CritterModels instances (bat/rat flipbooks). |

**Scale classes** (STYLE_RULES §1 allows small creatures to use a finer grid):

- `tiny`: 1/160 m voxel, 0.02–0.3 m tall, flipbook (bugs, moths, pixies; MultiMesh-drawn like CritterModels.beetle/moth).
- `small`: 1/64 m voxel, 0.15–0.6 m tall, rig (rat-grain (CritterModels.rat): lofted body, jointed tubes).
- `medium`: 1/32 m voxel, 0.5–1.2 m tall, rig (dog/goblin-grain: twice the world grain, so fur tufts and teeth read up close).
- `large`: 1/16 m voxel, 1.2–3.0 m tall, rig (world grain, like people (13x26x8 villager grid)).
- `huge`: 1/16 m voxel, 3.0–8.0 m tall, rig_lod (world grain, parts split per limb for culling; impostor beyond 48 m).
- `colossal`: 1/8 m voxel, 8.0–30.0 m tall, rig_lod (half grain allowed only above 8 m (giants, wyrms); the hit-surface is still 1/16 colliders).

- **Head rule.** Monster heads read big, keeping Barony charm: beasts keep head length at 22 % or more of body length, and humanoids keep the head at 28 % or more of height. Giants (18–22 %) and the dead (`SkeletonBuilder` skull) are the exceptions.

- **Variation.** Parts are jittered ±1–2 voxels and size ±8 % × `content.variety`. Shades are picked by `hash3`, and each individual gets 0–2 *marks* from the species list (scar, torn ear, grey muzzle, brand, broken horn). Named monsters always have 2. This needs stream `monsters.looks` (requested).

- **Palette.** There are 89 groups in a new `monsters` kit, plus reference groups inherited unchanged (`bone`, `rag`, `goblin`, `ratfur`, `spider`, `batfur`, `coldlamp`…). The ramps run light to dark as `CharacterKit._shade` expects. Glow is used only for eyes, embers, wisps, crystal and blight veins, and it is each creature's night signature. The `gore` ramp is desaturated deep crimson, never pure red, and is drawn only at `content.gore = full`.

- **Gibs and corpses** follow `content.gore` (STYLE_RULES §7.2). Every plan has an off/low/full gib recipe. At `full` a kill leaves at most 12 voxels of gibs and a pool that dries into `stain` over `content.gore_decay_days`. Humanoid monsters are never harvested for parts. Nothing child-sized ever shows gore.

- **Ghosts and revenants** reuse the dead person's `NpcLook` (from the Death event), remapped to the `ecto` or `grave` ramp. This makes them unique by construction (P4).

---

## 8. Lairs and their visible growth

A lair is a **Site** (SIM_CONTRACT §6.9). `kind` is `lair`, or the POI's own role (burial, battlefield, ruin...); `occupant` is the monster faction or pack home; `population` is its head count; `threat` is a function of population. The `stage` comes from population ÷ capacity crossing `[0.1, 0.35, 0.7, 1.0]`:

| Class | sign | occupied | established | infested | overflowing |
|---|---|---|---|---|---|
| `den` | tracks and scat at the mouth; a gnawed bone | worn path, flattened bedding, a few bones | bone heap outside (bone kit), young at play by day, claw-marked trees | carcasses dragged in from farms (livestock-coloured hides), the stink; paths radiate to settlements | a second den dug nearby; the overflow pack leaves (migration) |
| `nest` | a feather/strand/wax smear | a small nest structure | full nest; eggs/brood/comb visible; droppings whiten the rock | the structure is enormous (hive 3x, web across a whole hollow); swarming at dusk | a daughter nest on the next ridge |
| `water` | ripples and a slide in the bank | a regular drinking spot is abandoned by animals | bones in the shallows; the jetty is avoided | boats stay ashore; fish prices up; a reward notice | attacks at the next crossing downstream |
| `burial` | sealed; grave goods intact | the seal is cracked; cold air breathes out | open; footprints out and back; a blue light | the dead walk the nearby road at night; grave goods appear in the market (robbers) | the rising spreads to the nearest churchyard |
| `fey` | toadstools in a line | a full ring / a too-perfect glade; music at night | offerings left by locals; lights; a tiny door | people go missing for a night and come back a year later (missing_person) | the ring appears in a village green |
| `arcane` | a hum | visible glow and caustics | objects float / crystals regrow | spells misfire within 50 m | the anomaly grows a satellite |
| `fire` | warm stone, sulfur smell | a glow at night | scorch marks radiating out; slag heaps | fires start in the scrub around it | a second vent opens |
| `camp` | a cold firepit | tents/lean-tos for a handful; a lookout | palisade or cave walls, loot piles, a captive (missing_person) | a tolled road, a gallows of their own (dark POI), recruits from nearby towns | they found a second camp or seize a hamlet (becomes a settlement owned by the faction) |
| `ruin` | a ruin; birds nest in it | a fresh fire-scar or barricade inside | occupant's dressing over the ruin (warren doors, webs, bones, totems) | the ruin is repaired in the occupant's style (goblin carpentry, cult paint) | the occupant claims the land around: patrols, tolls |
| `haunt` | a cold spot | lights dim; objects moved | the replay is seen by many; locals avoid it | the haunting reaches neighbours (nightmares, soured milk) | a second haunt where the wrong continued |
| `dread` | old weathered bones | fresh bones; carrion birds | carcass heaps (gore variants), a smell you can see (flies) | the ground itself darkens (sanctity falls) | a new bone pit on a road |

Each stage swaps the lair's dressing kit, so the player can **read the danger from outside**. Tavern rumours use stage words ("there's definitely something at…", "the infestation at…"). 83 lair kinds are declared: 44 are catalogued POIs and the rest name a builder, either an existing operation or `planned:` with a recipe of reference operations. Three lair kinds live inside settlements (`rat_warren`, `chimney`, `haunt`), which is how a granary, a chimney or a murder house becomes a lair.

**Clearing a lair** applies its `on_cleared` outcome. It may burn, be resealed, be laid to rest, or have its bridge freed. The Site then lies empty for `monsters.recolonize_years` (requested) before any species with a good habitat fit may claim it (`lair_cleared_vacuum`), sometimes something worse ("better the wolves we knew").

---

## 9. Population dynamics at the World tier

**Growth cadence (reconciled 2026-12-10, fun review).** With a 30-minute day a game year is ~180 real hours, so yearly growth would leave the 5 visible stages frozen during play. Growth therefore runs on a **monthly slice by default** (P7 World.Monthly; a lair runs when day == mix64(site_id) % 30), with `r` divided by 12, under the requested knob `monsters.growth_cadence` (`yearly | monthly | session`, default `monthly`; yearly is the old behaviour and is still used during pre-play epoch history for speed). On top of that, a **stir term** makes scouted lairs move on a session scale: a lair the player has an Info row about (or has entered) gets a weekly check (P6, MON_LairGrowth key = week) adding `+0.05 · K · stir` population, where `stir` = 1 + 0.5·(player wounded or fled from it) + 0.5·(a raid from it succeeded this month). Every stage change is **heralded 1–2 game days before** it applies by that stage's tells (new tracks, a second smoke, a missing goat), so a lair the player scouted visibly worsens within a week if ignored. Brood pulse (nest_brood species) rides the same monthly slice.

**Growth** (monthly slice as above; MON_LairGrowth (monsters.lairs), key = month index):

```
pop' = pop + round( r · pop · (1 − pop / K) · food · pressure · lair_growth ) + immigrants − emigrants − losses
```

- `r`: archetype.world.growth_r (breeders) or 0 for undead/constructs/spirits (they grow only through sim responses)
- `K`: lairs[kind].capacity × archetype.world.capacity_mult × habitat_weight(biome)/3 × (1 + 0.5 · neighbouring_food)
- `food`: clamp(prey_index(province) / demand, 0.25, 1.5). prey_index = province.resources.fertility·game + livestock in raid radius + corpses (battles, plague deaths in the last year); vermin use settlement food stock
- `pressure`: monsters.pressure value (none 0 / low 0.5 / medium 1 / high 1.6 / very_high 2.5)
- `lair_growth`: monsters.lair_growth
- `noise`: bell(0.15) on r from MON_LairGrowth (key = month index; key = year in epoch history)

Undead, constructs and spirits have `growth_r = 0`. They do not breed; they **rise, wake and are made** by sim responses (§10). This makes undead numbers a direct readout of how much the world has died and been neglected.

**Packs are Parties** (`MonsterPack`). Packs ARE Parties (SIM_CONTRACT §6.8 kind MonsterPack). A lair holds its head count as Site.population; when it acts, it spawns a Party with troops [{species, count}], home = lair site, leader = notable monster or 0.

- **strength**: Σ count × archetype.world.party_strength_per_head × (1 + 0.1·tier) — compared with caravan/army/settlement garrison strength in POL_Battle autoresolve (combat.autoresolve)
- **morale**: 50 + temperament.bold/2 + 10·(leader present) − 15·(wounded share) ; < 20 → order Flee
- **supplies**: hunger: 1.0 at spawn, −0.04 per game day away; < 0.3 → return or scavenge; packs that eat (Raid success) refill
- **materialise**: When a MonsterPack party enters the Bubble it is realised as individuals (species × count) with individual looks from (party_id, index) seeds; on leaving, survivors fold back into the party count (no per-wolf persistence unless one became notable by meeting the player).
- **notables**: A lair at stage ≥ 3 promotes its strongest member to a notable Person (body token = species). Culture is never none: tribe members keep the tribe's `culture_ref` (data/monsters/tribes.json); beasts and undead take the culture of the settlement that suffered them most, whose people name them in their own grammar. Named monsters get an epithet from the Event that made them famous ('Three-Farms', 'the Widowmaker'). Rate scaled by monsters.named_rate (requested).

**Raids** (P4 World.Hourly checks lairs whose next_raid_tick ≤ T; the due tick is drawn at the last raid, MON_Raid (monsters.raids)). The interval is base 30 / (raid_propensity · monsters.raid_rate · hunger_mult · night_weight) where hunger_mult = 2 − food (0.5..1.75); night_weight uses monsters.night_bonus for nocturnal species. Target choice: pick_weighted over settlements and roads in raid_radius: weight = softness(1/(garrison+walls+1)) × lure (livestock, granary food stock, corpses, timber for termites, wool for moths, heat for fire-drawn) × 1/distance². Ties by ID. Outcome: autoresolve vs garrison; success → livestock/food stock loss (Event MonsterRaid → PriceShock if large), casualties (Death events), building damage (fire if the species ignites); failure → pack losses; both → rumours and a 'threat' Situation (P2)

The player sees: torn fences and missing sheep next morning; price rise of the raided good in the market; watch fires and patrols (NPC response); a bounty notice / a quest giver; after repeated raids: a palisade appears (walls build intent).

**Migration** (MON_Migrate (monsters.raids) and INJ_MonsterMigration (history.injectors)). Triggers:

- `overflow`: when stage 4 (pop ≥ capacity) → a daughter pack (30-50% of pop) leaves to found a new lair.
- `starvation`: when food < 0.4 for 3 months → the whole lair moves, raiding on the way.
- `fire`: when lair site or its forest burned (Event BuildingBurned/FireStarted in radius) → flee to nearest suitable habitat.
- `deforestation`: when province timber resource fell > 25% in 5 years → forest species displaced toward remaining forest, i.e. TOWARD other settlements.
- `war`: when an Army party passes within 2 km or a battle happens within 10 km → beasts flee; scavengers follow (follow_army).
- `blight`: when blighted_land overlay spreads over the lair → living species flee; undead species gain.
- `consecration`: when sanctity raised in lair (Consecrate deed / new temple in radius) → undead/spirit lairs move away or weaken.
- `season`: when species with seasonal range (taiga wolves follow herds in winter; harpies move with the fish) → a seasonal route between two lairs.
- `injector`: when INJ_MonsterMigration fires → 1-3 packs of a species from a far biome arrive in a province: new monsters in a known land, and the rumours that announce them.

Routing: A* on the Chronicle map cells; cost = terrain × (1 + road_avoidance·traffic) × habitat_misfit; road_avoidance = (−bold+100)/200 so bold species use roads. Destination = best-scoring free lair slot within 40 km (habitat fit × food × 1/(competitors+1)).

**Competition.** Lairs of competing archetypes in overlapping territory reduce each other's K; predators of the same guild fight (patrol_territory challenge). Visible as monster-vs-monster fights the player can stumble on, and as one species replacing another in rumours. Guilds: pack_predators = pack_hunter, lone_stalker, dread_hound, shapeshifter; big_predators = great_beast, troll, wyvern, drake, sky_raptor; water_predators = water_ambusher, deep_lurker, water_fey; scavengers = swarm, vermin_horde, restless_dead; tribes = goblinkin, outlaw_band, cult, horse_folk. Special pairs: goblinkin × giant_spider: goblins burn webs; spiders eat goblins: stalemate dressing (burnt web edges in the warren); outlaw_band × goblinkin: bandits sometimes hire goblins (shared faction Membership) when both are weak; pack_hunter × great_beast: wolves avoid bear territory; a bear kill feeds the pack later (scavenge); restless_dead × vermin_horde: rats and ghouls share plague pits; one rumour feeds the other; drake × *: a drake within 30 km halves every other lair's K (everything flees the dragon); wild_guardian × goblinkin: the forest guardian hunts goblins that fell trees; a player-brokered truce is a quest.

**Day, night, season, weather.** Nocturnal species weight × monsters.night_bonus; night_only species absent by day (dormant in lair, behaviour rise_at_night). Undead rise when sun light < 0.25 and twice as often on moonless nights (necropolis moonless_rising). Seasons: winter: hibernators sleep; wolves/yeti/wendigo × 1.5 raid; hives dormant; spring: brood pulse (nest_brood ×1.5); hungry waking bears; summer: thaws (mammoth revenants), wasps peak, fire creatures × wildfire; autumn: fattening; scarecrow things in the harvest; fey revels (witchwood endless_autumn). Weather: fog/mist: dread hounds and moor hounds hunt (highland_moor mist_banks); storms: thunderbirds, drowned_dead on surge; rain soaks targets (Storm/Frost/petrify combos become live)

**Worldgen.** For each province: target lairs = area_km2 × 0.08 × monsters.pressure × world.dungeon_density × (1 − 0.6·settled_share). For each: pick biome monster row by weight × species.tone factor × species_set filter × undead knob (undead family) × factions.monster_tribes (goblinoid/humanoid tribe rows; outlaws and cults are family `humanoid`, so `monsters.species_set` can switch them off). Place on a lair terrain cell ≥ 1.5 km from settlements (≥ 0.3 km for rat_warren/chimney/haunt, which live IN settlements). During epoch history (pre-play) lairs grow, raid, migrate and get cleared by NPC heroes (a notable's AmbitionFulfilled) so a fresh world already has burned dens, legendary kills and a dragon that ate a town in year 140. Tone factor: `1 + (content.whimsy − 1)·species.tone.whimsy·biome.tone.whimsy + (content.dark_places − 1)·species.tone.dread·biome.tone.dread`.

**Encounters.** Travel encounters are REAL nearby Parties (travel.encounter_rate). A monster encounter is a MonsterPack whose route intersects yours; its species, size and hunger are what the World says. No random monsters from nothing. Every encounter gets a P3 tell before contact: tracks, sound, birds going quiet, a shadow on water. The tell list comes from species.tells + archetype.tells.

**Catch-up.** Re-entering a province: lairs roll forward in closed form — pop(t) logistic solution over elapsed years with the average food; raids that would have happened are summarised as Events by count (no tick replay; SIM_CONTRACT §11.4).

---

## 10. How monsters respond to the simulation (generated)

Each response is a trigger read from core state, an effect, what the player sees, the Situation it seeds, and the remediation NPCs or the player can attempt. Event-triggered responses run as Reactions (P1); state-triggered ones run in the daily (P5) or monthly (P7) sweep.

### Famine and food

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `famine_bold` | settlement.food_security < 0.4 for 30 days | `{"raid_mult": 1.8, "flee_threshold_mult": 0.5, "torch_repel_disabled": true}` | wolves at the village edge in daylight; goblins trading openly for scraps | threat | food relief (caravans, granary opened by policy) restores the threshold |
| `famine_vermin` | settlement.food_security < 0.5; or granary building condition < 0.5 | `{"spawn": {"species": "giant_rat", "lair": "rat_warren", "where": "inside settlement"}, "lair_growth_mult": 2.0}` | rats in daylight; gnawed sacks; bread price up | shortage | cats (a household quirk love(cat)), ratcatcher role, smoking out the warren |
| `famine_ghouls` | settlement.food_security < 0.25 for 90 days; deaths_last_year > 5% pop | `{"spawn": {"species": "ghoul", "lair": "crypt/plague_pit", "count": [2, 6]}}` | open graves in the churchyard; the priest refuses to bury at night | threat | proper burial with rites (sanctity), food relief |
| `famine_hags` | settlement.food_security < 0.4; settlement.unrest > 0.4 | `{"hag_bargain_rate": 3.0, "curse_rate": 1.5}` | a household suddenly well-fed (a bargain) and a child missing next season; hex marks multiply | missing_person | expose the bargain; break it at a shrine |
| `famine_outlaws` | settlement.food_security < 0.4; household.wealth low | `{"recruit": {"faction_kind": "BanditCompany", "rate_per_month": "0.01 of laborers"}}` | a farmer you knew is now among the bandits (Person persistence); wanted poster with a familiar face | feud | relief, amnesty policy, work |
| `famine_wendigo` | event Death(cause=starvation) in cold biome; and a Deed or rumour of cannibalism | `{"transform": {"person": "the eater", "into": "wendigo"}, "note": "a notable monster with the Person's name"}` | a neighbour who vanished in the snow; a voice calling names across the lake | missing_person | fire and a priest; or the wendigo starves when spring comes |
| `granary_magnet` | settlement.stock[food] > 2× demand | `{"raid_weight_mult": 1.6, "species_tags": ["vermin_horde", "goblinkin", "great_beast"]}` | cats on granary steps; goblin scouts eyeing the barn | threat | stone granaries, guards |
| `harvest_raids` | season autumn; settlement.role farmstead-heavy | `{"raid_mult": 1.5, "species": ["hedge_goblin", "scarecrow_thing"]}` | stooks knocked down; a scarecrow that moved | threat | harvest watch (NPC schedule), burning the old scarecrows (a festival) |
| `crop_raiders` | province.resources.timber > 0.5; settlement.farm_share > 0.3 | `{"raid_target": "fields", "food_production_mult": 0.85}` | rooted-up turnip fields (terrain decal); a boar hunt announced | shortage | boar hunt (a communal event the player can join) |
| `livestock_magnet` | settlement.livestock > 0 | `{"raid_weight_mult": 1.4, "raid_target": "livestock"}` | sheep missing from high pastures; shepherd with a new dog | threat | shepherds, dogs, walls; killing the lair |
| `winter_hunger` | season winter; biome.family ['cold', 'highland'] | `{"raid_mult": 1.5, "forage_radius_mult": 1.5}` | tracks right up to doors in the snow (taiga tracks_persist); wolves on the frozen lake | threat | – |
| `spring_waking` | season early spring | `{"raid_mult": 2.0, "days": 14, "species_behaviour": "hibernate"}` | a bear's tracks to the smokehouse; early-spring attack rumours | threat | – |
| `overfishing_hungry` | settlement.fish_production > sustainable 1.3× for 2 years | `{"raid_target": "vessels", "raid_mult": 2.0, "species_tags": ["deep_lurker"]}` | torn nets; a fishers' strike (feud) | feud | a fishing ban (policy), killing the lurker |
| `healer_demand` | settlement.has_role healer | `{"market_good": "leech_jar", "demand_mult": 1.2}` | leech-gatherers wading in the fen with pale legs | – | – |

### War

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `war_follow_armies` | party.kind Army; within_km 10 | `{"spawn_party": {"order": "Escort", "species_tags": ["swarm", "pack_hunter"], "follows": "army"}}` | crows above a marching column (armies are visible from far off); carrion hounds at the camp edge | – | – |
| `battlefield_feast` | event Battle; casualties > 20 | `{"lair": "bone_pit/battlefield", "spawn": {"species_tags": ["swarm", "pack_hunter", "restless_dead", "dread_hound"]}, "d` | carrion birds you can see from a mile off; packs at dusk | – | burial parties and pyres (NPC remediation; content.gore_decay_days) |
| `battlefield_rises` | site.kind battlefield; unburied_dead > 30; days_since > 30; site.sanctity < 0 | `{"spawn": {"species": "revenant_soldier", "count": "unburied/10", "looks": "from the Death events"}}` | rusted standards raised again; marching at night | threat | mass burial + rites; returning a standard to the regiment's town |
| `warscar_restless` | overlay warscar; age_years < heal_years | `{"undead_regen": 0.3}` | fog that holds shapes; bones turned up by the plough | threat | – |
| `war_deserters` | faction.at_war True; army.morale < 0.3 | `{"spawn_faction": {"kind": "BanditCompany", "species": "deserters", "members": "real soldier Persons"}}` | men in torn livery living rough; unsent letters home | feud | amnesty, pay arrears, or the noose (justice) |
| `war_mercenaries` | faction.at_war True; faction.treasury high | `{"hire": {"faction_kinds": ["MonsterTribe"], "species_tags": ["goblinkin", "horse_folk"]}}` | goblin auxiliaries in a lord's army; centaur outriders | – | – |
| `war_privateers` | faction.at_war True; coastal True | `{"pirate_raid_mult": 2.0, "target": "enemy shipping"}` | pirate gibbets fill after peace | caravan_missing | – |

### Abandoned and dark places

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `abandoned_settlement` | settlement.population == 0; or building.ABANDONED share > 0.6 | `{"succession": [{"after_days": 30, "species": ["giant_rat", "giant_spider"]}, {"after_days": 60, "species": ["restless_g` | a ghost town with fresh webs; smoke from a chimney in a dead village (squatters); goblin carpentry patching a burned roof | threat | resettlement (colony policy / migration) evicts them; or the tribe becomes the new village |
| `plague_village_ghosts` | site.dark plague | `{"spawn": {"species": "restless_ghost", "count": [1, 4], "looks": "from PlagueDeath events"}}` | barred doors with chalk marks; a child's song at night (no gore on children: just the song) | heresy | burning and blessing; naming the dead in the chapel |
| `murder_haunts` | event Killed; traced False; victim.traits.loyal/hot high | `{"spawn": {"species": "restless_ghost", "bound_to": "place of death"}, "chance": 0.15}` | candles gutter in one house | missing_person | solve the murder (justice) or bury the body properly |
| `execution_haunts` | event Execution; victim.innocent True; or crossroads burial | `{"spawn": {"species": ["restless_ghost", "black_dog"], "at": "gallows/crossroads"}, "chance": 0.35}` | locals won't pass the gallows after dark; a black dog on the crossroads | heresy | pardon (posthumous), reburial in the churchyard |
| `crossroads_burial` | site.dark burial; site.placement crossroads | `{"lair": "crossroads", "species": "black_dog"}` | a stake marker at the crossroads | – | – |
| `execution_crowd` | event Execution scheduled | `{"spawn_party": {"species": "crow_murder", "at": "gallows"}}` | crows over the gallows mean someone hangs today (a readable forecast) | – | – |

### Cursed land, undead, sanctity, plague, cults

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `cursed_ground` | cell.sanctity < -0.3 (biome sanctity_bias + desecration deeds) | `{"undead_lair_growth": "+ 0.2 per -0.1 sanctity", "rise_chance_mult": 2.0}` | grass dies in a ring; graves sink; lights burn green | heresy | consecration (Consecrate deed, a temple build intent, a procession) |
| `moonless_rising` | moon new; biome necropolis_plain | `{"spawn_party": {"species": "skeleton_host", "order": "Patrol", "until": "dawn"}}` | open tomb doors in the morning; footprints from the tombs | threat | sealing tombs (Repair deeds), sanctity |
| `necromancer_raise` | lair_within_km 20; occupant_kind ['lich', 'bone_cult'] | `{"converts": "crypt/barrow pop to skeletons", "rate_per_month": 2}` | graves emptied by spade, neatly; skeletons marching in step | threat | kill the necromancer; break the phylactery |
| `crypt_robbed` | deed Desecrate/Theft at site.kind=burial | `{"stage_up": 2, "spawn": {"species_tags": ["restless_dead", "barrow_lord"]}}` | the crypt door broken from outside, then from inside | threat | return the grave goods (item ledger knows which) |
| `barrow_robbed` | deed Theft of grave_goods at barrow/kurgan | `{"wake": ["barrow_wight", "draugr", "kurgan_guardian"], "hunts": "the thief (Info row)"}` | blue lights moving toward the thief's village; the kurgan statue turned to face the road | threat | return the goods; or destroy the lord |
| `tomb_robbed` | deed Theft at buried_city | `{"curse": "ill_luck on thief and buyers", "wake": "mummy"}` | merchants who bought tomb goods fall ill (DEM_Illness weight) | heresy | return the amulet |
| `plague_source` | lair blight_heart; occupant plague_lord | `{"illness_weight_km20": 2.0, "blight_spread": true}` | plague carts out of every nearby town; the blight ring on the map | threat | kill the plague lord (cleansing quirk starts) |
| `plague_scavenge` | event PlagueDeath count > 10 in settlement | `{"food_for": ["giant_rat", "ghoul", "carrion_hound", "crow_murder"], "spawn_lair": "plague_pit"}` | rats and crows at the lime pit; the pit is guarded at night | threat | lime and burial (gore decay steps visible) |
| `plague_scapegoat` | settlement.plague True; unrest > 0.5 | `{"mob_target": "hag/cult/outsider (often innocent)"}` | a witch-hunt mob with torches (fire chain); a burned hut on the edge of town | heresy | the player can find the real cause |
| `blight_spread` | overlay blighted_land; biomes.dynamic_overlays True | `{"lair_spread": ["blight_hound", "ghoul"]}` | violet veins creeping across fields; corroded fences | threat | cleansing (sanctity) or kill the heart |
| `cult_patron` | faction.kind Cult; patron_species in range | `{"lair_growth_mult": 1.5, "sacrifice_events": true}` | missing people; altars with fresh stains (gore variants) | plot_forming | expose the cult (secret members' Info rows) |
| `cult_recruits_despair` | settlement.unrest > 0.5; or recent mass death | `{"recruit_rate": 0.005}` | a sign scratched on doors; a neighbour with a new pendant | plot_forming | – |

### Fire

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `drawn_to_fires` | event FireStarted (abstract or MatterSim); within_km 15 | `{"party_order": "Hunt", "target": "fire", "species_tags": ["elemental", "drake"]}` | sightings follow the smoke; a burning town attracts a drake: the worst day of the year | threat | – |
| `fire_in_their_forest` | event FireStarted in fungal_forest; agent known | `{"hostility": {"toward": "agent's faction", "years": 3}}` | spore clouds drift toward the village; myconid pickets on the paths | feud | a gift of compost; planting |
| `town_fire_sparks` | monster_event ignites building | `{"fire_event": {"cause": "monster", "blame": "species notable or the player who provoked it"}}` | bucket chains, firebreaks (owner decision 8); the town blames whoever angered the drake | fire | fire response (sim.fire_response) |
| `hearth_neglect` | building.hearth_cold_days > 7; occupant hearth_drake | `{"choice": ["move_to_neighbour", "ignite (Hot trait)"]}` | the always-smoking chimney stops smoking; a scorched roof | fire | – |

### Land, weather, economy, policy, deeds

| Response | Trigger | Effect | Player sees | Situation | Remediation |
|---|---|---|---|---|---|
| `deforestation_displace` | province.resources.timber -25% in 5 years | `{"migrate": {"toward": "nearest settlements"}, "raid_mult": 1.5}` | wolves where there were none; boars in the town gardens | threat | replanting (policy), hunts |
| `deforestation_wrath` | province.resources.timber -15% in 3 years; guardian_lair_within_km 10 | `{"hostility": "loggers and their settlement", "effects": ["paths close", "trees regrow on cleared plots", "logging camps` | felled trees standing again; woodcutters who come back with hair turned white | feud | a bargain with the guardian (quota, sacred grove) |
| `overgrowth_spreads` | biome jungle; building.ABANDONED True | `{"spawn": {"species": "vine_horror", "lair": "liana_curtain"}}` | creepers that twitch | threat | – |
| `flood_spread` | event Flood injector / river_delta annual_flood | `{"migrate": {"species_tags": ["water_ambusher", "water_fey"], "into": "flooded cells"}, "drowned_rise": true}` | crocodiles in the village street after the flood; drowned dead on the tide line | threat | – |
| `drought_waterholes` | weather drought injector; biome.family ['hot', 'arid'] | `{"lair_move": "toward waterholes", "raid_mult": 1.3}` | lions and crocodiles share one waterhole; raiders hold the wells | feud | water rights deals (oasis quirk) |
| `drought_rainmaker` | species_alive ['thunderbird', 'djinn'] | `{"rain_mult_km30": 1.2, "on_death": "rain_mult 0.8 for 10 years"}` | storms out of a clear sky over the canyon | – | – |
| `storm_surge` | weather storm; coastal True | `{"spawn_party": {"species_tags": ["deep_lurker"], "near": "harbour"}, "drowned_rise": true}` | wreckage and shapes in the surf | threat | – |
| `mist_hunts` | weather.fog > 0.6; biome highland_moor | `{"party_order": "Hunt", "species": "moor_hound"}` | baying in the mist; sheep over the tor edge | threat | – |
| `fen_lights` | weather.fog > 0.4; biome fen | `{"spawn": {"species": "will_o_wisp"}}` | lights over the fen | missing_person | – |
| `dusk_emerge` | time dusk | `{"party_order": "Hunt", "species": "bat_swarm"}` | a black ribbon out of the sinkhole | – | – |
| `summer_thaw` | season summer; biome tundra | `{"wake": "mammoth_revenant"}` | tusks out of the thawing ground | threat | – |
| `eruption_wakes` | weather.special ashfall | `{"wake": "ash_ghoul"}` | one fewer ash cast each morning | threat | – |
| `dunes_reveal` | quirk migrating_dunes uncovers site | `{"wake": "mummy"}` | a newly revealed doorway in the dunes | lost_item | – |
| `peat_cutting_disturbs` | building.role peat_cuttings active | `{"spawn": {"species": "bog_body"}, "chance": 0.05}` | a shape in the peat that moved | lost_item | – |
| `blossom_season` | season spring; biome blossom_vale | `{"lair_growth_mult": 1.6, "species": ["wasp_queen", "pixie_swarm"]}` | humming in the blossom | – | – |
| `full_moon` | moon full | `{"shapeshift": true, "hunt": true}` | howling and savaged sheep; one villager always 'away' | missing_person | – |
| `infection_spread` | deed Wound by werewolf | `{"curse": "beast_shape", "chance": 0.25}` | fever, then a new household member is 'away' at the full moon | missing_person | a priest's cure before the next full moon |
| `caravan_magnet` | route.traffic high | `{"lair_place_bias": "near route", "raid_target": "caravans"}` | caravan guards hired at a premium (price); wrecks along the road | caravan_missing | patrols (policy), escorts |
| `road_traffic_tolls` | route.traffic high; route.crosses river/pass | `{"lair": "troll_bridge/giant_grave", "toll_cost_mult": 1.15}` | prices higher on one side of the bridge; a heap of tolls under it | debt | pay, riddle, or fight |
| `policy_smuggling` | policy tag `tolls` active and toll_rate > 0.2 | `{"faction_growth": "smugglers", "rate": "toll_rate × 2"}` | lights in the cove; cheap goods in the back room | plot_forming | lower tariffs, excise raids |
| `policy_offends_spirits` | policy floodgate profit / water rights monopoly | `{"flood": true, "spring_level": "falls"}` | the river rises without rain | feud | repeal, offering |
| `timber_eaters` | lair termite_cathedral within 2 km of settlement | `{"building.condition_decay_mult": 1.5}` | houses sag; posts hollow | shortage | stone footings, burning the mound |
| `wool_magnet` | settlement.stock[cloth] high | `{"cloth_spoil_mult": 1.2}` | holes in every cloak in town | shortage | cedar chests (a trade good), a moth hunt at the lamp-lit crypt |
| `grazing_competition` | biome steppe; herder_settlements > 0 | `{"feud": true}` | burned pasture lines | feud | a grazing treaty |
| `egg_trade` | deed Theft griffin_egg | `{"hunt_thief": true}` | a griffin circling the town where the egg was sold | threat | return the egg |
| `hoard_grows_with_raids` | raid_success True; species_tags ['drake'] | `{"hoard_value": "+ raided luxury stock"}` | tavern estimates of the hoard go up | lost_item | – |
| `lonely_travellers` | party.size 1; road wild | `{"encounter_weight_mult": 2.0, "species": ["huldra", "hag", "nixie"]}` | warnings to travel in company | missing_person | – |
| `drowning_season` | season summer | `{"lure_rate": 1.5, "species_tags": ["water_fey"]}` | mothers keep children from the lake (no gore on children: they simply stay home) | missing_person | – |
| `fey_offended` | deed Vandalism/Trespass at fey lair | `{"curse": "household of the agent", "kinds": ["sour", "ill_luck"]}` | milk soured, cows dry; the offender's luck visibly fails (prices against them) | feud | an apology gift at the ring |
| `neglect_awakens` | site chalk_figure; years_since_scoured >= 7 | `{"wake": "chalk_giant", "faction_legitimacy": -0.1}` | the figure's outline has moved; turf peeled up in a stride | threat | the scouring festival (a build intent the realm can afford or not) |
| `mine_breach` | building.role mine; depth > threshold; or ore_strike injector | `{"spawn": {"species_tags": ["goblinkin", "ooze", "troll", "construct"], "via": "the mine"}}` | miners refuse the lower galleries; goblin torches in the deep | threat | seal the gallery, or make a deal with the tribe |
| `missing_person_wraps` | event missing_person near web_hollow | `{"captive": {"alive_days": 5}}` | a wrapped bundle that moves | missing_person | rescue (Rescue deed) |
| `wreckers_victims` | event Shipwreck caused by wreckers | `{"spawn": {"species": "drowned_dead", "looks": "from the crew Death events"}}` | drowned sailors laid on rocks (gore variants) | threat | bury them; douse the false light |
| `shipwreck_dead` | event Shipwreck | `{"spawn": {"species": "drowned_dead", "chance": 0.4}}` | wet footprints from the sea | threat | – |
| `unrest_outlaws` | settlement.unrest > 0.5; or politics.law_harshness high | `{"recruit_rate": 0.01}` | more wanted posters; a robbed tax wagon | feud | – |
| `lair_cleared_vacuum` | site.kind lair; occupant none; years >= monsters.recolonize_years | `{"claim": "highest habitat-fit species in province, bias to competitor guild"}` | the wolves are gone; now there are goblins in the den; rumours: 'better the wolves we knew' | threat | settle it (a hunting lodge, a shrine) to deny it |

**Chains worth showing in a milestone demo (P1):**

- *Deforestation → beasts → palisade.* A realm's logging policy cuts timber by 25 % (province resource). Wolves and boars are displaced toward the villages (`deforestation_displace`), raids rise, and the village gets a palisade build intent. The leshy starts closing paths (`deforestation_wrath`).
- *War → crows → revenants → warscar.* A battle (Event) draws crows and carrion hounds (`battlefield_feast`, visible for miles). If nobody buries the dead within 30 days and the ground is unconsecrated, revenants rise wearing their regiment's colours (`battlefield_rises`). Returning the battle standard to their town lays them to rest.
- *Famine → rats → plague → ghouls → cult.* Low food security breeds rats in the granary (`famine_vermin`). Illness spreads, plague deaths feed the ghouls (`plague_scavenge`), grief and unrest feed the bone cult (`cult_recruits_despair`), and the town mob burns an innocent herb-woman's hut (`plague_scapegoat`): a fire with NPC remediation.
- *Insult the hearth drake → town fire.* Rob the drake's spoons and it lights the roof (`town_fire_sparks`). Bucket chains form and the town blames you, because the Deed has your name on it.
- *Rob the barrow → wights hunt the thief.* The theft is a Deed with an item ledger (`barrow_robbed`). The wight follows the Info trail to the thief's village. Returning the gold stops it.

---

## 11. Loot and materials

- **121 items** (`loot.json`). Each maps to core goods tags (`food cloth metal military luxury arcane medicine fuel build tool drink`) and, where physical, to a MatterSim material, so gear made from it behaves like it. A drake-scale shield doesn't conduct heat, a wolf-pelt cloak soaks and gets heavy, frost-wyrm scale freezes the water that splashes it, and an ember heart is a forge that needs no coal.

- **27 monster materials** (`materials.json`): `mon_fur`, `mon_hide`, `mon_scale`, `mon_scale_frost`, `mon_chitin`, `mon_bone`, `mon_gravebone`, `mon_web`, `mon_straw`, `mon_linen_wrap`, `mon_peat_skin`, `mon_ectoplasm`, `mon_slime`, `mon_ichor`, `mon_venom`, `mon_blightflesh`, `mon_crystal`, `mon_obsidian`, `mon_ember_core`, `mon_frost_heart`, `mon_feather`, `mon_storm_feather`, `mon_ash_crust`, `mon_fungal`, `mon_vine`, `mon_chalk`, `mon_wax`.

- **Hoards** (45) belong to lairs. **Victims' belongings, stolen tools, magpie hoards, bandit spoils and dragon hoards draw real owners** from Death, Theft and Raid events in the lair's radius. They become unique Items with `owner_of_record`, so returning a dead woman's locket to her daughter is a Gift deed the world remembers (P1, P4).

- **Uses** include armour, weapons and coatings, spell reagents per substance (GAME_PLAN §4.7 reagents), trophies (+fame; collector quirks pay double), bounties (rat tails, wolf pelts), quest items, seeds (a green man's acorn grows a grove) and tools (a wisp in a jar, a kelpie bridle).

- **Gore.** Harvesting is presentation only. At `off` and `low` it is a short inventory action; at `full` the carcass is shown being worked. Humanoids drop belongings, never parts.

---

## 12. Determinism: streams and knobs

| Decision | Stream (registry) | Knobs |
|---|---|---|
| Lair placement at worldgen | `WG_Lairs` (`worldgen.poi`) | `world.dungeon_density`, `monsters.pressure`, `content.dark_places`, `content.whimsy`, `monsters.species_set`, `monsters.undead`, `factions.monster_tribes` |
| Lair growth, brood noise | `MON_LairGrowth` (`monsters.lairs`) | `monsters.pressure`, `monsters.lair_growth` |
| Spawning parties, risings, response spawns | `MON_Spawn` (`monsters.lairs`) | `monsters.pressure`, `monsters.undead`, `monsters.night_bonus`, + `monsters.sim_coupling` (requested) |
| Species pick within a biome table | `MON_Bestiary` (`monsters.lairs`) | `monsters.species_set`, `content.whimsy`, `content.dark_places` |
| Raid due tick and target | `MON_Raid` (`monsters.raids`) | `monsters.raid_rate`, `monsters.night_bonus` |
| Migration decision and destination | `MON_Migrate` (`monsters.raids`) | `monsters.raid_rate` today; `monsters.migration_rate` (requested) |
| Mass migration injector | `INJ_MonsterMigration` (`history.injectors`) | `sim.injector_rate`, `sim.injector_set` |
| Off-screen fights with packs | `POL_Battle` (`combat.autoresolve`) | `combat.autoresolve_variance` |
| Travel encounters with real packs | `TRV_Encounter` (`travel.encounters`) | `travel.encounter_rate` |
| Loot and hoards | `CNT_Loot` (`content.loot`) | `dungeon.loot_richness` |
| Notable monster names | `GEN_Name` (`people.names`), entity = monster Person id | `people.name_style` |
| Monster tribe decisions, bargains, curses | `PPL_Decision` (`people.decisions`) | `sim.dynamism` |
| Individual looks (jitter, marks) | **`CNT_MonsterLook` (requested)** | `content.variety` |
| Hunting and pack target choice at World tier | **`MON_Hunt` (requested)** | `monsters.raid_rate` |
| Sim-response rolls that are not spawns (curse/transform chance) | **`MON_Response` (requested)** | `monsters.sim_coupling` (requested) |
| Bubble AI, swarms, bark choice | `bubble.local` / `combat.local` (LocalRng) | `content.variety`, `combat.difficulty` |

All new arithmetic uses `fx`/`fxl`. The toggle `systems.monsters = false` skips every `MON_*` draw, and the people, economy and politics systems still run: lairs simply don't exist (toggle-matrix rule).

---

## 13. Requests to other owners (not done here)

**Config schema (`data/config/schema.json`).** New knobs:

- `monsters.migration_rate`: float 0–3, default 1.0, advanced: scales MON_Migrate separately from raids.
- `monsters.sim_coupling`: float 0–2, default 1.0, advanced: multiplies every sim_responses magnitude (0 = monsters ignore famine/war/curses).
- `monsters.recolonize_years`: float 0–20, default 3, advanced: how long a cleared lair stays empty.
- `monsters.named_rate`: float 0–3, default 1.0, advanced: rate of notable-monster promotion at lair stage ≥ 3.
- `monsters.brood_pulse`: bool, default true, advanced: spring brood pulse for nest_brood species (needs the P7 monthly lair slice).
- `monsters.harvest_display`: enum auto/inventory_only, default auto: lets players hide carcass work even at gore=full.
- `monsters.growth_cadence`: enum yearly/monthly/session, default monthly: lair growth slice (see §9; monthly keeps the 5 stages moving inside play sessions).

**Stream rule (reconciled 2026-12-10).** Every roll in `sim_responses.json` uses a `MON_*` stream (SIM_CONTRACT §4.4); the 19 rows that named another system's stream now draw on `MON_Response` and keep that system's stream as `handoff_stream` (the other system rolls its own follow-up on its own schedule). Rows that had no knob now use `monsters.sim_coupling`.

**RNG streams (SIM_CONTRACT §4.3, append-only).**

- `MON_Hunt` (0x0906) under `monsters.raids`: World-tier pack prey and target choice for the Hunt order (`ecology.json → hunt`).
- `MON_Response` (0x0907) under `monsters.lairs`, or a new registry `monsters.responses` with knob `monsters.sim_coupling`: non-spawn response rolls (curse chance, transform, haunt chance).
- `CNT_MonsterLook` (0x0B0D; renumbered — 0x0B0B is CNT_Text, 0x0B0C CNT_Loadout, see DESIGN_DATA_INDEX), side `planner`, new registry `monsters.looks` with knob `content.variety`: per-individual body jitter and marks, plan seed from (party id, index) or the notable's Person id.

**SIM_CONTRACT.**
- §8.2: add a monthly sliced lair pass (P7) for growth (default cadence), the brood pulse and migration decisions, and a weekly P6 'stir' pass for player-known lairs; P8 yearly growth is kept only for `monsters.growth_cadence = yearly` and pre-play history.
- §6.9: Site needs `stage` (`u8`, [derived] from population/capacity) and `hoard_value` (`fxl`) for drakes.
- §6.8: Party troops `type` TagId must accept species tokens.
- §6.2: Person `body` must accept monster body tokens for notable monsters, and the HIDDEN_IDENTITY flag is used by shapeshifters.
- §14.2: monster family tokens (`beast undead goblinoid spirit fey aberration giant dragon elemental construct humanoid`; outlaws and cults are `humanoid`), already the `monsters.species_set` options, should be core tokens.

**Biome registry (`data/biomes/*.json monsters[]`).** Until the biomes owner adds these rows, `data/monsters/spawn_rows.json` gives the same species conditional any-biome rows (settlement, dungeon and history conditions) so they spawn now. Rows to add for the new species (weights are suggestions):

- `dire_boar` (beast, lair `wallow`): mixed_forest 2, deepwood 2, birch_hills 1, temperate_meadow 1.
- `crow_murder` (beast, lair `rookery`): warscar 3, temperate_meadow 1, necropolis_plain 2, chalk_downs 1.
- `giant_rat` (beast, lair `rat_warren`): underdeep 3, river_delta 2.
- `rat_king` (beast, lair `rat_warren`): dungeons only / spawned by sim responses.
- `gloom_moth` (beast, lair `moth_roost`): witchwood 2, fungal_forest 1, deepwood 1, underdeep 1.
- `hearth_drake` (dragon, lair `chimney`): temperate_meadow 1, birch_hills 1, chalk_downs 1.
- `restless_ghost` (spirit, lair `haunt`): necropolis_plain 2, witchwood 1, warscar 1.
- `mimic` (aberration, lair `dungeon_room`): underdeep 1.
- `bone_cult` (humanoid, lair `necromancer_tower`): necropolis_plain 2, badlands 1, blighted_land 1.

**SPEC MatterSim.** No new physics is needed. All hooks compile to existing ops (`add_heat`, `paint`, `discharge`, sanctity field, materials with `corrosive`/`brittle`/`emit_temp`). The monster materials only need registering in the theme material table.

---

## 14. Milestone path

- **M5 Bestiary v1 (6 species, GAME_PLAN §6; reconciled 2026-12-10 for the tone pillar).** Core set: `wolf` (pack_hunter, fire-shy), `goblin_tribe` (a faction with culture, plus the existing GoblinPriestBuilder), `skeleton` (existing SkeletonBuilder, sanctity, crush-weak), `giant_spider` (webs as MatterSim material: **the MatterSim-exploiting monster**), `hearth_drake` (**whimsical**: a cat-sized drake nesting in a warm chimney that starts town fires, showing owner decision 8: fire, bucket chains, blame, rebuild) and `restless_ghost` (**dark place with a warm human detail**: a murder house haunt that wants one specific thing found, quest-ready). Stretch: `giant_rat` (existing CritterModels.rat; famine and abandonment) and `ooze` (corrodes armour, splits on cut damage). Wolf/rat/skeleton/spider alone hit neither half of P-tone; the drake and the ghost are the two most story-generating species in the catalogue. Each needs its lair kind, stage dressing, 2 sim responses and a contact sheet.

- **M7 and M8.** Tribes as factions with diplomacy; migrations; 12 biomes' monster tables; notable monsters.

- **M9.** Drakes and wyrms (breath as MatterSim cones), directional combat against big bodies (body zones: hamstring giants).

- **Exit checks.** Soak tests confirm that monster pressure stays in band: lairs per province, raids per settlement-year, undead share vs `monsters.undead`. Every sim response fires at least once in 200 years × 20 seeds. A contact sheet shows every species at noon and at night beside a villager for scale.

---

## 15. Open questions (owner or lead)

1. Should players be able to tame or befriend some monsters (griffin chick, kelpie bridle, hearth drake)? The data supports it; the systems are post-M10.
2. Werewolf infection for the player is a Situation by default. Should it be toggleable, given that it changes play heavily?
3. Goblin tribes taking over abandoned villages turns them into settlements owned by a MonsterTribe faction. Is the player allowed to trade, live and hold property there? This leans toward yes (P2).

## Reconciliation notes (2026-12-10)

- `materials.json` keys now match `MatterSim.define_material` (`ignite`, `melt`, `freeze`; the `*_temp` spellings were silently ignored, so webs, straw, fur and wax never burned). Densities are in g/cm³ like the base set.
- `weak`/`resist` are keyed on damage types (`cut`, `pierce`, `crush`) and substances, not weapon families, so COMBAT's `blunt` split works: maces and mauls smash skeletons, axes do not.
- Outlaw and cult species are family `humanoid`, so `monsters.species_set` can switch them off.
- Tribe numbers moved to `data/monsters/tribes.json`; goblins use the culture file `data/cultures/goblin_warren.json` (one set of trait means).
- `spawn_rows.json` gives the 9 settlement/dungeon species (giant_rat, rat_king, hearth_drake, restless_ghost, crow_murder, gloom_moth, dire_boar, mimic, bone_cult) conditional any-biome rows so they can spawn.
- M5 core set swaps in `hearth_drake` and `restless_ghost` for `ooze` and `giant_rat` (tone pillar).
- Lair growth runs monthly with a weekly stir for lairs the player knows, and stage changes are heralded (§9).
- The policy trigger uses the registry tag `tolls` (data/cultures/_shared.json); species tags `goblinkin`/`horse_folk` became core tribe ids.

