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
  **Deep on request:** the card's facts show approval and tier, the weapon, the order and the bond at 70 (what it gives, felt within 12 m: LIFE_GAPS.md plan 1).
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
| LC1 | Hilda (Flagon door): her card keeps join shut with her price (300): the purse cannot pay; nothing taken |
| LC2 | after a drill lesson, Vespera's question and a crag bandit's death, Alden (Flagon), Bram (yard), Maren and Vespera (square) join where they stand; each is a war-band body |
| LC3 | **planted fault:** a fifth (Hilda again) is refused `party_full`; party and purse unchanged |
| LC4 | the party follows 37 m across town (farthest follower within 9 m) |
| LC5 | burning the granary (its card) changes all four approvals and each says so by name |
| LC6 | at night: E on a follower, camp; the clock goes 18:42 -> 07:00, camp banter is spoken, approval nudged within +3/<=50, the fire stands |
| LC7 | Bram is handed the first melee weapon on his card (this run: an iron dagger, great_dane_axe/heavy -> rondel_dagger/blade, damage 18.0 -> 13.5, within bounds) |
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

## Audit 1 item 7: earned, not given (branch `claude/cloud-x-fix-companions`)

QA PLAY_1's first-timer took on Vespera (40 copper), Ser Alden and Bram (free) in 34 minutes by pressing E and the first
button (`join` was first on every card), and each of them said "Still here. Still watching how you go about things."
a minute later (the Talk button's one shared line). Now each companion is earned a different way, and the card says how:

| Companion | Where | Terms (card "Terms") | How the player meets them |
| --- | --- | --- | --- |
| Sister Maren | square | clean hands: she walks with anyone who does no harm | ask (the one free follower) |
| Bram Ironheel | yard | one lesson from the drill-master at the drill ring | a deed: a paid lesson (`ValleySkillLessons.taken`) |
| Ser Alden | Flagon door | a good deed, and clean hands | a deed: a crag bandit brought down, a gift, a rescue, mercy, healing, a fire put out (a `ValleyDeeds` record of the slot's own); he is told by name |
| Vespera | square | the right answer to her question | a talk: "Hear her out", three answers, one earns her |
| Hilda | Flagon door | 300 copper up front | a price (the New Journey purse is 130) |
| Torin | granary | standing 25 with the realm | standing, earned by deeds |

- **The card:** while the terms are unmet, "join" is shut, last, and its hint is the reason ("Bram wants to see you take
  a lesson at the drill ring first."); the first button is Leave (or Vespera's "Hear her out"). Met, "join" is open and
  first. One rule for every door: `CompanionParty.recruit_gate` (set by `ValleyCompanionLife`) refuses a waiting
  companion taken on any other way (the Realm Ledger's recruit verb) with `ask_in_person`.
- **Words:** Talk on a companion's card is shut until they have judged a deed of yours (their `reaction_history`), with
  the reason. Then they speak their own catalog bark (`CompanionParty` barks: loyal, strained, else what they said of your
  last deed), so two companions never share the line. The shared `talk.*` lines are gone.
- **Saved:** terms earned by a deed or a talk ride in the slot's `earned` `{companion_id: how}` (PROG, only once
  something is earned; validated on load). The lesson count, standing and purse are read live.
- **Overnight:** the lord's steps of PLAY_2 (decrees, muster, Bram and Maren taken on, the band keys, a night and a day
  at the Flagon) keep both in the party and the band. QA's round 2 (`claude/cloud-qa-play2`, R2-L4) found the band
  empties on a failed quick load (`WarBandSave.begin_staged_load` and the load rollback, which does not restore the band;
  the save itself failed on DIRV, lead's item 1). The companions stay in the party then, and the yard rail's "Call your
  companions into the band" brings them back. That rollback belongs to the band's save (lane W / lead), not here.
- **Not changed:** the cap of 4, Hilda's and Torin's refusals, camp, gear, leaving and death.

Test `game/tests/life/test_fix_companions.gd` (registered in CI): 3/11 on the unfixed tree (FC1-FC7 and FC9 failed: four
joined by the first button, Vespera paid 40, Alden's and Bram's lines were both "Still watching"), 11/11 after. FC6 tops
the purse up to 320 as a stand-in for days of work (marked in the test); FC7 records the crag bandit's death through
`ValleyDeeds.bandit_slain` (killing him by keys is QA fighter's reach). `test_life_companions` now meets each term by the
player's acts before LC2 and checks the earned terms survive quick save and load.

## PC photo list (all renders here are headless only; nothing GPU-verified)

1. **The training yard, New Journey at dusk (18:00):** Bram Ironheel stands 6 m west and 5 m north (world -x, -z) of
   the yard centre, clear of Ser Aldric and the rack. Face him; the prompt reads `[E] Ask Bram Ironheel to join you`.
   Press E for the card (terms: a lesson at the drill ring; join shut with the reason, Leave first).
2. **The Sunken Flagon's door, dusk:** Hilda Brennick (6 m to one side of the door, 2 m out) and Ser Alden (6 m to the other side, 2 m out); moved at the merge so neither stands on the inn's rest step.
   Ask Hilda: join is shut, its hint "wants 300 copper up front. Your purse holds 130".
3. **The square by the notice board (6.5, -22.5):** Sister Maren (+3.5, +3.5) and Vespera (-4.0, +3.0). Recruit Vespera
   ("Hear her out", the third answer) and photograph the four followers behind you in formation.
4. **The tithe granary (24.25, -19.75):** Torin Fairley waits at (+6, +3) (min standing 25). With four followers,
   burn the granary from its card and photograph the barks over their heads and the toasts naming them.
5. **Anywhere outdoors after 18:00 with the party:** E on a follower, then "Make camp here for the night". Photograph
   the voxel fire 1.6 m ahead with the party round it. The scene wakes at 07:00 with the banter on the toast strip.
6. **Bram's card, then "Give a weapon":** hand him the arming sword. Photograph him with a sword and heater shield
   where he had the long axe.
7. **"Part ways" on any card:** photograph the companion walking away from you and back to their place.
8. **Audit 1 item 7, New Journey at dusk, before anything else:** E on Bram (yard), Alden and Hilda (Flagon door), Torin
   (granary) and Vespera (square): each card's first button is Leave (Vespera's "Hear her out"), "join" is last, greyed,
   with its reason under it. E on Maren: "Take Sister Maren on" is first and open. Then E on Maren as a follower: Talk is
   greyed ("Sister Maren has seen nothing of how you go about things yet ...").
9. **The drill ring:** take one lesson from the drill-master, then E on Bram: "Take Bram Ironheel on" is first and open.

## A friend can fall for good (QA audit 5: 44 blows, five times down, never dead)
Each fall since the morning (six o'clock) adds 15 to the overkill of the next blade, bolt or burn that takes a band member's last health
(`data/combat/warband.json` `fight.fall_wear_overkill`; a cut kills at 30, at 15 to the head). So the third such fall of one day is always the last;
clubs, fists and shoves still only knock down. At the second fall the player is told; the companion's card says how badly they are hurt; a
night mends it. "Hold here" and "Fall back" keep them out of it. With `player.companion_death` off they are wounded, as before.
Saved with the member (`falls`, `fall_day`, optional). Test: `test_life_companion_falls` (aimed light cuts), planted fault: no wear.

# Friends, wishes and one who turns (ledger P17, P18, P19, A44; branch `claude/cloud-x-friends`)

New: `game/scenes/valley/x/valley_friends.gd` (neighbours asked along), `valley_companion_heart.gd` (what companions ask, and what
they hold against him), `data/progression/companion_friends.json` (every number and word). Both belong to `ValleyCompanionLife`.

## What the player meets
- **"Will you come along with me?"** stands in the talk of any grown resident of Belorgard who thinks well of him (opinion 15 of
  100 or more), once a person and day. A yes comes with terms: for friendship (opinion 45, or 30 of the loyal), or a daily wage
  by trade (guard 8, trader 9, carter or baker 6, more for the greedy; 4 to 14), the first day in hand; six days, nine of the
  loyal; and who has the post meanwhile. A no is the first of these that is true of them: a post the town leans on (smith, innkeeper, factor, clerk,
  priest, knight, captain, healer, stable: each in their own words), age, wed to him, a child in the house or on the
  way, a burial, fear, a crime of his the honest know of, contentment, his party or band full, one of their own trade away already.
- **They are themselves**: the same Person, name, face and traits. A guard fights as one, townsfolk with less; a carter carries his pack (stamina back a tenth
  faster, from the first day); a guard's or trader's gift is felt at loyalty like the others'. Card: terms, days left, and on the last day "Ask them to stay on".
- **Home again**: days up (told the day before), sent home, unpaid three days (they do not forget it), or wounded. The post is theirs the same day. One who dies on the
  road is dead in the town: burial, stone and heir are `TownLives`'.
- **One deed, two minds**: each judges by their traits, aloud; the card's "Last judged" line says which deed and by how much.
- **They ask something**: some days apart one of them wants a thing that fits them (grain for the granary, one of the crag's men, a night by a fire,
  something stolen, a lesson at the ring). Said aloud, in the journal, on the card with a yes and a no. Kept: +10. Promised and
  forgotten in three days: -8, and it is a wrong done. No, or no answer: nothing.
- **One who turns.** Each deed that costs 5 approval or more and each broken word is a wrong; a deed they like takes one away. At three, and approval -20 or less, one with the nature for it
  shows it. *First sign*: their own words, a notice, a line on the card with two answers. *Second sign*, a day later: another companion names them (alone, they
  give themselves away), the card says how. Until two in the morning at least eight hours on he can have it out (once in ten days; two more wrongs undo it), give 20 coppers, do what they like, or part ways.
  Then: the **honest** (50) and not too loyal (60) who saw a crime nobody has put to his name go to the captain with it
  (`ValleyLaw.inform`: the true deed, on the sheet, with them as eyewitness; it is fined, tried or answered like any other). The **greedy** (40) who owe him no
  loyalty (20) go with a quarter of his purse, 60 at most. If the crime is answered first, there is nothing to tell and it is over. The loyal only ever leave.
- **Met again** two days later in the old place (a neighbour: in talk): half of the coppers back, once; let it lie, and they may be asked again (from approval 0).
- **He goes low, they go low** (within 7 m of him, told to follow, nobody to fight). One of his upright within 6 m undoes the crouch: `ValleyStealth.share`
  is what every witness, the eye and the crag's men read, so they are judged by the same rule.

## Bounds
Party cap 4 and the band's cap as before. At most two of the town away, one of the watch, one stall-keeper, one pair of hands; the keepers never. A levy
does not take whoever walks with him, nor do the town's own deaths. One wish at a time, four days between two. One grudge turns at a time and never without two signs on two days.
A walk-out at approval -60 stays as it was. No random draw but which companion asks for which fitting thing (RealmRng by day).

## Where it touches the rest
- `CompanionParty`: residents are catalogue rows `res_<key>#<holder>` (saved like the notables'); `heart(slot)`, `note_member`, `move_approval`, `forgive`, `dismiss_companion(.., status)`.
  `recruit_gate` refuses them by any other door.
- `TownLives.plan`: `lives.away` {key: {slot, cid, since, minds}} is an empty bed, and `minds` stands at the stall (the stand-in of a new parent).
- `WarBand`: a companion may carry `wage_cp`; the dawn settles it like a retainer's. Kits `town_blade`, `town_staff`.
- The `_any` and trade voices share one memory by pool, so no two companions say one line in a day.

## Saves
`PROG` companion slot: optional `heart` {wish, wish_from, wish_last, wish_by, asked, saw, met}; member: optional `stay`, `grudge`. `CRIM` `PersonStore.lives`: optional `away`. Old saves load.

## Orders (A44, QA PLAY_2: "no visible change logged")
The orders were obeyed; the driver read no bodies. FA12 reads them: told to hold she stays where she stands while he walks off, told to follow she comes. Doors, ladders and loot sharing are not here.

## Tests
`test_friends_rules` (seconds), `test_life_friends` (FA0 to FA13), `test_life_betrayal` (BT0 to BT11), from New Journey by keys, F5/F9; what is staged is said at the head of each.

## For the PC to look at
1. Belorgard in the afternoon: talk to Harl Tenpenny once he likes you; the row, his answer and terms in the panel; then he walks behind you with a spear and his own face.
2. Any follower's card with a wish open and with a first sign: how many rows it holds at 1080p and at the largest text.
3. Crouch by the key with two companions behind you, on the green at dusk: their crouch, their pace, and standing up again.
4. A trader away: the neighbour at the stall by day.

## Not done
Only Belorgard's people can be asked, not the other towns'. Companions do not marry. A thief companion's own theft is not a charge the player can bring.

## State (handoff, 2026-12-23)
Built and pushed: P17, P18, P19 and the crouch and orders of A44. Game code last changed in `db3472a4b`; `d2f2d38e7` changed one line of data (who may wish for a bandit's death);
later commits touch tests and docs only.

**Proved (green)**
- `test_life_betrayal` 14/14, `test_m_warband_live`, `test_life_companion_falls`, `test_life_bond`, `test_lives_rules`: on `27fe42aaf` or a later sha.
- `test_life_friends` 16/16 and `test_life_companions`: on `db3472a4b` or `d2f2d38e7` (the queue read the tree as each began).
- `test_friends_rules` 7/7: before the last code change, `a24b25833` or `db3472a4b`.
- `test_fix_companions`: on `f1590e8b3`, after the test was changed. It was red here before that, and is red without the change on `claude/cloud-x-join` `6932c0b3b` too: the first hour's
  pacing (V198) lets only the first companion met have a key before Marta's welcome. The test now turns that pacing off, with the reason beside it.
- Lints run singly after the last code change: voice, theme, config, op, signal_fit, save_audit, fork_drift, input. datalint ran green just before it.

**Reds known**: none left on this branch. The first whole `data_tools_ci.sh` was 96 of 99 (config_lint, op_lint, datalint, all from this work); each was mended and is green alone.

**Not run yet (queued)**: `test_life_births_deaths`, `test_life_stealth`, `test_life_lock_purse`, `test_m7_progression_integrated`, `test_life_inheritance`, `test_life_law`; the whole
`data_tools_ci.sh` again; `test_life_friends` and `test_friends_rules` again on the last data.

**Next three steps**
1. Run what is not run. The first five touch what was changed: `TownLives.plan`, `ValleyStealth.share`, `CompanionParty`'s save, `ValleyLaw.inform`.
2. Merge the newest `claude/cloud-x-join` and run the two journeys and `test_fix_companions` again.
3. The PC's photographs above; then A44's rest (doors, ladders, sharing what is found), which is not begun.

**Traps**
- `companion_friends.json` says `wants`, not `deeds`: Camp and Lesson are no DeedKinds and the lints refuse them there.
- A theft nobody saw is an event with no agent; the watch may know of the theft and not of him (`unsaid` tells the two apart).
- Do not name a function `done` or the like in code that speaks: op_lint finds workers' calls by name alone.
- `ValleyCompanionLife.spoken` is cut at 256 lines: a test's index into it does not last over many days.
- `heart.events` is not saved, only for tests.
