# B2 part 2: factions as a life in the walked town (cloud X)

Branch `claude/cloud-x-factions`. The model is unchanged: `FactionLedger` (ranks, motions, councillors, votes). This
part gives it a place in Belorgard, a clock and consequences you can see.

## What the player meets now

| What | Before | After |
| --- | --- | --- |
| Joining a faction | P (K sheet button, no one grants it) | **W**: the realm's hall at the north-east cottage's door by the square (`cottage_ne`, under the realm's banner). "Ask to join" shows what the next rank asks for (standing, trust, good deeds, dues). A refusal says why: standing, trust, deeds, infamy (lawful realm) or an empty purse. Joining means swearing an oath and paying 5 cp in dues. |
| Promotion | P | **W**: at the same hall, "Ask to be raised to X". You go up one rank per ask, and only when you have earned it (the ledger's thresholds). Dues are 5 cp times the new rank. |
| Motions proposed | H (router op only) | **W**: "Put a motion before the council" (Elder and up). Only motions with a real effect in town are offered: Lower Market Tariff and Fund Town Watch. An outsider is refused and told the rank needed. |
| Lobbying / voting | P (O screen) | **W**: "Speak to a councillor" (Sworn and up) lists the realm's five councillors. You can persuade each one once per motion, and the sway is shown. "Cast your vote" appears for Councillors. |
| Motions resolved | H (tests only) | **W (clock)**: the council sits every 7th day on `LivingClock.day_rolled` and every open motion is resolved by `resolve_council_vote`. |
| Visible outcome | - | A crier toast ("The crier of Belorgard: the council of … has passed 'Fund Town Watch' (5-0). …"), a proclamation on the notice board, and the ledger's own notice-feed event. The hall card lists what is in force and how many days it has left, and the members' rooms keep the council's records. |
| Real effect in town | - | **lower_tariff**: stall buy prices at the home market are up to 15% lower (`ValleySurfaces.policy_buy_relief_bp`). **fund_watch**: the watch's paid shift pays up to +50% (`ValleyRankVerbs._watch_shift`). |
| Reputation opens/closes doors | - | **W**: the members' rooms behind the hall's door. They are shut to anyone below Sworn, anyone whose standing has fallen below what Sworn needs (250), and, in a lawful realm, anyone whose infamy is over its limit. The door-ward gives the reason. Inside: a free bunk until morning, sleeping until the council sits, and the council's records. |

Still on the K sheet: the `promote_rank` button (in `game/ui/`, a PC lane; not touched). It skips the hall's dues and
oath. A follow-up should point it at the hall or remove it.

## How it is regulated (VISION 2 / 2.1)

- **Mean:** no policy. Each effect starts at its peak on the day it passes (`peak_bp`: tariff 1500 bp, watch 5000 bp)
  and falls linearly to 0 over `days` (28). Then the policy lapses: `FactionLedger.lapse_policy` removes it from the
  enacted list, and a proclamation and crier line say so. After that the council will hear the motion again.
  Passing it again resets the effect; it never stacks.
- **Caps:** tariff relief is clamped at `ValleySurfaces.MAX_POLICY_RELIEF_BP` = 2500 bp, only on the home market's buy
  price, and only while the motion's realm holds the town. Watch pay is at most 2x (the data's peak is +50%).
- **Loop back / cost:** each rank asks for standing, trust and good deeds, plus dues from the one purse. Standing
  comes from the player's own deeds; the test uses the watch checkpoint's rank verbs, which allow one of each per day.
  Proposing is Elder-only. Each councillor can be lobbied only once per motion. The council sits weekly. Infamy keeps
  you out of both the ranks and the door. The vote stays the ledger's: councillor traits, counter-based noise, your
  standing's sway and your lobbying.
- **Simple by default:** one place and one card. The details (requirements, councillors, days left) are in the hints
  and facts.
- **Determinism / multiplayer:** no RNG of our own; the vote's noise is the ledger's `RealmRng` draw. Per-slot state is
  the slot's lobbying and dues paid. Councils, effects and outcomes are world state in the shared section. No
  singletons.

## Saves

| Row | Chunk | Scope | What |
| --- | --- | --- | --- |
| `game/scenes/valley/valley_council.gd` (subsystem `faction_council`) | `PROG` | mixed | shared 255: effects (kind, realm, motion, day enacted, peak, days), the last 8 outcomes, last day seen, sittings. Per slot: councillors lobbied per motion (64-bit ids as strings), dues paid. |

Ranks, motions and enacted policies are saved where they already were, in the ledger's own `PROG` rows. Tariff relief
on `ValleySurfaces` is derived state: the council recomputes it each day, after a load and every frame.
`save_audit --check docs/SAVES.md`: OK (475 entry points mapped).

## Files

New: `game/scenes/valley/valley_council.gd` (`ValleyCouncil`), `game/scenes/valley/valley_faction_hall.gd`
(`ValleyFactionHall`, the ValleyLife provider `factions`), `data/progression/faction_hall.json` (all player-facing
words and numbers), `game/tests/life/test_life_factions.gd`.

Edits outside my own files (all small and function-scoped):
- `game/scenes/valley/valley_life.gd` `register_all`: 1 line, `add_provider("factions", ValleyFactionHall.new())`.
- `game/scenes/valley/valley_session.gd` `_register_session_subsystems`: 1 line, `ValleyCouncil.register(self)`.
- `living_valley.gd`: **not touched**.
- `game/scenes/valley/valley_rank_verbs.gd` `_watch_shift`: 3 lines, so shift pay goes through `ValleyCouncil.watch_pay`.
- `game/surfaces/valley_surfaces.gd`: `MAX_POLICY_RELIEF_BP`, `policy_buy_relief_bp`, and 2 lines in `buy_price`.
- `game/progression/faction_ledger.gd`: new `lapse_policy(faction_id, motion_kind)`.
- `data/packs/registries.json`: a `progression.faction_hall` entry (mod_lint asks every data file to be in the spec).
- `docs/SAVES.md` row, `tools/ci/run_godot_headless_ci.ps1` (one line plus a comment).
- PC lanes (`game/rig/`, `game/ui/`, menus, `game/world/settlement|region/`, dungeons, spells): **none**.

Resolved at the merge (lead, `claude/cloud-x-all`): the property part sells `cottage_e` (Eastgate Cottage), so the hall moved to `cottage_ne` (one `hall.door` string in `data/progression/faction_hall.json`). Was: if the property part sells a house in town, it should pick another
door, or the lead moves `hall.door` in `faction_hall.json` (one string).

## Test: `game/tests/life/test_life_factions.gd` (17/17, about 12 min headless)

From New Journey, by walking (LifeJourney's step walk), keys through `Input.parse_input_event` (E, Esc, F5 quick save,
F9 quick load), the cards' buttons, the Flagon's room by E at its door and the hall's bunk:

F0 boot · F1 the hall is what the key would use, and the prompt names the realm · F2 a stranger asking to join is
refused with the standing reason, and nothing is taken · **F3 planted fault: an outsider cannot propose; refused
naming Elder, no motion made** · F4 the members' door is shut, with the rank reason · F5 standing 0 -> 423 from 14 days
of the watch's routine deeds, and no further than the routine ceiling (450) · F5r past the ceiling, deeds on the road:
10 met, 6 helped (a broken cart, pilgrims, hunters, a caravan, refugees...), standing 655, trust 472 · F5n the nights
between were rooms at the Flagon: the HUD says "[E] Rest at the Tavern" at its door and E takes it · F6 joined, with
the oath and 5 cp dues · F7 raised 1, 2, 3, 4 (Elder) at the hall · F8 the door, shut to a stranger and to an
Initiate, opens on day 4 (Sworn) · F9 two motions put, 10 lobbies (5 councillors x 2), a lobbied councillor's button is
spent · F10 slept until the council sat; it sat once, both motions were resolved, and the crier line and the
notice-board proclamation were seen · F11 measured: grain 3 -> 2 cp, 8/8 goods cheaper, relief 1500 bp (the cap);
shift pay 27 cp against a base of 18 · F12 quick save (F5), two nights slept (28 -> 26 days left), quick load (F9):
back to 28, rank 4 kept, the outcome kept, relief kept · F13 the effect fades 1125 -> 750 -> 375 -> 0 bp and lapses:
price back to the board, no enacted policy left · F14 0 orphan nodes.

Repair after QA audit 1 (`claude/cloud-x-fix-factions`): on `cloud-z-all` the suite fell to 8/15 (F5 "0 -> 423", then
F7 and F9-F13 after it). Not a regression: cloud P's soak (docs/WORLD_VITALITY.md P2, S14) made routine duty earn
standing only up to Warden (`ValleyRankVerbs.ROUTINE_STANDING_CEILING`), on purpose, after a watch a day made a
newcomer Elder in 30 days. The test's path (Elder by 14 watches) was stale. It now checks the ceiling holds (F5) and
earns the rest on the road (F5r): the longest road out of Belorgard, walked back and forth, each encounter met by E and
answered "help" when the card offers it (else "avoid", never a fight), with the journey setting
`travel.encounter_rate` at 3 for that walk (as cloud Y's `test_wild_encounters_journey` does) and put back after.

Note: the days the council "sits in" come from the Chronicle tick. In this build `ValleySession._on_p5_day` also
advances world days, so a week on the living clock can move the tick by more than 7 days. The test reads the effect's
own days-left rather than assuming wall days.

## Gates run

- `test_life_factions` 15/15 (17/17 after the repair), `test_valley_life_hook` 5/5, `test_m_rank_verbs_live` 34/34,
  `test_m7_progression_integrated` 32/32, `test_m4_surfaces_and_dungeon` 61/61. 0 SCRIPT ERROR in each.
- `theme_lint check` 13067 = baseline; `l10n_lint --strict` 0/0; `input_lint --strict-raw` 0; `raw_rng_lint` 0;
  `save_audit --check` OK.
- `data_tools_ci.sh`: 69/70 on the first run. `mod_lint tests` failed: the new data file was not in
  `registries.json`. Fixed by adding the entry. After that, mod_lint tests 169/169, the parity fixture is up to date,
  the example pack is clean, and datalint has 0 errors.
- `overhaul_checks_ci.sh`: OK (report-only; 2 PASS, 4 NEEDS_PC, unrelated to this part).

## PC photo list (nothing rendered here; any shot would be `llvmpipe / NOT GPU-verified`)

1. **The hall's banner:** Belorgard, the north-east cottage (`cottage_ne`, centre x 10.5, z -31.5, north of the notice board; was `cottage_e`, door at about x 29.6, z -11.8, facing west toward
   stall_b). At 10:00, stand 4 m west of the door facing east. Expect a pole and the realm's red banner beside the door.
2. **The hall card as a stranger:** the same place, New Journey, first evening. Press E and photograph the card
   (facts: You, Next rank, The council sits in N days). Press "Ask to join" and photograph the refusal notice.
3. **The door-ward's refusal:** the same card, "Go through to the members' rooms" while still an Outsider or Initiate.
4. **Joining:** after two unpaid watches at the road watch checkpoint (about x 51.7, z -8.9), "Ask to join". Shows the
   oath line and the 5 cp dues.
5. **The members' rooms:** as a Sworn member, the door choice opens "The Members' Rooms" card (bunk, wait, records).
6. **The council's docket:** as an Elder, "Put a motion before the council" lists the two motions with their effect
   hints. Then "Speak to a councillor": the five names, with sway shown after each.
7. **The crier and the notice board:** "Sleep until the council sits". Shows the crier toast on waking, then walk to
   the notice board (x 6.5, z -22.5) and press E: the proclamation "The council: … passed".
8. **The town effect:** a stall (e.g. stall_d, x 10.5, z -16, by day with its keeper) after Lower Market Tariff
   passes: "Buy a measure of grain" costs 2 cp where it cost 3. Then a paid watch shift at the checkpoint: the badge
   shows more than 18 cp.

## Follow-ups (not built)

- `declare_truce` and `charter_guild` are not offered at the hall yet, because they have no effect in town (truce:
  suspend caravan raids on the realm's roads; guild charter: a guild-only price at the smithy).
- Guards on the street for `fund_watch` (extra watch bodies on patrol, faster pursuit). Today the funded watch only
  pays more.
- The hall's reeve as a talking resident (ValleyTalk) instead of a door card. A visible door that swings open.
- The K sheet's promote button should go through the hall, or be removed (PC lane `game/ui/`).
- Settlement-level reputation (`get_settlement_rep`) gating something, such as the Flagon's back room.
