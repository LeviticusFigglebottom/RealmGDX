# B2 part 3: companions as a life in the walked valley (cloud X)

Branch `claude/cloud-x-companions`. The CompanionParty model (M7 1.3) and the war band (P5) already existed. This part
puts them in the world: people you can ask in town, words for what they think, a fire to camp at, a weapon to hand
over, and leaving or dying with words. It adds no AI and no parallel model. The bodies are `ValleyWarBand`'s, the
approval is `CompanionParty`'s, and the time is the valley's own clock.

## What the player now meets

| What | Before (REACH.md) | After |
| --- | --- | --- |
| Recruiting | P: a Ledger button | **W**: six catalog companions wait in town (the training yard, the square, the Flagon's door, the granary). `[E] Ask <name> to join you` opens their card with their words and terms: a price, clean hands, or standing with the realm. Pressing "Take them on" either takes them on or gets a spoken refusal with the reason: price, crime, standing, party full, walked out, or dead |
| Following and fighting | W (muster at the rail) | **W**: whoever joins is mustered into the war band at once and their body steps off from where they stood (band member id = companion id). If the band is full of hired swords, they wait at the rail |
| Opinions of your deeds | W, silent | **W, spoken**: every line `CompanionParty.apply_deed` writes is spoken. It shows as a bark over the speaker and a toast that names them (`Ser Alden of Oakhaven: "You stain both our names..."`). Strained adds a warning; loyal names the perk. The valley's own deeds (`ValleyDeeds.deed_recorded`: theft at a stall, gifts, mercy, arson elsewhere) are judged here. The Chronicle's signature deeds (burning the granary, raiding or escorting a caravan) are judged by `perform_deed`, as before |
| Camp and banter | H | **W**: E on a follower, then "Make camp here for the night". This works in the evening or at night (18:00-05:00), outdoors. You light a fire, the party rests (the band heals, morale gets `campfire_rest`), `trigger_camp_banter` speaks, and the valley's clock runs to first light (`ValleyOrientation.sleep_until_morning`). Approval rises by +3 for each companion, once a night, and never past 50 |
| Gear | - | **W**: E on a follower, then "Give a weapon". This lists your melee weapons in the item ledger. The companion's body is rebuilt with the weapon's archetype in hand, so it swings with that weapon's family (two-handed counts as heavy). Damage scales with the weapon's swing and quality, held within 0.75x to 1.4x of their own kit. You can take it back on the same card |
| Orders | W (warband_* keys) | also on the card: Follow me / Hold here (the band's shout plus `companion_order`) |
| Leaving | W, silent | **W, spoken**: a walk-out at `broken`, or "Part ways" on the card, gives a parting line. The body leaves the band and walks away for 12 s, and a lent weapon is left behind with a line. A companion you sent away waits at their place again. One who walked out does not return |
| Dying | W (`fell_in_battle` = dismissed, could be rehired) | **W**: `ValleyWarBand._member_fell` now calls `CompanionParty.resolve_companion_defeat`. With `player.companion_death` on, they are dead for good and cannot be rehired; with it off, they are wounded. You see "`<name>` is dead", and up to two of the others grieve aloud |

## How it is regulated (VISION 2 / 2.1)

- **Mean:** recruiting goes through the model's own rules (`companion_cap` = `player.companion_cap`, at most 4; no
  rejoin after a walk-out or a death). The terms are data (`data/progression/companion_life.json`): a price paid from
  the one purse, `clean_hands` (any crime of the slot's own in `ValleyDeeds.log`, or a Chronicle arson or raid in
  `deed_history`), and `min_standing` (the slot's standing with the realm that holds the valley, via `ValleyRankVerbs.rep`).
- **Loop back:** your deeds move approval through the model's trait formulas, and you hear it. Strained warns you;
  broken walks out. Camping is the only way approval rises without a deed, and it is capped.
- **Caps:** party of 4; camp nudge +3 (half while strained), once per day, never past 50, so a camp alone never makes a
  companion loyal. Lent-weapon damage is clamped to 0.75x-1.4x of the companion's own kit, armour pierce to 0.4 or
  less, and poise to 0.7x-1.5x. A war band full of retainers keeps a new companion at the rail (`WarBand.cap_for`).
  The camp fire burns for 25 s and leaving bodies walk for 12 s; both are then freed.
- **Simple by default:** E on a person; one card per person (talk, weapon, follow, hold, camp, part ways).
  **Deep on request:** the card's facts show approval and tier, the weapon, the order and the loyalty perk at 70.
- Per player slot: everything reads `lv.local_slot`, and the deed handler judges the deed's own slot. No random draws
  (camp banter is `CompanionParty`'s RealmRng pick).

## Saves

No new chunk. Two optional per-member keys ride in `CompanionParty`'s roster in `PROG`: `gear`
`{item_id, base_id, name, family, archetype}` and `last_camp_day`. Both are validated on load
(`_validate_and_parse_slot`). The band member's kit (archetype, damage, pierce, poise) was already saved by
`valley_warband` (WarBandSave). The item stays in the player's ledger; it is not moved and not re-owned, so it never
reads as stolen. `docs/SAVES.md`: the `progression_world.gd` PROG row now notes the two keys. `save_audit --check`:
OK (473 entry points, 224 rows).

## Files

New: `game/scenes/valley/valley_companion_life.gd` (`ValleyCompanionLife`, the ValleyLife provider),
`data/progression/companion_life.json` (places, terms, words), `game/tests/life/test_life_companions.gd`, this doc.

Edited (small, function-scoped):
- `game/scenes/valley/valley_life.gd` `register_all`: one line, `add_provider("companions", ValleyCompanionLife.new())`.
- `game/progression/companion_party.gd`: new `banter_count`, `banter_since`, `set_companion_gear` (+ `_gear_error`,
  `_clean_gear`), `camp_rest`; `_validate_and_parse_slot` validates `gear` and `last_camp_day`.
- `game/combat/warband/valley_war_band.gd`: `_member_fell` calls `resolve_companion_defeat` (it falls back to the old
  `fell_in_battle` dismissal if that refuses); new `spawn_member_at`, `refit_body`, `detach_body`.
- `tools/ci/run_godot_headless_ci.ps1`: registers `test_life_companions` next to `test_valley_life_hook`.
- `docs/SAVES.md`: one row's note.

Not touched: `living_valley.gd`, `valley_session.gd`, and every PC lane (`game/rig`, `game/ui`, menus,
`game/world/settlement`, `game/world/region`, dungeons, spells).

## Test: `game/tests/life/test_life_companions.gd` (11/11, about 3 min headless)

From New Journey (dusk, purse 130 copper), player commands only: walk, face, the interact key, card buttons, quick
save, quick load.

| Gate | What |
| --- | --- |
| LC0 | the companions wait in town; the party is empty |
| LC1 | Hilda (Flagon door) states her price (2500) and refuses: the purse cannot pay; nothing taken |
| LC2 | Alden (Flagon), Bram (yard), Maren and Vespera (square, paid 40) join where they stand; each is a war-band body |
| LC3 | **planted fault:** a fifth (Hilda again) is refused `party_full`; party and purse unchanged |
| LC4 | the party follows 37 m across town (farthest follower within 9 m) |
| LC5 | burning the granary (its card) changes all four approvals and each says so by name |
| LC6 | at night: E on a follower, camp; the clock goes 18:42 -> 07:00, camp banter is spoken, approval nudged within +3/<=50, the fire stands |
| LC7 | Bram is handed the Iron Arming Sword on his card: great_dane_axe/heavy -> arming_sword/blade, damage 18.0 -> 19.4 (within bounds) |
| LC8 | quick save and quick load keep the party, their approval, Bram's gear (model and band kit); all four bodies stand again |
| LC10 | "Part ways" on Vespera's card: a goodbye line, the body walks off, the band lets her go, she waits in the square again |
| LC9 | 0 orphan nodes after teardown |

Nearby suites re-run green: `test_valley_life_hook` 5/5, `test_m_warband_live` (exit 0),
`test_m7_progression_integrated` 32/32, `test_config_live_wave7b_gameplay_rules` 33/33.

Lints: raw_rng_lint 0; theme_lint 13067 = baseline (0 T01/T02); l10n_lint --strict 0/0; input_lint --strict-raw 0;
save_audit --check OK. `tools/ci/data_tools_ci.sh`: 70/70 (the first run caught the new data file missing from
`data/packs/registries.json`; the row was added). `tools/ci/overhaul_checks_ci.sh`: exit 0 (report-only gates).

## Not proven here (follow-ups)

- **Death end to end:** the code path (`_member_fell` -> `resolve_companion_defeat` -> "is dead" plus grief) is wired,
  but this test does not stage a lethal fight. `test_m_warband_live` stages fights; a gate there for a companion death
  would prove it.
- **Walk-out end to end:** the e2e reaches strained, not broken. A walk-out needs repeated cruel deeds. It uses the same
  `_reconcile_departures` path as "Part ways" (LC10).
- A fire at an existing campfire or hearth: camp is "a fire you set" only. The roadside campfires already carry the
  travellers' hearth station, and one key there would have to choose between them.
- The lent weapon stays in the ledger and could be sold. The companion keeps carrying it (it is in their kit).
- Wounded companions (`player.companion_death` off) stay in the party but out of the band until called at the rail.
  There is no recovery timer in the valley yet.
- Theme words in the companions' catalog barks (`CompanionParty._init_default_catalog`) predate this part. The new
  words are in data.

## PC photo list (all renders here are headless only; nothing GPU-verified)

1. **The training yard, New Journey at dusk (18:00):** Bram Ironheel stands 6 m west and 5 m north (world -x, -z) of
   the yard centre, clear of Ser Aldric and the rack. Face him; the prompt reads `[E] Ask Bram Ironheel to join you`.
   Press E for the card (terms: none).
2. **The Sunken Flagon's door, dusk:** Hilda Hearthguard (6 m to one side of the door, 2 m out) and Ser Alden (6 m to the other side, 2 m out); moved at the merge so neither stands on the inn's rest step.
   Ask Hilda for the price refusal on the card's notice ("wants 2500 copper ... Your purse holds 130").
3. **The square by the notice board (6.5, -22.5):** Sister Maren (+3.5, +3.5) and Vespera (-4.0, +3.0). Recruit Vespera
   (the purse drops by 40) and photograph the four followers behind you in formation.
4. **The tithe granary (24.25, -19.75):** Torin Blackbow waits at (+6, +3) (min standing 25). With four followers,
   burn the granary from its card and photograph the barks over their heads and the toasts naming them.
5. **Anywhere outdoors after 18:00 with the party:** E on a follower, then "Make camp here for the night". Photograph
   the voxel fire 1.6 m ahead with the party round it. The scene wakes at 07:00 with the banter on the toast strip.
6. **Bram's card, then "Give a weapon":** hand him the arming sword. Photograph him with a sword and heater shield
   where he had the long axe.
7. **"Part ways" on any card:** photograph the companion walking away from you and back to their place.
