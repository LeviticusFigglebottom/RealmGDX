# Design-data index: quests, dialogue, cultures, magic, combat, monsters

Status: reconciled 2026-12-10. This file has four jobs:
- list what the design-data track contains;
- name the single owner of each shared idea;
- show how the six systems feed each other;
- hand the lead **one consolidated list** of the knobs, RNG streams, contract kinds and fields that must be added to
  `data/config/schema.json` / CONFIG_SCHEMA and SIM_CONTRACT.

Nothing here edits those registries.

All 141 JSON files in the six areas and their theme pack folders parse with `python -I`.

---

## 1. What exists

| Area | Design doc | Core data (`data/<area>/`) | Theme pack (`data/themes/fantasy/<area>/`) | Headline content |
|---|---|---|---|---|
| Quests | `docs/QUESTS.md` | 11 files | nouns, text_kinds, text_templates, text_consequences | 13 contract Situation kinds + 1 requested (`opportunity`); 6 M4 quest kinds; 30 story + 9 dark templates; 22 approaches; 74 consequence rows (70 with callbacks); director with arrival mode |
| Dialogue | `docs/DIALOGUE.md` | 9 files | 14 grammar files | ~600 symbols; the **canonical deed-judgement table** (32 deed kinds); town said-set; fragment floor of 8 |
| Cultures | `docs/CULTURES.md` | 11 cultures + `_shared`, `_religion`, `_myth`, `_eras`, `_observances`, `_settlement_identity` | 11 cultures + `_religion`, `_myth`, `_eras`, `_observances` | **policy tag registry**; holidays plus weekly minor observances; settlement identity layer; pantheons, myths, eras |
| Magic | `docs/MAGIC.md` | 19 files | 8 files | 9 schools-as-substances; 68 spells; composer; guild Situations; **one legality model** |
| Combat | `docs/COMBAT.md` | 20 files | 5 files | 8 families (blunt and thrown requested); 41 weapons; stances and personalities; **canonical defeat outcomes**; gore levels |
| Monsters | `docs/MONSTERS.md` | 13 files (new: `tribes.json`, `spawn_rows.json`) | 5 files | 39 archetypes; 106 species; 83 lairs; 121 items; 27 materials; 79 sim responses |
| Surfacing | `docs/SURFACING.md` | 1 file (`data/surfacing/channels.json`) | via dialogue/quests theme packs | 209 entries mapping every DeedKind, Situation stage and EventKind to 9 player-facing channels + urgency (`tools/surfacing_lint`) |

## 2. Single owners of shared ideas

Every one of these used to be defined two or three times. Each now has exactly one owner, and the other files refer to it.

| Idea | Canonical file | Consumers |
|---|---|---|
| Deed judgement (what NPCs *say* and how opinion *moves*) | `data/dialogue/deed_surfacing.json → judgement` | `quests/approaches.json` (judged via its `deeds`; trait weights removed), `combat/defeat.json` (yield/finish flags), `magic/legality.json` (`npc_penalty` scales `IllegalCasting`), companion approval. It covers 32 deed kinds (22 contract + 10 requested) and 5 flags. |
| Defeat outcomes | `data/combat/defeat.json → outcomes[].situation_kind` | `quests/job_sources.json` (reference only) |
| Policy tags | `data/cultures/_shared.json → policy_tags` (`magic_ban` and `alms` added) | dialogue grammars, monsters `sim_responses`, magic legality |
| Magic law | Regime: culture `magic_law.substances` / policy tag / world knob. Class: `data/magic/legality.json → resolution` | cultures, dialogue proclamations |
| Witch hunts | `MAG_WitchHunt` / `magic.witch_hunts` opening `witch_trial` (`magic/guilds.json`) | `quests/dark_templates.json witch_hunt` is only a frame for it |
| Goblin culture | `data/cultures/goblin_warren.json` | `data/monsters/tribes.json` (`culture_ref`); the theme `tribes.json` holds nouns only |
| Chronicler slant | knob `history.chronicler_bias` | dialogue documents (`dialogue.chronicler_bias` merged into it) |
| Situation text | giver's ask: `themes/.../dialogue/request.json request.kind.*`; rumours, barks and notices by stage: `themes/.../quests/text_kinds.json`; beat lines: `themes/.../quests/text_templates.json` | `request.beat.<quest template id>` uses quest ids exactly |
| Monster weakness keys | damage types `cut / pierce / crush` (combat `weapons.json` swing, thrust, bash) plus substances | monsters `species.json`, `archetypes.json` |
| Cross-area Situations | `data/quests/situation_kinds.json → cross_area_subkinds` | magic guilds, monster lairs, combat duels and defeats |

## 3. Causal map

```
             ┌──────────── CULTURES ─────────────┐
             │ traits, law, policy tags, faiths, │
             │ holidays + weekly observances,    │
             │ settlement identity, magic_law    │
             └─┬───────────┬──────────┬──────────┘
   trait means │   regime  │  calendar│ epithets / naming
               ▼           ▼          ▼
 COMBAT ◄── people ──► MAGIC      QUESTS ◄──────── MONSTERS
 stances by   (8 traits)  casts →    Situations ◄─ lair stage, raids,
 personality              MatterSim  (13+1 kinds)   sim_responses (MON_*),
   │ Deeds:               │ Deeds:    │ frames,      named notables,
   │ Kill/Defeat/Yield/   │ Arson,    │ approaches   loot from real victims
   │ Spared + flags       │ Bewitch,  │ (deeds),        ▲      │
   ▼                      │ Illegal-  │ clocks,         │      │ fire, corpses,
 defeat.json ─situation_kind─►        │ callbacks       │      │ abandonment
   (robbed→lost_item,     ▼           ▼                 │      ▼
    captured→missing_person)  DEEDS + EVENTS (Chronicle, blame slots) ──► world state
                              │                                           (prices, fire,
                              ▼                                            sanctity, unrest)
                  canonical JUDGEMENT table (dialogue) ── opinion / reputation
                              │                                │
                              ▼                                ▼
               DIALOGUE: rumours that distort and name sources, barks,
               books (history.chronicler_bias), proclamations, "Why?"
               ─► the player learns rules from what NPCs say and do (P3)
```

Read it as a set of loops:
- A cultural regime makes a cast a crime.
- The crime is a Deed.
- The Deed is judged in one table.
- That judgement both moves opinion and picks the words people use.
- The words reach a witch-finder, and `MAG_WitchHunt` opens a Situation that quests frame.
- The resolved Situation writes a consequence row.
- The row schedules a callback with a real person.
- The settlement's identity can change to "known for" what you did.

Monsters enter the loop through world state: their lair stages are visible and heralded, their raids drive shortages and fires, and their notables get epithets from the culture that suffered them.

## 4. What the reconciliation changed

Numbers refer to the consistency review; "Fun" refers to the fun critique.

1. **Stream constant collisions** (#1). Renumbered in the docs; the final table is in §5.2.
2. **Monster materials** (#2). In `materials.json`:
   - `ignite_temp/melt_temp/freeze_temp` became `ignite/melt/freeze`, so webs, straw, fur and wax burn again;
   - density changed from kg/m³ to g/cm³;
   - `mon_ectoplasm` is now a gas at 0.0011.
3. **Foreign streams in monster `sim_responses`** (#3). The 19 rules now use `MON_Response` and keep the other system's stream as `handoff_stream`. The 18 null knobs became `monsters.sim_coupling`.
4. **Judgement tables** (#4, S3).
   - The canonical table gained Accuse, Recruit, Escort, Mediate, Inform, Betray, Bewitch, IllegalCasting, Defeat and Yield, plus flags `dishonour`, `false_accusation`, `aiding_fugitive`, `public` and `self_defence`.
   - Approach `judges` were removed. Consequence `opinion[].judges` became `temper`, which records how the affected person feels about the outcome and is not a deed judgement.
5. **Defeat** (#5, S3).
   - Combat is canonical.
   - `captured` → `missing_person` with subject = player.
   - `rescued` → a life-debt Bond plus a callback.
   - `none` is a fixed brawl result, so the schema set needs no change.
6. **Goblin culture defined twice; tribes** (#6). The numbers moved to core `monsters/tribes.json`:
   - goblins → the goblin_warren culture;
   - outlaws and cults → `recruit_bias` over locals, who keep their birth culture;
   - centaurs → steppe_riders plus a `trait_shift`.
7. **Blunt split** (#7). `weak`/`resist` were rekeyed to damage types, and hooks such as `unless: heavy` became `crush`.
8. **Skill and school ids** (#8). Quest approaches use `skill.magic.<substance>` and the 8 combat skill ids. The count needs a decision (§6).
9. **Policy tags** (#9). Dialogue `toll/tithe/harsh_justice` became `tolls/tithes/public_execution`; `magic_ban` and `alms` were added to the registry; monsters `policy.tariff` became tag `tolls` with a `toll_rate` payload.
10. **One magic-law model** (#10), as described in §2.
11. **Witch hunts** (#11). One source. A scapegoating trigger was added, so innocent people can be tried.
12. **Duplicate chronicler knobs** (#12). Merged into `history.chronicler_bias`.
13. **Quest text alignment** (#13).
    - Beat ids now match quest template ids. Ten more beat symbols were added; templates without one fall back to `text_templates`.
    - `request.deadline_named` and `request.giver_pleads` were created (8 forms each), and `clocks.json` points at them.
    - The ownership split is in §2.
14. **Quests now listen to the other systems** (#14). `emitted_by` lists magic, monster, combat and culture sources, and 13 cross-area subkinds are registered.
15. **Fields outside the contract** (#15). Culture holidays use the `Death` event with a rank condition instead of `NotableDeath`. Monster notables take a real culture: the culture of the settlement that suffered them most, which also names them. Monster triggers and the events Flood and Shipwreck are in the requests in §5.
16. **Theme nouns in core files** (#16).
    - Light kinds became `SPELL_HEAT/CHARGE/HOLY/PROFANE`.
    - Culture core keys changed: `church_bell` etc. became alarm sound kinds (`bell`, `horn`, `drum`, `voice`, `pipes`, `anvil`, `visual_signal`), with the noun moved to the theme as `fire_customs_text`; `cage_on_a_pole` → `hanging_cage`; `witch_bottle_curse` → `curse_token`; `fine_in_horses` → `fine_in_livestock`.
    - `wpn.heavy.bearded_axe` → `wpn.heavy.axe`.
    - Family `human` → `humanoid`, so `species_set` can switch bandits off.
    - Species tags `goblinkin`/`horse_folk` became tribe ids, and `pirate_raid_mult` became `raid_mult` + species.
    - Accepted policy: species, item, lair and generic weapon-shape ids are stable content **tokens**, like biome ids. Display names live only in the theme. The lint should check that each token has a theme entry, not that it is free of nouns.
17. **Species with no biome rows** (#17). `monsters/spawn_rows.json` gives the 9 settlement and dungeon species conditional any-biome rows.
18. **Unused streams** (#18). `MAG_Lore` is now named in `progression.json` and `MON_Hunt` in `ecology.json → hunt`. `QST_Fill` was withdrawn.
19. **`strongest_claim` succession** (#20). Marked v2; until then its weight folds into elective.
20. **`PeaceMade` requested twice** (#21). Now requested once (§5.3).
21. **Fun S1, clocks the player can't perceive.**
    - Lair growth is monthly by default, with a weekly stir for lairs the player knows and heralded stage changes.
    - Weekly or fortnightly minor observances run per settlement.
    - The start date is biased to 1–3 days before a core holiday, with a start-season choice.
    - History-scale fields are marked as backstory surfaces in the CULTURES P3 ledger.
22. **Fun S1, the first two hours.**
    - The director has an arrival mode, and a start picker guarantees a loud notable, a boiling Situation, a dark POI in sight, a physics toy and a personal tie.
    - Proto-companions arrive before M7 through the rescuer callback, the life-debt bandit and the `rival_helped` callback.
23. **Fun S2.**
    - Settlement identity layer, with a contact-sheet gate.
    - Fragment floor of 8: guard patrol barks went from 6 to 16, hawker from 6 to 12, the frequent `request.kind.*` from 3 to 8, and `request.offer` from 2 to 8. Every Situation rumour stage has at least 3 lines (at least 4 for the frequent kinds).
    - Town-wide said-set.
    - Callbacks on 70 of 74 consequence rows.
    - Five cross-area templates: named-beast bounty, contest champion, treasure rumour, Misrule crime wave and Bargain Night vanishing.
    - A lure kind, `opportunity`.
    - M5 bestiary: hearth_drake and restless_ghost promoted to core; ooze and giant_rat demoted to stretch.
24. **Fun S3, tells for hidden depth.**
    - A journal line for shared credit.
    - A visible tug-of-war for mediation.
    - A Will-cost preview and a ley shimmer.
    - Staged monster-vs-monster fights near roads.
    - Readable stance silhouettes.
    - Approaches tagged `live_from` by milestone.
25. **Dialogue voice tags.** `hot`, `calm`, `cruel`, `fickle` and `content` were used in lines but were not in `tag_set`. They have been added, with pole multipliers.

## 5. Consolidated requests for the lead

Do not add any of these piecemeal. Apply them in one integration pass by one owner, in the order of §5.2, then §5.3, then §5.1.

### 5.1 Config knobs (`schema.json` / CONFIG_SCHEMA)

| Key | Type, default, range | Tier | Requested by |
|---|---|---|---|
| `quests.reward_scale` | float 1.0, 0.25–3.0 | advanced | QUESTS |
| `quests.complication_rate` | float 1.0, 0.0–2.0 | advanced | QUESTS |
| `quests.callback_rate` | float 1.0, 0.0–2.0 | advanced | reconciliation (QST_Callback) |
| `quests.lure_rate` | float 1.0, 0.0–2.0 | advanced | reconciliation (`opportunity` kind) |
| `quests.opening_hook` | bool true | basic | reconciliation (arrival start picker) |
| `quests.arrival_director_days` | int 2, 0–5 | advanced | reconciliation |
| `dialogue.verbosity` | enum terse/normal/chatty, normal, **live** | basic | DIALOGUE |
| `dialogue.variety` | float 1.0, 0–2 | advanced | DIALOGUE |
| `dialogue.quirk_tics` | float 1.0, 0–2 | advanced | DIALOGUE |
| `dialogue.deed_talk` | float 1.0, 0–3 | advanced | DIALOGUE |
| `dialogue.bark_rate` | float 1.0, 0–3, **live** | advanced | DIALOGUE |
| `dialogue.persuasion_difficulty` | float 1.0, 0.25–3 | advanced | DIALOGUE |
| `history.chronicler_bias` | float 1.0, 0–2 | advanced | CULTURES (replaces `dialogue.chronicler_bias`) |
| `history.era_min_years` | int 5, 1–30 | advanced | CULTURES |
| `culture.enabled` | set of culture ids, all `people` | advanced | CULTURES |
| `culture.weights` | map 0–8, {} | advanced | CULTURES |
| `culture.lore_variety` | float 1.0, 0–2 | advanced | CULTURES |
| `culture.holiday_density` | float 1.0, 0–2 | advanced | CULTURES |
| `culture.border_blend` | float 0.25, 0–1 | advanced | CULTURES |
| `culture.minor_observances` | float 1.0, 0–2 | advanced | reconciliation |
| `settlement.identity_strength` | float 1.0, 0–2 | advanced | reconciliation |
| `start.near_holiday_days` | int 2, 0–10 | basic | reconciliation |
| `start.season` | enum spring/summer/autumn/winter/random, random | basic | reconciliation |
| `magic.schools` (change) | options → core ids `heat cold charge water earth rot sanctity mind air` | advanced | MAGIC (default: see §6.2) |
| `magic.cost_scale`, `magic.will_regen`, `magic.learning_speed` | float 1.0 (0.25–3 / 0.25–4 / 0.25–4) | advanced | MAGIC |
| `magic.spellmaking` | enum free/tutor_only/off, free | advanced | MAGIC |
| `magic.mind_spells`, `magic.profane` | bool true | advanced | MAGIC |
| `magic.lore_density`, `magic.guild_politics`, `magic.witch_hunts`, `magic.ley_density` | float 1.0, 0–3 | advanced | MAGIC (`witch_hunts` is the only witch-hunt knob) |
| `magic.cast_variance` | float 1.0, 0–2 | advanced | MAGIC |
| `magic.cells_per_second`, `magic.npc_cast_budget`, `magic.burning_cells_cap` | int 60000 / 4 / 6000 | hidden (perf) | MAGIC |
| `combat.arms_level` | float 1.0, 0–2 | advanced | COMBAT |
| `combat.wounds` | enum off/rare/normal/harsh, normal | advanced | COMBAT |
| `combat.npc_mercy` | float 1.0, 0–2 | advanced | COMBAT |
| `combat.max_attackers` | int 0 (= from difficulty), 0–8 | advanced | COMBAT |
| `combat.durability` | enum off/light/full, full | advanced | COMBAT |
| `combat.helmet_vision` | bool true, **live** | advanced | COMBAT |
| `monsters.migration_rate` | float 1.0, 0–3 | advanced | MONSTERS |
| `monsters.sim_coupling` | float 1.0, 0–2 | advanced | MONSTERS (now the knob of every formerly null `sim_responses` row) |
| `monsters.recolonize_years` | float 3, 0–20 | advanced | MONSTERS |
| `monsters.named_rate` | float 1.0, 0–3 | advanced | MONSTERS |
| `monsters.brood_pulse` | bool true | advanced | MONSTERS |
| `monsters.harvest_display` | enum auto/inventory_only, auto | advanced | MONSTERS |
| `monsters.growth_cadence` | enum yearly/monthly/session, monthly | advanced | reconciliation |

**read_by additions:**
- `content.dark_events` → `worldgen` and `chronicle.quests`.
- `dialogue` and `content.text` → read `content.gore`, `politics.law_harshness` and `chronicle.importance_threshold`; `dialogue` also reads `content.whimsy`.
- `combat.defeat` gains the knobs `combat.wounds` and `combat.npc_mercy`.
- `bubble.local` gains `dialogue.bark_rate`.

### 5.2 RNG streams (SIM_CONTRACT §4.3 constants + `rng_streams[]`), final numbering

| Constant | Registry entry | Side | Knobs | Use |
|---|---|---|---|---|
| `WG_Faiths` **0x010E** | `worldgen.lore` | sim | `culture.lore_variety`, `people.faith_diversity` | pantheons |
| `WG_Myth` **0x010F** | `worldgen.lore` | sim | `culture.lore_variety` | world myth |
| `WG_Calendar` **0x0110** | `worldgen.lore` | sim | `culture.holiday_density`, `culture.minor_observances` | non-core holidays; per-settlement observances |
| `WG_Ley` **0x0111** | `worldgen.ley` (new) | sim | `magic.ley_density`, `magic.prevalence` | ley nodes (renumbered from 0x010E) |
| `GEN_EraName` **0x020A** | `history.eras` (new) | sim | `history.era_min_years`, `history.chronicler_bias` | era names (a history domain would fit better; nothing depends on the constant) |
| `MON_Hunt` **0x0906** | `monsters.raids` | sim | `monsters.raid_rate` | Hunt-order prey and target |
| `MON_Response` **0x0907** | `monsters.responses` (new) | sim | `monsters.sim_coupling` | all non-spawn `sim_responses` rolls |
| `QST_Complication` **0x0A07** | `quests.complications` (new) | sim | `quests.complication_rate` | complications |
| `QST_Callback` **0x0A08** | `quests.callbacks` (new) | sim | `quests.callback_rate` | delayed consequence callbacks (`QST_Fill` withdrawn) |
| `CNT_Text` **0x0B0B** | `content.text` (new) | planner | `history.chronicler_bias`, `content.variety` | books, notices, ballads |
| `CNT_Loadout` **0x0B0C** | `combat.loadout` (new) | planner | `combat.arms_level`, `content.variety` | NPC weapons and armour (renumbered) |
| `CNT_MonsterLook` **0x0B0D** | `monsters.looks` (new) | planner | `content.variety` | per-individual monster jitter and marks (renumbered) |
| `CNT_SettlementIdentity` **0x0B0E** | `content.settlement_identity` (new) | planner | `settlement.identity_strength` | identity-slot tie-breaks |
| `MAG_Aptitude` **0x0D04** | `magic.aptitude` | sim | `magic.prevalence`, `people.talent_spread` | caster aptitude |
| `MAG_Lore` **0x0D05** | `magic.lore` | sim | `magic.prevalence`, `magic.lore_density` | tutor and tome contents |
| `MAG_Guild` **0x0D06** | `magic.guilds` | sim | `magic.guild_politics`, `magic.prevalence` | guild Situations |
| `MAG_WitchHunt` **0x0D07** | `magic.witch_hunts` | sim | `magic.witch_hunts`, `magic.legality`, `politics.law_harshness` | the only witch-trial source |
| — | `dialogue.lines`, `dialogue.persuasion`, `magic.local` | local | see DIALOGUE / MAGIC | Bubble-only |

**Key conventions used by new draws:**
- `GEN_Background` key 1: start date and season.
- `QST_Director` key 0: arrival start picker.
- `MON_LairGrowth` key = month index during play, key = year in epoch history.
- `MON_LairGrowth` key = week: the stir pass.

### 5.3 SIM_CONTRACT kinds, tokens and fields

**Deed kinds** (append; all ten are judged in the canonical table):
- Quests: `Accuse`, `Recruit`, `Escort`, `Mediate`, `Inform`, `Betray`.
- Magic: `Bewitch`, `IllegalCasting`.
- Combat: `Defeat`, `Yield`.

**Event kinds** (append; each name appears here once):
- Fixes to the existing list: `FireFought` and `FirebreakCut` are named in §12 but missing from §6.12.
- Quests: `SituationClosed`, `SiteCleared`, `Seizure`, `Famine`, `ThreatEscalated`, `CaravanRecovered`, `CaravanLost`, `Reconciled`, `Judgement`, `FeudEscalated`, `DebtForgiven`, `DebtCollected`, `MissingPresumedDead`, `Pardon`, `Riot`, `PlagueEnded`, `FactionDissolved`, `Purge`, `Rite`, `Burial`, `Expulsion`, `ContestWon`. Quests' `Policy(subkind)` uses the dialogue kinds below.
- Dialogue: `PeaceMade` (also used by CULTURES), `PolicyEnacted`, `PolicyRepealed`, `BountyPosted`, `ExecutionScheduled`, `Harvest`.
- Cultures: `EraBegan`, `EraEnded`.
- Magic: `GuildSchism`, `LicenceIssued`, `LicenceRevoked`, `WitchTrial`, `TomeFound`, `SpellDiscovered` (player only).
- Combat: `Duel`, `Brawl`, `Rout`.
- Monsters: `MonsterRaid`, `Flood`, `Shipwreck`.
- If the list must stay short, the quest outcome kinds can become `SituationClosed` subkinds.

**Situation kinds:**
- Append `opportunity` (core_index 13), with subkinds treasure_rumour, contest, unexplored_ruin, pilgrimage and bounty.
- The Situation row also gains:
  - `subkind: TagId`, for the cross-area subkinds such as `witch_trial`, `licensing_raid` and `lair_threat`;
  - `strikes: u8`;
  - `ladder: u8`.

**Rows and fields:**
- Quest: `variant: u8`, `credit: u8`, and a `QuestPredicate[≤4]` side list.
- Site:
  - `stage: u8` [derived] and `hoard_value: fxl` (monsters);
  - an abstract `sanctity: fx` (quests);
  - `last_entered_tick` (for `unexplored_ruin`).
- Party: troops `type` accepts species tokens.
- Person:
  - `body` accepts monster body tokens;
  - the `HIDDEN_IDENTITY` flag;
  - `wounds` as 16 bits (meanings in `combat/hit_zones.json`).
- `NameRef`: `lineage_seed`, `parent_seed`. This changes the state hash, so **bump the contract version**.
- Faction: `faith_patron: u16` (M7).
- Inbox command `LearnFact {holder, event, source, confidence, distortion}`.
- `[local]` BUBL state:
  - per-person said-set;
  - per-settlement town said-set, a 256-entry ring cleared at dawn.

**Predicate and trigger accessors.** All are derived from existing state; none needs a stored field unless noted.
- Quests:
  - `settlement.stock` in days of demand;
  - `debt.balance` (bond payload);
  - `event.exists`.
- Monsters:
  - `settlement.plague`, `.livestock`, `.farm_share`, `.fish_production`, `.has_role(role)`;
  - `household.wealth` band;
  - `army.morale`;
  - `faction.at_war`;
  - `building.hearth_cold_days`;
  - `route.traffic`;
  - the policy payload `toll_rate`.

**Tokens (§14.2, append-only):**
- weapon families `blunt` and `thrown`;
- substance `air`;
- goods tag `reagent`;
- monster family tokens = the `monsters.species_set` options (`human` is gone; use `humanoid`);
- light kinds `SPELL_HEAT`, `SPELL_CHARGE`, `SPELL_HOLY`, `SPELL_PROFANE` (STYLE_RULES §5.1 `LOOK`);
- succession `strongest_claim` is v2 only.

**Tick schedule (§8.2):**
- P7 monthly sliced lair pass for growth (the default cadence), brood and migration decisions;
- P6 weekly stir pass for lairs the player knows;
- P8 yearly growth only when `monsters.growth_cadence = yearly` and in epoch history.

**MatterSim / base materials:**
- Register the 27 monster materials. Their keys now match `define_material`.
- Base links: `iron.corrode_into = rust`; `wood`, `thatch` and `foliage` corrode into `mulch`; stone `resist` 0.9; glass `resist` 0.95.
- Ops `paint_phase` and `damage_integrity` (M9) and `push_gas` (air, later).

## 6. Decisions the lead should make

1. **Skill list (~18, GAME_PLAN §4.9).** Recommendation:
   - 6 weapon skills: `blade`, `short`, `heavy`, `polearm`, `ranged`, `unarmed`. Keep the 8 families: `blunt` trains `heavy` and `thrown` trains `ranged` (COMBAT §2 fallback).
   - 6 v1 magic skills: `skill.magic.heat`, `cold`, `charge`, `water`, `earth`, `sanctity`. `rot`, `mind` and `air` sit behind `magic.schools` from M9.
   - 7 general skills: athletics, stealth, speech, trade, craft, lore, riding.

   That is **19** in total. The quest approaches already use only these ids, plus `might` and `presence`, which should be attributes, not skills.
2. **`magic.schools` default.** Change it to the 6 core ids above, so that Tide gets its school and Sanctity has one name.
3. **Centaur culture.** Either CULTURES writes `centaur_herd.json` (catalogue rollout), or the `steppe_riders` + `trait_shift` stand-in in `monsters/tribes.json` stays.
4. **Opening owner.** Assign a `docs/OPENING.md` owner for backgrounds, the arrival script and a "first 10 minutes" gate test. The data hooks already exist:
   - `quests/director.json → arrival`;
   - `cultures/_observances.json → start_bias`;
   - `GEN_Background`.
5. **The `opportunity` Situation kind.** Accept it, or keep the fallback mapping in `situation_kinds.json → opportunity_note`.
6. **Content-id policy.** Species, item, lair and weapon-shape ids are tokens (§4 item 16). Confirm, so the theme-noun lint can be written against that rule.

## 7. Lint rules to add (`tools/config_lint.py`)

**Registries and streams**
- Unique stream constants across all docs and `schema.json`.
- Every `stream` in data names a registered constant or registry entry. Monster `sim_responses` streams start with `MON_`.
- Every policy tag used anywhere is in `cultures/_shared.json → policy_tags`.

**Judgement**
- No trait-weight `judges` maps outside `dialogue/deed_surfacing.json → judgement`.
- Every Deed kind used in data has a row in that table.

**Material and monster keys**
- Material keys are exactly `MatterSim.define_material` keys. Density must be below 25 (g/cm³).
- `weak`/`resist` keys are substances, damage types or special tags, never weapon families.
- Every species has a biome row or a `spawn_rows.json` row.

**Text**
- `request.beat.<id>` ids exist in the quest templates.
- Clock surfaces name existing symbols.
- Fragment floor: at least 8 forms for frequently heard symbols.
- Voice tags are in `voice.json → tag_set`.

**Cross-file consistency**
- Defeat outcomes only in `combat/defeat.json`. Every `situation_kind` is a contract kind, or `opportunity` once it is accepted.
- No `trait_means` or `proportions` in theme pack files.
- Contact-sheet gate: no two settlement identity sentences in a generated valley may match.

## 8. Known remaining debt

These items were left alone on purpose.
- Several species and items still use noun-like ids, such as `wolf_pelt` and the palette group `wolfgrey`. They fall under the token policy above.
- Monster sim-response `visible` strings and some core `doc` and `dev_note` strings contain fantasy nouns. They are documentation only; loaders ignore them.
- `rumour.situation` frames in dialogue and the quest `text_kinds` rumour pools overlap in places. The ownership rule in §2 resolves which one is used, but a later pass could thin the dialogue frames.
- Callback `what` texts are design prose. The theme lines for them belong in `themes/fantasy/quests/text_consequences.json`, which is the next content pass.

## 9. Is more parallel design work the bottleneck?

No. The bottleneck is the registry integration in §5: about 45 knobs, 17 stream constants, 10 Deed kinds, about 45 Event kinds, one Situation kind and about 20 contract fields, all now free of conflicts. One owner should apply them in one pass, in this order:
1. stream numbering (§5.2);
2. the contract kinds and fields (§5.3), with a version bump for `NameRef`;
3. the schema knobs (§5.1);
4. the lint rules (§7), which keep the six areas consistent from then on.

Only after that should code for any of these areas start, beginning with the M4 subset: quests, dialogue and the hearthfolk culture.

More design agents would add requests faster than the registry can absorb them. The useful parallel work after integration is content depth inside the agreed shapes:
- text_consequences lines for the callbacks;
- `request.beat` lines for the remaining quest templates;
- observance lines for every culture;
- the centaur culture file;
- M5 contact sheets for the six core monsters.

## 6a. Lead decisions (2026-12-10)
1. Skills: 19, as recommended. `might` and `presence` are attributes, not skills.
2. `magic.schools` defaults to the 6 core ids: heat, cold, charge, water, earth, sanctity. Rot, mind and air come in at M9.
3. Centaurs: keep the `steppe_riders` + `trait_shift` stand-in for now. `centaur_herd.json` comes with the culture catalogue rollout.
4. Opening: `docs/OPENING.md` (backgrounds, the arrival script and a "first 10 minutes" gate test) is owned by the M2 workflow.
5. The `opportunity` Situation kind is accepted.
6. Species, item, lair and weapon-shape ids are stable tokens; display names live in the theme. Lint them on that basis.
7. The §5 registry requests are applied in ONE integration pass to SIM_CONTRACT, CONFIG_SCHEMA and schema.json. That pass runs after M1 Track S and the structures/crafting/gaps workflow land, so the contract isn't changed under code that is still being written.
