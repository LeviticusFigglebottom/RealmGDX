# The night: a curfew that is kept, and somebody in the dark (cloud X)

Branch `claude/cloud-x-night`. Rules `game/scenes/valley/valley_night.gd` (`ValleyNight`), the walked town
`valley_night_life.gd` (`ValleyNightLife`, provider `night`), the record of sentences in `valley_law.gd` (`ValleyLaw`). Numbers and words: `data/progression/night_live.json`. Hours of a curfew:
the town rhythm's (`data/themes/<theme>/towns/rhythm.json`, `curfew.from` 21, `until` 6).

## What the player meets

| What | Before | Now |
| --- | --- | --- |
| The curfew | the notice board said "Curfew at dusk" (`town.notice.unrest.here`) when unrest reached the town, the taverns shut by `TownRhythm` in war, unrest and siege, and nobody asked anybody anything | **one** curfew: `ValleyNight` proclaims it when the town feels unrest, a siege or a fire. The board, a notice and the journal say from when to when, for how many nights (4) and on which morning it ends; an hour before it begins he is reminded. The bell, the taverns' hours and the watch read the same one |
| Out in its hours | nothing | a watchman who **sees** him (`CrimeWitness`, with the law's own observers, so the sight of fog and dark that lane WE puts on the rows counts here too) hails him, walks up (`ValleyWatchPursuit`) and asks. Once a night |
| His ways out | - | **a word**: who he is (`ValleyRegard`: sworn and above pass, a known face is sent home, a stranger's name is no answer); true work of today (a paid shift anywhere, a watch or a guard's shift) always passes; any other reason is weighed (presence, his opinion, charm perk, known or hooded). **Coin**: 15 coppers, or 9 into his glove, which an honest one refuses, and then it is 30. **The lock-up** until six, free of charge. **His heels** |
| Running | - | he has two and a half seconds' start; a sprint outruns him (twelve paces ahead he is lost in the dark, about seven seconds), a walk does not. Caught: 30 coppers, or the lock-up when he cannot pay. Away: 20 coppers are posted on his name at the assize and that watchman thinks less of him; under a hood nobody knows whom to post |
| No curfew | nothing | the night watch says a word when he passes within seven paces, once a night, by his rank if he has one |
| Somebody in the dark | nobody | some nights (about two in five, never two running, at the latest after three quiet ones; only while he is out near the market between 22:00 and 04:00) one of the town's people gets up. **A thief** forces a keeper's shutter: real coin goes from the keeper's purse to theirs (a sixth of it, 5 to 24) and is hidden behind the rain butt in the alley. **A parcel** of two stolen wares goes from the alley to the well |
| What he can do (E) | - | **stop** them (might, boldness, his rank; they may run): the money goes back, or the parcel is his, and the syndicate minds; **call the watch**: within 70 paces one comes, takes them by the arm and leads them to the lock-up, else they run and it is his word at the assize; **follow** (closer than four paces for four seconds and they bolt; within fourteen, or in sight, he sees where it goes): he finds the hiding place and may bring the money back or keep it; **look away**, for nothing (they remember it kindly; the syndicate too) or for a third of it |
| Told and caught | - | a **case on the bench's docket** (`ValleyCourt`), with what was taken and how sure it is; caught, the law's record holds them until 08:00. A player with a seat hears it at the bench as any other case. Guilty, the keeper has his money back and gives a part of it to whoever told |

Who asks whom: a proclamation is never followed by a stop within the hour; nothing begins while he sleeps, waits behind a
card, serves, is sought on a warrant, fights, travels or is below ground.

## Consequences and bounds

- Every coin comes out of a purse and goes into one (`PersonStore` wealth, `ValleyLaw.pay`); a guilty verdict gives the
  keeper his money back, and he gives a quarter of it, at least 1 copper, to whoever told (not to one who judged it himself).
- Opinions move by the store's own rules: the thief and their people hold it against who told (an `Accuse` deed of the
  player, -220 and -110 per mille); the one stolen from thinks better of him (+90, +120 when it was brought back). Who
  judged is remembered by the bench's own deed (`Imprison`, `Accuse`, `Free`), known to the sentenced and their kin.
- Four nights of curfew, then a week without one, however troubled the town is. A far-off war is no reason for one: it
  would last for months. (The taverns of Belorgard now also keep to this one curfew; towns down the road keep theirs by crisis.)
- One stop, one word, one affair a night. Whom the bench had keeps his hands to himself for two weeks.
- A theft nobody told of is no case: the bench's docket passes over it (`ValleyNight.unknown_deed`).

## The record of sentences, and where it joins the people lane's court day

`ValleyLaw` carries a townsman's sentence as it carries the player's. Ask it with the session (`ValleyLaw.of(session)`):

| Call | What |
| --- | --- |
| `sentenced(sid := 0) -> Array` | everybody under a sentence now, the oldest first: `{person, key, name, what, charge, from, until, judge, judge_name, judge_slot, sid}`; `what` is `HELD` (until the bench opens), `STOCKS` or `GAOL`; ticks; `judge_slot` -1 when no player judged |
| `sentence_of(person)` / `sentence_of_key(key)` | the same for one, `{}` when free (or when it has run out) |
| `sentence_person(person, what, minutes, {judge, judge_slot, charge, from})` | a new one (replaces one still running) |
| `end_sentence_of(person)` | let out, acquitted, pardoned |

`ValleyCourt.town(sid)["stocks"]` and `["gaol"]` stay as they were for reading: they are filled from the record at every
call (`_from_law`; `HELD` shows among `gaol`), and a row written there by hand (an older save) is taken into the record
at the next call. `ValleyCourt.judge` writes the record where it wrote the rows.

Joining points with `origin/claude/people-bearing` (read at 069f32d5b; nothing of it is copied here, and nothing here was
run together with it):

1. `ValleyCourtDay._custody` and `ValleyCourt.absences` read `town(sid)["stocks" | "gaol"]`: they need no change, a sentence
   from the record reaches them. The held thief stands by the watch's post in the night with them; without them he is led
   to the lock-up's door and then goes home (this branch builds no custody).
2. `ValleyCourt.judge(slot, case_id, verdict, reeve)`: keep their head and this branch's three lines in the sentence's `match`
   (`sentence_person` with `judge = judge_pid`, `judge_slot = slot`, so the reeve is named with slot -1) and
   `ValleyNight.on_verdict(s, cs, verdict, slot)` before `last_verdict`.
3. `ValleyCourtDay.why_not` answers `locked_up` while `Agent.kept` is set, so a held thief's case waits; the hold ends at
   08:00 (`told.hold_until_hour`) and their bench sits at `sit_hour` 10.
4. `ValleyCourtDay.reeve_verdict` does not know a reported case's `proof` (90 caught by the watch, 70 he saw the hiding
   place, 45 his word, +25 by rank) and gives the stocks only for violence, so a thief caught in the act is fined at most.
   To be decided there: `proof = int(cs.get("proof", ...))` and `Theft` with proof 90 to the stocks.
5. `Agent.summoned` has the name and meaning of that branch: take its version of those hunks in `valley_residents.gd` and
   `valley_talk.gd`.
6. Who judged is remembered there already (`_reeve_deed`, the kin's `learn_fact`, `_remember`): nothing added here.

## Saves

`valley_court` (CRIM, shared section), two optional keys: `sentences` and `night` (docs/SAVES.md). An older save opens with
none; its rows in the stocks and in gaol are read into the record. An affair under way when he saves is over when he
loads (they got home); a stop too. Bodies are never saved.

## Tests

`game/tests/life/test_life_curfew.gd`, `game/tests/life/test_life_sentence.gd` (New Journey, keys, F5/F9, planted faults;
the second as somebody with a seat on the bench).

## For the PC to photograph

- 21:30 to 23:00 on a curfew night on the watch's round (loops A and B): the hail, the watchman walking up with his spear, the card.
- About 23:10 at the market's stalls on a thief's night: the kneeling figure at the shutter, then the walk to the alley
  behind the Flagon; and being led to the lock-up behind the checkpoint, the watchman a step behind.
