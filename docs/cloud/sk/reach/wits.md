# Cloud SK part wits: roguery, scouting, tactics, engineering (reach)

Branch `claude/cloud-sk-wits`. Data: `data/progression/skill_trees/{roguery,scouting,tactics,engineering}.json`
(10 tiers x 2 perks each, 80 perks), words in `data/themes/fantasy/...` and `data/themes/prehistoric/...`.
Learning by doing: `game/scenes/valley/sk/hooks/sk_hooks_wits.gd`. Tests: `game/tests/sk/test_sk_wits.gd` (live, from
New Journey) and `game/tests/sk/test_sk_wits_keys.gd` (every key at its consumer, pure). Nothing here was rendered:
any picture is `NOT GPU-verified`.

## The path from Title

Title -> New Journey (the wizard: preset, seed, family) -> the walked valley at the Sunken Flagon's door. Every wits
skill starts at 0 unless the creator gave stealth (mapped to roguery). A tier opens at 25; the choice is made on the
card a night's rest opens (the Flagon's room, the homestead's bed or camp).

## Roguery

| What the player does | Where | Source (XP) | Reach |
| --- | --- | --- | --- |
| Lifts from a manned stall (stall card, "steal") | the market by the notice board (about x 6, z -22), 07:40-17:00 | `lift_unseen` 30 when nobody can name you, `lift_seen` 10 when named; 5 lifts a day teach | real input (WITS3) |
| Sells stolen goods to the hooded man | behind the Sunken Flagon (about x -28, z -29), 19:00-05:00 | `fence_sale` 0.6 a copper paid, at most 40 | real input (WITS7) |
| Carries the syndicate's parcel to the well and collects | the fence, then the village well | `syndicate_job` 25, one a night | real input (not in this test; test_life_law walks it) |

| Key | Consumer (file: function) | Perks | Proven |
| --- | --- | --- | --- |
| `roguery.lift_mult` | `valley_deeds.gd: lift_coin` (from `steal_from_stall`) | 1a, 5b, 9b | keys test |
| `roguery.fence_pay_mult` | `valley_law.gd: fence_pay` (from `fence_quote`, `fence_sell`) | 1b, 6b, 9a, 10b | **live WITS7** and keys test |
| `roguery.name_range_mult` | `valley_law.gd: identify` (unhooded, only a witness within 18 m x this names you) | 2a, 6a, 8a, 10a | keys test |
| `roguery.hood_m_mult` | `valley_law.gd: hood_m` (from `identify`, `holds_watch`) | 2b, 6a | keys test |
| `roguery.hood_wear_mult` | `valley_law.gd: hood_wear` (from `identify`) | 4a, 8b | keys test |
| `roguery.bounty_mult` | `valley_law.gd: bounty_for` (from `post_bounty`) | 3a, 7a, 10a | keys test |
| `roguery.sentence_mult` | `valley_law.gd: sentence_hours` (from `on_arrest`, going quietly) | 3b, 7b | keys test |
| `roguery.job_reward_add` | `valley_law.gd: job_reward` (from `take_job`) | 4b, 6b, 10b | keys test |
| `roguery.sneak_add` | `valley_siege.gd: sneak_with` (from `sneak_chance`) | 5a | keys test (a siege is the Chronicle's) |

Missing: the pickpocket SIM op (`stealth_pickpocket`) still has no walked caller, so pickpocketing teaches nothing.

## Scouting

| What the player does | Where | Source | Reach |
| --- | --- | --- | --- |
| Walks into country the map has not seen; stands on high ground | anywhere off the known map; a high place is ground 10 m or more above the square | `fog_cells` 0.4 a cell, at most 30 a look (the map is finite) | real input (WITS2) |
| Finds a wild place | `ValleyPlaces` plan (within 16 m, + perk) | `place_found` 35 | real input, not in this test |
| Meets someone on the road | `WildEncounters` (outside the town's 85 m) | `road_met` 12, six a day | real input, not in this test |

| Key | Consumer | Perks | Proven |
| --- | --- | --- | --- |
| `scouting.walk_reveal_mult` | `valley_rumours.gd: walk_m` (from `step`, `last_walk_m`) | 1a, 3b, 5a, 6a, 8a, 10a | **live WITS8** and keys test |
| `scouting.lookout_mult` | `valley_rumours.gd: lookout_m` (from `_look_out`, `last_lookout_m`) | 2a, 4b, 6a, 9a | keys test |
| `scouting.encounter_rate_mult` (self, band) | `wild_encounters.gd: scout_rate` (from `check`); band counts when the war band has living members | 2b, 6b, 10b (self); 4a, 8b (band) | keys test (band with a hired retainer) |
| `scouting.odds_add` | `wild_encounters.gd: scout_odds` (from `choose`, a choice with odds) | 3a, 5b, 7a, 9b, 10b | keys test |
| `scouting.find_m_add` | `valley_places.gd: discover_m` (from the discovery look) | 1b, 5a, 7b, 10a | keys test |

## Tactics

| What the player does | Where | Source | Reach |
| --- | --- | --- | --- |
| Stands in a battle until it closes (won, lost, or left) | the instanced field (`ValleyBattle`): the hourly meeting of two hosts while marching with the levy (the muster card), or a siege's assault ("Man the walls" / "Join the assault") | `battle_fought` 100 x (1 won, 0.7 lost, 0.4 undecided, + 0.1 a kill), at most 200 | the meeting itself is the Chronicle's: the test opens the field with `ValleyBattle.force`, or `open_local` (the siege's own entry) when this world has no hostile pair in reach, then leaves it by walking (WITS5) |
| Shouts orders to the war band during a battle | the band's order keys | `band_order` 3, ten a day; nothing in peace | real input when a band and a battle exist; not in this test |

| Key | Consumer | Perks | Proven |
| --- | --- | --- | --- |
| `tactics.hold_add` (band) | `valley_battle.gd: rout_loss_of` (stored as `battle.rout_at` at open, read by `_tick_field`'s rout) | 1a, 3b, 7a, 8b, 10b | **live WITS9** and keys test |
| `tactics.break_add` (band) | `valley_battle.gd: rout_loss_of` (side b) | 1b, 5a, 7b, 10a | live WITS9 (planted fault side) and keys test |
| `tactics.slice_add` (band) | `valley_battle.gd: slice_of` (from `open_battle`, `open_local`) | 2a, 5b, 7b, 9a | keys test |
| `tactics.spared_frac` (band) | `valley_battle.gd: lost_sent_of` (from `close_battle`: what `RealmBattle.close` is told) | 3a, 6a, 7a, 9b, 10b | keys test |
| `tactics.ambush_s` (band) | `valley_battle.gd: enemy_dress_of` (`battle.dress_b`, read by `_tick_field`'s advance) | 2b, 4b, 6b, 10a | keys test |
| `tactics.assault_pay_mult` | `valley_siege.gd: assault_pay_of` (the attack choice's words and the pay in `_on_assault_closed`) | 4a, 8a | keys test |

## Engineering

| What the player does | Where | Source | Reach |
| --- | --- | --- | --- |
| Buys the plot and chooses a plan at its table | the plot by the road (slot 0: about x 0, z 56) | `build_plan` 20 (homestead_start) | real input (WITS4); the homestead reads the interact key itself, so the test calls its `try_interact` as the key does |
| The builders finish a stage (stuff on site, wage paid, days pass) | the same plot, at the day's rollover | `build_stage` 45 (homestead_deliver) | real input over days; not in this test |
| Furnishes the house | the finished door | `build_furnish` 10 | real input; not in this test |
| Holds the walls in a siege's assault ("Man the walls", won) | the siege lines | `wall_defence` 30 | real input during a Chronicle siege; not in this test |
| Mends worn gear (the Character sheet's repair) | anywhere | `repair_mend` 0.5 a durability hit restored, at most 15; three a day; nothing for a sound item | panel only (PC: the sheet's button); not in this test |

| Key | Consumer | Perks | Proven |
| --- | --- | --- | --- |
| `engineering.wage_mult` | `valley_homestead.gd: build_wage` (the table's hire row, `choose("hire")`, the plan hint) | 1a, 4a, 6a, 7a, 9b, 10b | **live WITS10** and keys test |
| `engineering.days_mult` | `valley_homestead.gd: build_days` (from `_work_day`, the plan hint) | 1b, 8a, 10a | keys test |
| `engineering.plan_fee_mult` | `valley_homestead.gd: plan_fee` (the plans rows and `choose("plan")`) | 3b, 6a | keys test |
| `engineering.furnish_mult` | `valley_homestead.gd: furnish_cost` (the door's furnish rows and `choose("furnish")`) | 2b, 5a, 6b, 8b | keys test |
| `engineering.salvage_frac` | `valley_homestead.gd: salvage_of` (from `_work_day`: offcuts back to the pack, `last_salvage`) | 2a, 4b, 6b, 9a, 10b | keys test |
| `engineering.relief_add` (town) | `valley_siege.gd: relief_of` (from `_on_assault_closed`, a held assault) | 3a, 5b, 7b, 10a | keys test |

Open: one plot per slot means the homestead alone takes engineering to about level 6; the rest comes from walls held
in sieges and gear mended from real wear. Repairs may also be counted by smithing (part grit): the lead should pick one
owner. `m9_armour_repair` teaches nothing.

## What this part closed

- Every wits skill now rises from something the player really does in the walked valley (fourteen sources; `band_order`
  needs a band and a battle together, `repair_mend` the sheet's button).
- 27 key/scope pairs read at the place they act, each bounded, identity with no perk and with no book at all
  (WITK90).
- The fence, the walk's reveal radius, the battle's rout line and the builders' wage are proven live with the perk
  and with the planted fault (the other side of the tier).

## Edits outside the part's own files (each small, function-scoped, commented `# cloud SK`)

`game/scenes/valley/valley_law.gd` (`_fx`, `hood_m`, `hood_wear`, `bounty_for`, `fence_pay`, `job_reward`,
`sentence_hours`, `identify`, `holds_watch`, `post_bounty`, `on_arrest`, `fence_quote`, `fence_sell`, `take_job`),
`game/scenes/valley/valley_deeds.gd` (`lift_coin`, `steal_from_stall`), `game/scenes/valley/valley_siege.gd`
(`sneak_chance`, `sneak_with`, `assault_pay(_of)`, `relief_on_hold`/`relief_of`, `choices`, `_on_assault_closed`),
`game/combat/warband/valley_battle.gd` (`tactic`, `rout_loss_of`, `slice_of`, `lost_sent_of`, `enemy_dress_of`,
`open_battle`, `open_local`, `_tick_field`, `close_battle`), `game/world/rumours/valley_rumours.gd` (`scout_mult`,
`walk_m`, `lookout_m`, `step`, `_look_out`, two test-visible vars), `game/world/wild/wild_encounters.gd`
(`scout_rate`, `scout_odds`, `check`, `choose`), `game/world/wild/places/valley_places.gd` (`discover_m`, the
discovery look), `game/scenes/valley/n/valley_homestead.gd` (`eng_fx`, `build_days`, `build_wage`, `plan_fee`,
`furnish_cost`, `salvage_of`, `table_choices`, `door_choices`, `choose`, `_work_day`, one unsaved var). No PC-lane
file was touched. No saved state was added.

## PC photo list (nothing GPU-verified here)

1. **The fence's better price**: behind the Sunken Flagon (about x -28, z -29), 20:00, after a stall theft in the
   morning, with Roguery 25 and "The Fence's Friend" chosen: the fence card's sale line counts out a fifth more.
2. **The choice card**: the Flagon's door, after a night's rest with a wits skill at 25: the card "Thinking Over the
   Days" with the two perks of the tier and their plain words.
3. **The wider fog**: walk from the town out to about x -150, z 90 at noon with "Wide Eyes": the map screen shows a
   wider cleared track (46.8 m against 36 m either side).
4. **The battle's line holding**: any instanced battle (march with the levy; or a siege's "Man the walls") with
   "Shield Wall": the player's side breaks only at six in ten down.
5. **The builders' wage**: the plot's table (slot 0: about x 0, z 56) after choosing the cottage, with "Foreman":
   the hire row reads 8, not 10.

## Gates run (headless Linux, shared box)

| Gate | Result |
| --- | --- |
| `skill_trees_lint.py --only roguery,scouting,tactics,engineering` | 0 findings |
| `test_sk_wits` (live, New Journey) | 13/13 (WITS1-WITS12, WITS1b) on `claude/cloud-sk-all` 18346e948, exit 0, 0 script errors, 0 orphans. Keys through `Input.parse_input_event`, card buttons by their pressed; the choice card opens at the next quiet moment after a night camped on the player's own plot (the table's "camp": the purse is too light for the Flagon by then); another skill's waiting tier (smithing) is answered on the same card |
| `test_sk_wits_keys` (pure) | 31/31 |
| `test_sk_book` | 9/10: BK1 (six attributes over about twenty skills) waits for all six parts to merge, as expected |
| nearest suites: `test_n_home_unit` 22/22, `test_n_home_e2e` 60/60, `test_m_battle_live` 29/29, `test_walked_siege_journey` 18/18, `test_wild_director` 35/35, `test_wild_encounters_journey` 22/22, `test_wild_places_journey` 13/13, `test_rumours_journey` 12/12, `test_valley_deeds_live` ok | all exit 0, 0 script errors |
| `test_life_law` | 20/22: LW19 and LW21 failed because the warrant's guard walked up during the alley wait and his arrest card stood open at the assize (no wits perk was chosen in that test, so every wits consumer is at the game's own value). The base branch `claude/cloud-sk-trees` without this part fails the same two the same way (20/22): it predates this part |
| theme_lint, l10n_lint --strict, raw_rng_lint, input_lint --strict-raw | no rise over baseline, 0 errors |
| save_audit --check | 3 problems, all in the lead's files (`skill_book.gd` to_dict/from_dict, `skill_tree_model.gd` snapshot); this part adds no saved state |
