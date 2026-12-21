# B2 part 5: law in the walked valley (cloud X, 2026-12-21)

Branch `claude/cloud-x-law`. The rules are the existing models': `CcSession` (`TrialSim` bounties and trials,
`DisguiseSim`, `UnderworldSim` fence, goods and contracts) and Belorgard's `PersonStore` (witnesses by sight line,
warrants, the watch). New glue: `game/scenes/valley/valley_law.gd` (`ValleyLaw`, the GameSession subsystem
`valley_law`) and `game/scenes/valley/valley_law_life.gd` (`ValleyLawLife`, the `law` provider on the valley's
interact key through `ValleyLife`).

## What the player meets now

| What | Before | After |
| --- | --- | --- |
| Theft at a stall | coin from the keeper, witnessed | the same, and the stall's wares go in the pack **marked stolen** (`UnderworldSim.register_item`, `stolen = true`) |
| Witnesses | `CrimeWitness` sight line | the same; a **named** witnessed crime posts a **bounty** (`TrialSim.record_crime`, the watch's own fine clamped 10..40) and the first witness raises the **hue and cry** to the nearest guard within 40 m (he takes the warrant on the watch's next hour) |
| Disguise | a Ledger button with no effect | **bought from the fence** (150 coppers), put on and taken off in the alley behind the Flagon. A disguised crime is witnessed but **not identified** unless a witness stands within 2.5 m (`CrimeWitness.identifying`, no roll); then it is seen through (`DisguiseSim.mark_blown`). While it holds, the guard with your warrant **does not come** unless he walks within 2.5 m. Each crime wears it 0.25 (DisguiseSim integrity); at the model's torn line (0.45) it is thrown away: two crimes per disguise |
| Fence | router ops only | **the hooded man behind the Sunken Flagon**, 19:00 to 05:00 (by day the alley is empty; "wait in the alley until dark"). Buys stolen goods at his cut (`UnderworldSim.sell_to_fence`), sells the disguise, gives the syndicate's job |
| Honest stalls | - | a stall card offers "Offer the goods in your pack"; stolen wares are **refused** (`sell_to_legal_merchant`, `stolen_goods_rejected`) |
| Syndicate | headless | **one job a night** from the fence for the Nightmarket Cutpurses: carry a parcel to the village well (E there), come back for the pay. Reward 20..40 by standing, heat +0.05 (`UnderworldSim` contract) |
| Arrest | pay / jail / resist card | the same card; **pay** answers the bounty; **go quietly** is the cell |
| Prison | "jailed" had no place or time | **the lock-up**, a timber pen behind the road watch's checkpoint (`road_patrol` prop). Sentence = fine / 2 hours, 4..48 h of the game clock. The pack's goods and stolen wares are **held** and given back on release; the gate is locked (walk off and you are back inside); E at the gate: wait an hour, or sit it out. Survives quick save and load |
| Trial | U panel | **the assize** beside the assize waystone: E, then plead guilty or not guilty. `TrialSim` with Belorgard's own witnesses (everyone who holds the crime: hops 0 saw it, hops 1+ heard it), the town's noble as magistrate (his traits). Verdict: acquitted, fined (from the purse, never above 120), stocks (2 h in the lock-up), gaol (4 h a day of the sentence, 4..48 h in the lock-up) or outlawed. A verdict closes the charges' warrants |

## How it is regulated (docs/VISION.md 2.1)

- **Mean: nobody is wanted.** Every open crime's bounty wears off 6 coppers a game day (`TrialSim.decay_bounties`);
  at 0 the crime is let go and its warrant closes (`PeopleSim._close_warrant`), so the guard goes back to his rounds.
- **Bounded fines and bounties.** One crime's bounty is the watch's fine (`DialogueService.arrest_fine`) clamped to
  10..40; a slot's bounty never passes 120 (`economy.price_band`'s default 4 x the base fine of 30); a court fine is
  paid from the purse and never more than 120; an outlaw verdict's bounty is clamped to the same cap.
- **Bounded sentences.** 4..48 hours; stocks 2 hours.
- **Syndicate heat.** Every fence sale (+0.04) and job (+0.05) raises the Nightmarket Cutpurses' heat; it falls back
  0.03 a day to where it started (0.20). At `UnderworldSim`'s lockdown cap (0.85) the fence will not deal.
- **Disguise.** A fixed rule (2.5 m), not a roll; worn out after two crimes; costs 150 coppers, more than a new
  journey's purse, so the fence's job or a sale comes first.
- **Hue and cry** only for a named, witnessed crime, and only to a guard within 40 m: the existing nightly reports
  still carry any other crime to the watch, and a warrant the watch takes that way gets its bounty too.

## Save rows

| Data | Chunk | Where |
| --- | --- | --- |
| sentence (start, release, hours, reason, held goods and wares), disguise owned, crime-event map, fence job, decay day | `PLYR` slot, subsystem `valley_law` | `valley_law.gd::to_dict/from_dict` (row added to `docs/SAVES.md`) |
| bounties, trials, disguise worn, fence goods, heat, contracts | `CRIM` (existing `crime_page`) | `CcSession.to_save_dict` |
| warrants, the player's captive flag | `CRIM` (existing `people`) | `ValleyPeopleSave` |

## Edits outside the new files

- `game/scenes/valley/valley_session.gd`: one line in `_register_session_subsystems` (`ValleyLaw.register(self)`).
- `game/scenes/valley/valley_life.gd`: one line in `register_all` (`add_provider("law", ...)`).
- `game/scenes/valley/valley_deeds.gd`: `record()` asks `ValleyLaw.identify` (a disguised, unnamed deed is journaled
  with no agent) and calls `ValleyLaw.on_deed`; `steal_from_stall` lifts the wares and pays an unnamed thief's coin.
- `game/scenes/valley/valley_deeds_presenter.gd`: the arrest outcome goes to `ValleyLaw.on_arrest`; the watch holds
  off while `ValleyLaw.holds_watch` (cell, trial, disguise); the stall card's "offer the goods" choice.
- Models: `TrialSim.resolve_crimes` / `decay_bounties`, `DisguiseSim.mark_blown`, `CrimeWitness.identifying`.
- No edits in PC lanes (`game/rig/`, `game/ui/`, menus, settlement, region, dungeons, spells); `ValleyLawLife` uses
  `CrowdRigFactory`, `RigAnimator`, `ResidentPoses` and `AiProps` read-only, and only with a display.

## Test

`game/tests/life/test_life_law.gd` (registered in `tools/ci/run_godot_headless_ci.ps1`). RESULTS_PLACEHOLDER

## PC photo list (nothing here was rendered; any render would be `llvmpipe / NOT GPU-verified`)

1. **The lock-up**: behind the road watch's checkpoint east of the village (about x 56, z -10), any hour: a timber
   pen of eight posts and two rails. Steps: steal at a stall in the morning (07:30-17:00), wait by the stall for the
   guard, choose "Go quietly": the player stands inside the pen; E at the gate shows the card.
2. **The hooded man**: behind the Sunken Flagon (about x -28, z -29), 19:00-05:00, with a lantern. E: the fence card.
   By day the same spot shows the empty-alley card.
3. **The assize**: 3.5 m west of the assize waystone (about x 1.3, z -12). With a bounty, E shows charges and
   witnesses and the two pleas.
4. **The drop**: the village well's stand point (about x -8.5, z 9) after taking the fence's job: "[E] Leave the parcel".
5. **An honest stall refusing**: any manned stall with stolen wares in the pack: "Offer ... the goods in your pack".

## Follow-ups (not built)

- Escape from the lock-up (pick the lock, a bribe to the guard); a guard body standing at the pen.
- Laundering at the fence (`UnderworldSim.start_launder_item`) and the heist sim (`UnderworldHeistSim`) as later jobs.
- Defence verbs beyond the pleas (challenge a hearsay witness, bribe the magistrate) on the assize card.
- The assize and the lock-up as voxel structures in the site plan (they are a spot and a plain mesh pen today).
