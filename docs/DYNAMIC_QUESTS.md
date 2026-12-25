# Dynamic quests: groundwork (cloud track, Dec 17)

Status: **built and unit-tested in isolation, not wired in.** Nothing in the live game calls these files yet.
They live in `game/quests/dynamic/` and touch no existing file. Wiring is a small, lead-owned change (section 3).

Design source: `docs/QUESTS.md` (Situations, goal predicates, "any method counts", approach credit,
templates). Data source: `data/quests/*.json`, read only. No data file changed.

## 1. What the existing pipeline lacks, and what this adds

The notice board, `QuestDirector` (M4) and `M5BeatEngine` (40 templates) already exist and run. Three gaps
against `docs/QUESTS.md`:

| Gap today | QUESTS.md says | Added here |
|---|---|---|
| Quests resolve by menu choice (`M5BeatEngine.resolve_quest(choice_id)`) or Chronicle state; `predicates.json` is loaded but never evaluated | A quest's goal is a predicate on world state; any method that makes it true counts | `QuestPredicate` compiles and evaluates every goal and detector row in the data (three-valued: true, false, unknown), with progress 0..1 |
| Story roles use invented names from hard-coded lists; `_select_frame_template` ignores preconditions | Slots filled from real entities: ascending EntityId, filter, weighted draw on QST_Beat; fit = 1 + 0.5 per precondition met on a strong trait | `QuestSlotFiller`: filters over real people, deterministic draws on `STREAM_QST_BEAT`, template preconditions and fit, x0.25 recent, `content.dark_events` |
| Credit found by matching the actor's name in event text (`_resolve_deed_actor_slot`) | Approach read from the causal chain (6 hops, first player or companion Deed); else moot, or shared at 50 % | `QuestApproachCredit`: walks `causes`, ranks approaches from `approaches.json` by deed, goal fields and the quest's suggested list |

Plus two adapters so the above can run on the live world and in tests:

- `QuestWorldFacts`: a snapshot of facts keyed `field|target|arg`, people, events and named values.
  `from_chronicle(chronicle)` fills it from the Chronicle's read-only getters (stock in days of need,
  price ratio, unrest, notables with traits by name, parties' cargo per tag, situation states, events).
  `person_store_event_row()` turns a PersonStore event into the same row shape.
- `QuestGoalTracker`: the one entry point. `open_goal(situation_kind, bindings, facts, variant)` takes the
  quest kind's goal (or the Situation's `resolves_when`), binds the slots, stamps `event.exists` with the
  open tick and keeps a baseline snapshot for "0.6 * original". `check(goal, facts)` gives
  `met | open | unknown | invalid` and progress. `credit(...)` gives solved, shared or moot with the approach.

Unknown is never treated as met: a quest whose facts the world cannot answer yet stays open and says
which fact is missing (`check()["unknown"]`).

## 2. Files

| File | Lines | Role |
|---|---|---|
| `game/quests/dynamic/quest_predicate.gd` | 500 | Compile, audit, evaluate, progress |
| `game/quests/dynamic/quest_world_facts.gd` | 364 | Fact snapshot, Chronicle and PersonStore adapters |
| `game/quests/dynamic/quest_slot_filler.gd` | 388 | Slot filters and draws, preconditions, template fit, frame choice |
| `game/quests/dynamic/quest_approach_credit.gd` | 183 | Causal-chain credit |
| `game/quests/dynamic/quest_goal_tracker.gd` | 202 | Entry point tying the above to the data |
| `game/quests/dynamic/tests/test_dynamic_quests.gd` | 359 | 13 groups (DQ01 to DQ13), headless, no Chronicle DLL needed |

All randomness goes through `RealmRng.pick_weighted_index` on `STREAM_QST_BEAT` (the test greps the new
files for raw RNG). Candidates and templates are gathered in ascending id order before every draw.

Run: `godot --headless --path game --script res://quests/dynamic/tests/test_dynamic_quests.gd`
(expects `TEST dynamic_quests PASS`). **Not yet run in Godot**: the cloud machine has no Godot; the
files pass `gdparse` (gdtoolkit) and every data row was cross-checked against `predicates.json`.

## 3. Wiring plan (lead-owned files; not done here)

Smallest useful step, behind a flag so nothing changes until it is on:

1. `QuestDirector.sync()`: once per sync, `facts = QuestWorldFacts.from_chronicle(chronicle,
   {"events_since_index": last_index})`. For each materialised quest with no `goal` yet,
   `goal = tracker.open_goal(sit_kind, QuestGoalTracker.bindings_from_situation(sit, extra), facts)`
   and keep it on the quest dict (save: `node`, `bindings`, `opened_tick`, and the baseline facts the goal
   reads; the tracker can re-open from those).
2. Same loop: `tracker.check(goal, facts)`. On `met`, resolve the quest; then
   `tracker.credit(goal, deciding_event_id, facts, player_person_ids)` replaces `_resolve_deed_actor_slot`
   for the "how did you solve it" line and reputation. `state == "unknown"` keeps today's behaviour.
3. `M5BeatEngine._select_frame_template`: call `QuestSlotFiller.select_frame(...)` when the template's
   slots are structured (section 5), else keep the current path. Fill `$culprit`-style slots with
   `fill_slots` instead of the name lists.
4. `valley_quest_board.gd`: show `check()["progress"]` as the quest's progress bar.

Each step is independent; step 1 and 2 alone give "any method counts" for the six M4 quest kinds.

## 4. Coverage: what each goal needs from the world

Every predicate row in the data compiles (DQ01). Slots are filled from the Situation
(`$place`, `$subject0..2`, `$wanting0..2`, `$giver`) or by the quest kind; named values must be supplied
by the world through `QuestWorldFacts.set_symbol` before those rows can answer.

| Predicate | Slots it needs | Named values the world must supply |
|---|---|---|
| situation `shortage` resolves_when | $place, $tag | none |
| situation `shortage` detector | $place | none |
| situation `feud` resolves_when | $place, $subject0, $subject1 | none |
| situation `feud` detector | $subject0 | none |
| situation `threat` resolves_when | $subject0 | none |
| situation `threat` detector | $subject0 | none |
| situation `debt` resolves_when | $debt, $subject0 | none |
| situation `debt` detector | $debt, $situation | debtor.wealth * 1.5, open |
| situation `missing_person` resolves_when | $place_home, $subject0 | none |
| situation `missing_person` detector | $subject0 | expected |
| situation `succession` resolves_when | $place_faction | none |
| situation `succession` detector | $place_faction | none |
| situation `plot_forming` resolves_when | $subject1 | none |
| situation `plot_forming` detector | $place_faction | none |
| situation `caravan_missing` resolves_when | $subject0, $tag | goal |
| situation `caravan_missing` detector | $subject0 | goal |
| situation `ambition_blocked` resolves_when | $wanting0 | none |
| situation `ambition_blocked` detector | $subject0 | none |
| situation `heresy` resolves_when | $subject0, $subject1 | settlement.faith |
| situation `heresy` detector | $place_faction | none |
| situation `siege` resolves_when | $place, $subject0 | none |
| situation `siege` detector | $subject0 | settlement |
| situation `lost_item` resolves_when | $giver, $item | none |
| situation `lost_item` detector | $item | owner_of_record |
| situation `fire` resolves_when | $place | none |
| situation `fire` detector | $place | none |
| quest `relieve_shortage` goal | $place, $tag | none |
| quest `clear_threat` goal | $subject0 | none |
| quest `recover_caravan` goal | $cargo_items, $giver, $goal, $subject0, $tag | none |
| quest `end_feud` goal peace | $subject0, $subject1 | none |
| quest `end_feud` goal win_for_A | $place, $subject0, $subject1 | none |
| quest `end_feud` goal win_for_B | $place, $subject0, $subject1 | none |
| quest `settle_debt` goal collect | $collateral, $debt, $giver | none |
| quest `settle_debt` goal free | $debt, $subject0 | none |
| quest `find_missing` goal | $home, $subject0 | none |

What the live snapshot covers today (`from_chronicle`): `settlement.stock` and `settlement.price_ratio`
per tag, `settlement.unrest`, notables (role, residence, age, traits), `party.cargo` per tag and each
party's `goal`, `situation.state`, events with deed names, causes and the player flag. Everything else
(`site.threat`, `person.opinion_of`, `debt.balance`, `item.holder`, `fire.active`, `party.at`, faction
fields) stays unknown until a source fills it. PersonStore and site state can be added with `set_fact`
from the lanes that own them.

## 5. Proposal: decisions the data does not settle yet

These are proposals for the lead and the data owner, not changes.

1. **Structured slot filters in templates.** Most template slots and many preconditions are prose
   (`{"exists": "$culprit", "filter": "a notable merchant or official with greedy >= 40 ..."}`), so they
   come back unknown and add no fit. Proposal: add an optional `slots` block per template in the
   `slot_filters` vocabulary `predicates.json` already defines, keeping the prose as `doc`:
   `"slots": {"$culprit": {"role": ["merchant", "official"], "trait": {"greedy": ">= 40"},
   "same_settlement": "$place", "exclude": ["$giver"], "weight_traits": ["greedy"]}}`.
   `QuestSlotFiller.fill_slots` already reads this shape (DQ07). Rows using slot paths
   (`$subject0.occupant`, `$subject0.leader`) need a resolver per target kind; proposal: allow
   `{"slot": "$subject0", "path": "occupant", ...}` and resolve it in the snapshot.
2. **Named values.** `goal`, `expected`, `owner_of_record`, `settlement.faith`, `debtor.wealth * 1.5`,
   `open`, `settlement` appear as values. Proposal: list them in `predicates.json` under a `symbols`
   block with their meaning, so a linter can check them and the snapshot knows what to supply.
3. **Beat triggers** in templates are prose. Proposal: the same predicate rows, evaluated by
   `QuestPredicate` against the snapshot, so beats fire on world state like goals do.
4. **Shared credit.** QUESTS.md says shared at 50 % of the predicate moved by the player. The caller has
   to measure the player's part (for stock: the player's delivered amount over the goal span).
   `credit()` takes that number; who computes it (Chronicle or QuestDirector) is undecided.

## 6. Requests to the Chronicle owner

- **Actor ids on events.** `why_events` and `events_since` rows have the player flag and deed kind but no
  actor or role ids. Credit falls back to the player flag, which cannot tell one player from another or
  a companion from a bystander. Asking for `actors: [[id, role], ...]` like PersonStore events.
- **Where a party is.** Parties expose `goal` and an order token but not their current place, so
  `party.at` (caravan recovered, siege lifted) stays unknown. Asking for `at: settlement id or 0`.
- **Monthly demand naming.** Stock days use `stock * 30 / demand`, matching `situations.cpp`
  (`stock * 30 >= demand * 8`). If `demand` changes unit, `QuestWorldFacts.DEMAND_DAYS` follows.
