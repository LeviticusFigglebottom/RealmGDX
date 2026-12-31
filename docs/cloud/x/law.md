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
| Witnesses | `CrimeWitness` sight line | the same; a **named** witnessed crime posts a **bounty** (`TrialSim.record_crime`, the watch's own fine clamped 10..40) and the first witness raises the **hue and cry** to the nearest guard within 40 m (he takes the warrant on the watch's next hour; carried by the walked town's frame, so a headless session keeps the old nightly-report chain) |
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
  10..40 (each crime wears off on its own); a slot's total bounty is held at 120 (`economy.price_band`'s default 4 x the base fine of 30); a court fine is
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

`game/tests/life/test_life_law.gd` (registered in `tools/ci/run_godot_headless_ci.ps1`), from New Journey by player
commands only (walk, face, interact, card buttons, quick save / quick load); time passes by a night at the Flagon,
waiting in the cell or the alley, and the living clock. **22/22** (LW0-LW21), exit 0, 0 script errors, 0 orphans
(about 11 minutes headless on the shared box; it waits real seconds for the stalls to open and the guard to walk).

| Gate | What | Result |
| --- | --- | --- |
| LW0 | New Journey boots with the law provider | PASS |
| LW1 | a night at the Flagon runs the clock to 07:00 | PASS |
| LW2 | a manned stall | PASS |
| LW3 | theft witnessed and named: bounty 22, wares marked stolen, hue and cry to the captain | PASS |
| LW4 | the guard walks up; the arrest card offers "Go quietly" | PASS (about 75 s) |
| LW5 | the lock-up, 11 h, pack held, bounty 22 -> 0 | PASS |
| LW6 | walking off puts you back in the cell | PASS |
| LW7 | quick save / load mid-sentence keeps release tick and held goods | PASS |
| LW8 | sitting it out (660 min) lets you out with the goods | PASS |
| LW9 | the hooded man after dark | PASS |
| LW10 | **planted fault**: disguise refused at 130 < 150, purse and disguise unchanged | PASS |
| LW11 | the job: well drop, reward 20, heat 0.20 -> 0.25 | PASS |
| LW12 | fence pays his quote (30) for the stolen goods | PASS |
| LW13 | disguise bought (150) and worn | PASS |
| LW14 | disguised theft with nobody within 2.5 m: not identified, no bounty, no charge | PASS |
| LW15 | an honest stall refuses the stolen wares (`stolen_goods_rejected`) | PASS |
| LW16 | hood off in the alley; the next theft is named, bounty 22 | PASS |
| LW17 | disguised again: the warrant stands, the guard does not come | PASS |
| LW18 | the fence buys the later goods (+44) | PASS |
| LW19 | the assize: plead guilty, 2 eyewitnesses, fined 25, bounty 22 -> 0, warrant closed | PASS |
| LW21 | a night later the syndicate's heat has fallen back toward its floor | PASS |
| LW20 | 0 script errors, 0 orphan nodes (checked last) | PASS |

## Gates run (this branch, headless Linux)

| Gate | Result |
| --- | --- |
| `test_life_law` | 22/22, exit 0 |
| `test_valley_life_hook` | 5/5 |
| `test_ws5b_watch_pursuit` | 14/14 (failed 5 on the first cut: a zero-bounty charge at the cap wore off at once and closed the warrant; fixed: each crime keeps its own bounty, the total is held at the cap) |
| `test_valley_crime_chain` | 28/28 (failed 1 on the first cut: the hue and cry told the watch at once in a headless session; fixed: the cry is carried by the walked town's frame) |
| `test_valley_deeds_live` | 18/18 |
| `test_ws5c_one_purse` | 22/22 |
| `test_m7_craft_crime_integrated` | pass (exit 0) |
| `test_crime_chain` | 46/50, the 4 known pre-existing failures (carter facing away / rumour reach), unchanged |
| `tools/ci/data_tools_ci.sh` | 69/70; the one failure, `fork_drift doc check`, was a stale `docs/FORK_DRIFT.md` summary (the game's `trial_sim.gd`, `disguise_sim.gd`, `crime_witness.gd` now differ from their spike copies); regenerated with `--write-doc`, that gate re-run alone: fresh |
| `tools/ci/overhaul_checks_ci.sh` | OK: 69 pytest passed; gates 2 PASS, 4 NEEDS_PC (report-only) |
| save_audit `--check` | OK, 475 entry points, 225 rows |
| theme_lint | baseline 13067, 0 errors |
| raw_rng_lint | 0 |
| l10n_lint `--strict` | 0 / 0 |
| input_lint `--strict-raw` | 0 |

## PC photo list (nothing here was rendered; any render would be `llvmpipe / NOT GPU-verified`)

1. **The lock-up**: behind the road watch's checkpoint east of the village (about x 56, z -10), any hour: a timber
   pen of eight posts and two rails. Steps: steal at a stall in the morning (07:30-17:00), wait by the stall for the
   guard, choose "Go quietly": the player stands inside the pen; E at the gate shows the card.
2. **The hooded man**: behind the Sunken Flagon (about x -28, z -29), 19:00-05:00, with a lantern. E: the fence card.
   By day the same spot shows the empty-alley card. His body comes from `CrowdRigFactory` only with a display; a
   headless probe built the lock-up mesh (864 vertices) but the rig factory gave no body there, so check on the PC
   that he stands, faces the Flagon's door and holds the lantern.
3. **The assize**: 3.5 m west of the assize waystone (about x 1.3, z -12). With a bounty, E shows charges and
   witnesses and the two pleas.
4. **The drop**: the village well's stand point (about x -8.5, z 9) after taking the fence's job: "[E] Leave the parcel".
5. **An honest stall refusing**: any manned stall with stolen wares in the pack: "Offer ... the goods in your pack".

## Follow-ups (not built)

- Escape from the lock-up (pick the lock, a bribe to the guard); a guard body standing at the pen.
- Laundering at the fence (`UnderworldSim.start_launder_item`) and the heist sim (`UnderworldHeistSim`) as later jobs.
- Defence verbs beyond the pleas (challenge a hearsay witness, bribe the magistrate) on the assize card.
- The assize and the lock-up as voxel structures in the site plan (they are a spot and a plain mesh pen today).

## Repair after QA audit 1, item 9 (branch `claude/cloud-x-fix-crime`)

What a player meets now (QA PLAY_2 chaos findings 1-4, 7, 8 and round 2 item 8):

| What | Before | After |
| --- | --- | --- |
| Wanted records | three: TrialSim (the Crime screen), ValleySurfaces `wanted/bounty/fines` (the session's player state, the road patrol), the watch's arrest goal; the granary's Chronicle deed posted its own witness-less Arson (120) beside the law's | **one**: `ValleyLaw.record(slot)` = TrialSim's bounty and open charges + the watch's warrant. `ValleySurfaces.player_state` reads `wanted`/`bounty` from it (`law_record`), and its fines (a bailiff's, a road patrol's, a loan in default) are mirrored into it as charges in their court as they are issued, paid or resisted (`law_fine` -> `ValleyLaw.on_fine`; `fines_due` keeps the bus's own sum). The granary's `perform_deed` is called with `witnessed = false` from `ValleyDeeds`, so arson is charged once, from its own witnesses |
| What the watch names | the warrant's one crime ("wanted for theft") and its fine | the **charge sheet**: every named crime of yours somebody in town remembers (a witness, someone told, or the victim: the watch acts on the victim's word in the night) is charged once (`ValleyLaw.charge_known`); the arrest card shows "Charged with: arson and theft" and asks their summed fine (capped at 120; `DialogueService.arrest_fine_fn`); paying answers exactly those charges and closes their warrants |
| Resist | angry toasts, nothing else | an Assault on the guard (subkind `resist_arrest`) charged with its own bounty, the guard's blow (15 hp, never below 1), the warrant stands, the card comes back 4 s later; the Flagon will not give a room while a warrant stands (`ValleyLaw.refuses_rest`, in `LivingValley.action_rest_tavern`) |
| The assize | heard only what had a bounty; "hears 0 eyewitnesses ... guilty" for a guilty plea | hears the whole sheet (`charge_known` + the warrant first); a guilty plea reads "You confess to arson, resisting the watch and theft before ..."; within 4 m of it the watch lets a wanted player go before the court (`ValleyLawLife.COURT_HOLD_M`; also why `test_life_law` LW19 met the arrest card there) and an arrest card is put away once you are 8 m from its guard. "Pay what is posted on your name" pays the bus's fines (a loan in default) |
| Theft | 4 coppers | a share of the till: 1/8 of what the keeper holds, 4..20 coppers |
| The lock-up | "0 things back in your pack", a stale "47 hours left" after sitting it out | "Time served. Off you go." when nothing was held; sitting it out ends the sentence |

Not changed, with evidence: the watch only coming at the hue and cry or the night's report (finding 5; the curfew, then
never enforced, is kept since [night.md](night.md)) is the watch's schedule, not the record; the fence's hours (finding 9) are right (round 2
corrected it); striking townsfolk (finding 10, `living_valley.gd` `_melee_foes`: blows resolve only against combat
encounters and the wild) is an owner decision: it would need the residents as melee targets (lock-on candidates and
`apply_player_melee_hit` on `ValleyResidents` agents), an Assault/Wound deed through `ValleyDeeds.record` on a hit
(the charge then follows as above), and the resident's answer (flee, call the watch, fight back).

Test: `game/tests/life/test_fix_crime.gd` (CR0-CR12, registered in CI), from New Journey by keys through
`Input.parse_input_event`, card buttons and the step walk.

## Charged when it is seen, at a price that hurts (QA audit 2 #4; branch `claude/cloud-x-crime2`)

| What | Before | After |
| --- | --- | --- |
| Unseen arson | nobody saw it, yet the granary's keeper (at home) named you to the watch at the night's report, ten hours on | **the fire lights your face**: in the twenty seconds it takes to catch (three of them grace to run) anyone awake with a clear line who sees you within 25 m of the blaze (from 40 m at most) names you, and it is charged there and then (`ValleyLaw.watch_blaze`). Whoever comes later is a witness of the fire, not of the hand that lit it (agreed with the PC dungeons lane's `valley_fire_alarm.gd`). Nobody saw: nobody is charged, and the keeper names no one he did not see (`PeopleEnums.DF_UNSEEN_BY_VICTIM`; only where real sight lines are given) |
| A theft only its keeper knows of | charged when the watch came, or in the night | the keeper counts the till on the next hour: it is on the sheet then, and the captain is told (`ValleyLaw.charge_known_live`) |
| Its price | 40 on the sheet, 20 after a plea | **the bread it cost**: the measures that would lift the shortage at the market's price (`ValleyDeedConsequences.shortage`), 160..300 coppers; any other building 80. It stands on top of the petty cap of 120. A plea halves the fine for theft, never the granary's. A purse too thin goes quietly: half the fine in hours, 48 at most |
| The warrant | the watch's next hour | the guard who hears the cry takes it at once; a fire is heard by the whole watch, and at night the bell gets the captain up |
| The watch and a walking player | 2.1 m/s against a walk of 2.8: never an arrest | he walks briskly to a player who waits and follows at 3.7 m/s one who walks off: a walk is caught, a sprint (5.0) gets away; beyond 120 m he goes back to his rounds |
| Standing at the assize | a sanctuary for ever (likely why nobody came to QA from 04:00 to 05:00) | 30 seconds to give yourself up, then he comes there too |
| The plea | charges could be added between the card and the confession | the clerk's sheet is made whole when the card opens: you confess to what you read |
| The stocks | two hours in words | the two hours pass there and then |
| A fresh charge after the cells | a late report charged an answered crime again | going quietly answers every crime of yours; the law keeps the newest 64 answered events (saved, `PLYR.valley_law.answered`) |

Test: `game/tests/life/test_crime_seen.gd` (CS1-CS9, two journeys). PC: burn the granary at 18:00 and stay (who
points, the captain's stride as he follows you round the square); the assize card's "Charges" line.

## Six thefts and nobody saw (2026-12-23)

`test_life_law` was red in about one run of four (LW3/LW4, at times LW10/LW16/LW17 after it): six thefts among people and no witness.
Two faults in the game, both met by a player:

- **One throw of the notice die an hour.** `CrimeWitness` drew "did they notice" from (seed, person, tick), and the
  valley's store tick moves an hour at a time. Whoever missed the first theft was blind to every other one until the
  next hour, from three metres too. Which hour, and who stood near, came from real seconds, so it changed from run to
  run. Now the n-th deed of a tick takes the n-th number of the same cursor (`deeds_this_tick`). The first deed of a
  tick draws what it always drew, the chances are unchanged, and asking before the deed still gives the deed's answer.
- **The sight line went to the thief's feet**, which the stall's counter hides, so even the keeper looking straight at
  them had no line. `ValleyDeedsPresenter._los` now looks for the chest (`BODY_M`), then the feet. The burning
  granary's look round uses the same rule.

`test_crime_notice` (seconds, no valley) holds both, each with its planted fault: with one throw an hour 47 of 200
sprees of six, done 6 m from a bystander half turned away, go wholly unseen; with one per deed, none.

### Close and facing sees it (branch `claude/cloud-sk-magic-law-next`, on top of the above)

Measured in the walked market (18 moments over three days, every kept stall, 75 theft spots): of 28 people within 10 m,
facing the thief, the rule before both repairs saw with 8; now with 25, and the other three stood behind a stall that
covers a man. Spots where nobody saw fell from 44 to 20; at 13 of the 18 moments a thief who looks about still finds a
stall nobody watches.

- **No die for whoever is close and facing.** One throw a deed still let one in five look straight at a theft 6 m off and
  miss it. Within earshot (4 m), or within 10 m and facing (60 degrees either side), they see it. The die is left for the
  doubtful edge: 10 to 18 m, or the corner of an eye.
- **The body that shows is the body as it stands.** Crouched behind a chest-high stack you are hidden. A cast from the
  hand is judged at the hand, the chest or the head, not 1.2 m above the hand, which looked over walls.

What a player reads: nobody within 4 m, nobody within 10 m looking this way, or something between that covers your
height. Magic uses the same eyes. The knob, the Deed, the hood and the roguery keys are as they were. More thieves are
wanted by night, and the inn gives a wanted player no bed (`ValleyLaw.refuses_rest`): `test_w_ledger_law` WL11 pays the
fine first when its theft was seen. Test: `game/tests/life/test_witness_rule.gd` (WR1-WR9, seconds).


## Silencing a witness (spec G053, 2026-12-23)

Somebody saw it, or heard of it. The player can go to them before (or after) the watch does. Nothing new was built: the
talk's Bribe and Threaten, the people's memories, the charge sheet and the assize are joined by one mark.

| | |
| --- | --- |
| Where | in talk, on the **Bribe** and **Threaten** rows. The one you robbed works behind a counter and cannot be walked up to, so the stall's card has a row for it: "Have a quiet word with Dain about what you took from his stall" |
| What they say | "Pay her to forget what she saw at the stall (28 coppers)", "Make him afraid to speak of what he saw at the stall" (`ValleyLaw.silence_stake`, `known_words`). All they know of you is one matter, the gravest named first |
| To whom | only somebody the player **can know of**: the witness the notice named ("Tessa saw you"), the one it was done to, or whoever has said it to the player's face ("What do folk say of me?" finds the "2 others") |
| The price | the crime's own fine, up to half more from the honest and up to half more from the greedy, half from one who only heard; a **victim wants what was taken (coin and ware) besides**, so a robbed keeper costs more than the theft gave. At least 10 a crime, 600 in all |
| Coin taken | they say nothing of it **for good**: no gossip, no night's report, no word on the hour, no place at the assize. The Bribe itself is known to them alone |
| Coin refused | a very honest one (60 or more) always refuses; an honest one (30 or more) or a guard tells the watch there and then: **offering a bribe** is a charge of its own, and they are its witness. Anyone else only says no. The answer is the same all day |
| A threat that works | the same silence, of the threat too, for **1 to 7 days**: two for most, up to seven for the timid, one for the bold (`PeopleSim.fear_days`). Then it all may come out: the crime and the threat, two charges. Coin can replace fear |
| A threat that fails | always told: **making threats** |
| Being seen at it | whoever stands within 6 m and looks (`ValleyDeeds.TALK_SEEN_M`, the witness rule's own sight) is a witness of the bribe or the threat |
| What is on the sheet | stays there. The panel says "The charge stands, with one witness fewer". The assize hears fewer (`court_witnesses`), the case weighs less (each eyewitness is about 28 points of TrialSim's score), and its card says how many who know "will not speak" |

The odds are Bribe's and Threaten's own (`attitude_p`). For silence the coin's worth counts up to four days' living (the
price is already fair), honesty weighs once more, and a grave crime (a fine of 80 or more) or one done to them is
harder: with nobody's temper changed, Dain takes it 81 times in a hundred, Vela 47, Wendel 24.

**How it holds.** `PersonStore.silenced`: "person:event" -> 0 (paid) or the tick the fear ends. The memory is not
touched. `PeopleSim.keeps_quiet` (the mark, or `is_bought`) is asked by gossip, the night's reports, the guards, the
sheet (`_remembered_by_others`, `_teller_of`) and the court. The Bribe or Threaten deed carries the crimes it is about
(`silences`) and their gravest as its cause. A crime added later to the same chain needs nothing here; with no words of
its own in `known_words` it reads "the poaching".

**Changed besides.** In the walked town, who sees a bribe, a threat or a yielding in a talk is now a matter of sight
within 6 m; it was whoever the schedule had at the inn, wherever the talk was. Bounties wear off before the
hour's new charges are posted, so a crime that comes out after days away is not let go in the same breath. Somebody who took a bribe no longer
reports that same bribe in the night (`nightly` did not ask `is_bought`).

**Limits.** No eraser: it costs more than the theft gave, each witness is asked apart, a guard who has heard the cry
still comes, and what he knows he says in court. Going to a guard with his warrant in hand opens the arrest, not this.
Killing a witness is still not possible in town (`living_valley.gd` `_melee_foes`: blows meet only combat encounters
and the wild); what it would need stands under "Not changed, with evidence" above, and then a `Kill` that ends a
memory: `court_witnesses` and `_remembered_by_others` do not ask today whether somebody is alive.

Tests: `test_silence_rules` (numbers, control and planted faults, no walked town) and `test_life_silence` (from New
Journey). PC: a stall just robbed, E, the card's quiet word and the talk panel with the two long rows; the panel's line
after it; the assize card with "Will not speak".

## A warrant shuts doors (SP S26)
While a watchman holds a warrant and no hood hides him, the keepers of the market know it. By nature (`ValleyRegard.keeper_manner`): the greedy
and the deceitful sell half as dear again, the honest and the timid will not trade at all (a hand or a word may still cross the counter), the
rest serve and warn him. The smith gives no shift; the inn gives no room, as before. All of it ends with the warrant. Words and the price:
`data/progression/regard.json` `keepers`. Nothing is saved: it is read from the law's own record. Test: `test_life_wanted`.
Not there: the market page by its own key, the settlements of the country, the craft stations.

## Penance (A48, for cloud CT's temple)
`ValleyLaw.atone(slot, share := 1.0)` lowers the town's book of his infamy (`PersonStore`): by `ATONE_MOST` (0.10 of 1.0) at most, once in
`ATONE_DAYS` (7), never while a charge is open or a sentence runs. It touches no bounty, charge or sentence. `atone_state(slot)` says beforehand whether it
may be done and why not (`clean`, `open`, `serving`, `early` with `days`). The realms' ledger (`FactionLedger`) stays as it is. Words, card and penance are
CT's. Saved: `atoned_day` in `PLYR` `valley_law`, optional. Test: `test_silence_rules` SR12.

## The witnesses speak (A36, 30 December)
At any bench (the assize of Belorgard, the court of a town of the country) the card has a row more: **"Hear the witnesses first"**. Up to two of those who can speak of his charges say their piece, eyes before ears: by the crime (theft, fire, blows, other), by
how they know it (done to them, saw it, heard it) and by their nature (honest, greedy, timid, hot). He may answer each once, in the one way that suits this one:

| The witness | He may | Tried as |
| --- | --- | --- |
| only heard of it | "Were you there yourself?" | charm, much easier |
| saw it at night (21 to 5) | "How well does one see at that hour?" | charm, easier |
| frightens easily | say nothing, and look at them | a threat |
| likes him | "You know me. Is that like me?" | charm, easier |
| anybody else | "What was I wearing, then?" | charm |

- **What it does:** swayed, their word weighs a third of what it did; if it goes wrong they are surer and it weighs a third more. The hint says in words how it stands. "Let it stand" changes nothing.
- **Who does not want it need not:** pleading works as before; whoever pleads not guilty hears the same two on the verdict's card.
- **Bounded:** one answer to each for one crime, the same whenever it is asked (no gain by F9); it is gone with the verdict. It is no crime of its own.
- **Mended on the way:** the dead were called as witnesses.
- Code `game/scenes/valley/valley_hearing.gd`, words `data/themes/fantasy/law/testimony.json`. Proof: `test_hearing_rules` (seven rows, faults planted), `test_life_silence` LS4h (by the card's rows, from New Journey).
- **To photograph:** Belorgard, the assize waystone, any noon after a theft that was seen: the court's card with the new row, a witness's card, the verdict with both speeches at the largest text size: does it fit?

## Threat and bribe by what he can do (P32, 30 December)
Charm went by what he had learnt; the threat went by Might, name and the listener, the bribe by coin and the listener. Now a **threat also reads his best weapon skill** and a **bribe his roguery** (`arms`, `sleight` in `data/dialogue/attitudes.json`), in ordinary talk and when a witness is asked to be silent. From nothing to
level 150 a threat to one and the same person went from 45 to 59 in a hundred, a bribe from 64 to 73. An honest one still takes no coin. Proof: `test_hearing_rules` HR7.
