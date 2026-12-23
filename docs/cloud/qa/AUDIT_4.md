# QA audit 4 (2026-12-23, 01:25 UTC): the full grades on Z's batch, saves included

**Trees.** `claude/cloud-z-nextfix` dd651c6cb (first-timer, lord, fighter, trader, chaos-maker, saves) and bb7e9ebd6, the one the first QA
session said YES to (every use point in town, the losing war, the probes). Between the two lie the mixer's cure, one stall price and tests.
**How.** New Journey by button clicks, seed 11, then keys and card buttons. Headless Linux, llvmpipe, **NOT GPU-verified: nothing here judges
the look, the frame rate or the sound.** Drivers: `claude/cloud-qa-nextfix`, `game/tests/qa` and `qa2`.
**0 SCRIPT ERROR from the game and no crash in 22 runs.** (The mixer crash is the first session's find, on the older sha.)
**Where the driver helped:** it has no pathfinding, so where a straight line met a fence it set the body on (11 of the first-timer's 45 walks,
18 of the fighter's 249, 5 of the lord's 12). The run through the town's cards had 3000 copper put in the purse, so that prices shut nothing.

## Verdict

**This is the first tree in which the repairs reach the player.** The first hour is calm and starts by daylight, lessons take their hour, a seen
crime is charged and answered, the luxury run is shut, and a war is declared, fought and ended in a night and a morning.
**What is wrong now sits one step off the main road.** Many of the town's cards are still machines of their own: they pay into purses that do not
exist, let a night pass in no time, and speak in degrees and kilojoules. One deed, burning the granary, earns forty times a day's work. And a horse ridden into the river stays there.

| Area | AUDIT_1 | AUDIT_2 | AUDIT_3 | Now | One line |
| --- | --- | --- | --- | --- | --- |
| Reach | D | C | C | **B-** | War arrives. Every use point in town answers. The country is switched off, and says so |
| First hour | D | C+ | C+ | **B** | 15:00, stalls kept, at most 2 notices in ten minutes, the goal always on screen. A room taken at the Flagon still does not count as going in |
| Town life, work, rest | C- | B- | B- | **C+** | Forge, lessons, barrel, inn are right. The five new houses' jobs take no time at all |
| Combat | C | C+ | C+ | **C+** | Wolves and outlaws fight. The barrow's five foes: ten rounds, 0 swings, nobody came. (QA's walker does not get round the walls to them; that they do not come to him is the finding) |
| Trade | F | C | C | **D+** | The luxury run is gone, and with the roads shut nothing took its place but arson |
| Ruling | F | C | C | **B-** | One war at a time, with a price, answers, a march, terms. The march leaves the sky behind |
| Crime | D | B- | B- | **B-** | Arson is charged within minutes, at 300. It earns four times that |
| Exploring | C- | B- | B- | **not graded** | The first session's explorer played 40 h; not read closely here |
| Saves | D | B- | not graded | **B+** | Six awkward places and four deeds came back whole. The minutes, and the first-person view, do not |
| Writing | C | C | C | **C** | The main road reads well. The stations beside it do not |
| Drawn in (new) | | | | **D** | Two days, ten talks, two evenings with Marta, 85 questions: hillforts, reeds and a good harvest. No quarrel, no side |

## AUDIT_2's ten, on this tree

| # | Item | Now | Evidence |
| --- | --- | --- | --- |
| 1 | War must happen | **Closed**, two faults | Great crown: declared 15:11 for 366 coin, a second war refused with its number, envoys 16:13, march 08:00, won, 98 coin tribute, treasury 25830 -> 25379. Beset crown: 40 men against 183, beaten by 12:21, terms offered, "fight on" works |
| 2 | Other towns | **Open by order** | The country is off; no trip leaves, and the waystone says why. Belorgard renamed is no longer met |
| 3 | The luxury run | **Closed** by the shut roads | The merchant sells most of his pack for 888 on the first afternoon; then there is nothing to trade |
| 4 | Crime unseen | **Closed**, priced wrong | "Maelis sees you by the light of the fire", 300, the sergeant before him 10 to 35 minutes after the fire. See item 2 below |
| 5 | The first evening | **Closed**, one leftover | 15:00; the goal changes its words after dark; met at the door. Leftover: the night at the Flagon (first session's find, met here too) |
| 6 | No progress without time | **Half** | Lessons: an hour, once a day, also after F9. But see item 3 below |
| 7 | One E, one shrine | **Closed**, one slip | One card. At 20:43 it says "The sky is too bright to read", while the fishing weir at 20:16 says "Nobody works in the dark" |
| 8 | The barrow fights back | **Open** | `fix-foes-come` is on the playtest's line, not here |
| 9 | Words | **Half** | X's voice is in. The stations were not swept |
| 10 | The public repository | **Half** | 7 files with a profile path (264 before), all in held folders; `public_lint` 0. 33 DLLs, one EXE and two dump logs are still tracked |

## The ten things that would now help most, in order

1. **The horse must get out of the river. (Z, and the PC lane that owns the mounts; `trial-s4b` 7e57eec6b has it too)** Bramble goes in by W at about (-58, 20), below the millpond, and never comes out:
   five rides in two trees, eight directions each, at a gallop, some with jumps: up and down the bed, never more than 5 m from where she went in. The rider can get down at some spots (3 of 5 tries) and at others
   is told "There is no room to dismount here." The first session saw the whistled horse stop in the same river and never come again. So she is lost, and only a load brings her back.
   Cause of the refusal: `dismount_spot` takes no place with more than 0.5 m of water. Steps: `game/tests/qa/pt2/pt_horseriver.gd`, `qa2/qa_probe_horsewater.gd`.
   *Corrected 01:36 UTC: the first version said the rider could never get down. That was one try at one spot.*
   **Cured, 03:10 UTC:** Z's `0ae4f9763`. On `cloud-z-one` 471e85e2f she climbs out by herself and goes on over dry ground; `test_horse_river` passes there. (3db21c6d alone was not enough.)
2. **Burning the granary must not pay. (W, X)** 60 grain at 3 copper each, burn, sell at 36 falling to 25, pay the fine of 300: purse 1875 -> 2962 in 22 minutes. The stall
   sells any amount at an unmoved price. `qa_probe_grain.gd`, QA_PART=grain.
3. **Work in the town's houses must take its time. (CT)** "An hour's carrying" +6, "a long cold night" on the tower +8, the pots +4, the sledge +10, the night vigil: all five done
   between 07:05 and 07:48 on one morning, and the clock moved 0 minutes for each. The forge and the lessons show how it should be. `qa_probe_townjobs.gd`.
4. **The barrow's foes must come. (Z: bring `fix-foes-come` over with the playtest's line)** Seed 11: ten rounds, 0 swings, nobody came. Seed 5: two rounds the same; in the third he got round the walls to them, killed three
   goblins (100 -> 65), and fell to the last two. So the fight itself is there and is hard; what is missing is that they come. *(Corrected 01:57 UTC: the first version had seed 11 only.)*
5. **The road watch and the stations must use the one purse. (Z; the station owners)** "The road watch paid you 339 coppers. Your pouch holds 699 coppers", with 225 in the purse before and after; again at
   once, 45 each time, for no deed. "Farrier fitted Winter Calkin Shoes (-24 silver)", and nothing is taken. Cause: `slot_rec["coin_cp"]` in `valley_road_encounters.gd`. `qa_probe_patrol.gd`.
   **And standing for one click:** "Stand a night watch, unpaid" there: 0 minutes, standing 0 -> 51. The town sells a house from 10. The card says "standing +0 (now 60)", the house says 51, and the reeve with 60 in
   his book says "I do not know your name."
6. **Draw him in. (MQ)** Two days of asking everybody everything gave no quarrel and no side: see "Drawn in" below. The usurper Brana of Torunholt stands on the wanted board, and nobody speaks of her.
7. **The march and the sky. (U, N)** The host's hour on the road moves the Chronicle and not the sky (61 minutes apart at the first blow). In mid-battle the inn 57 m away sells an hour, and N opens "Pass the time".
8. **Say it in the world's words. (X's voice, on the stations)** "SET_PIN (1/5 pins set, shear 146.4°, torque 680)"; "Tracked Red Deer [^V chevron_hoof] heading 65°"; "Destrier charged at 12.3 m/s (83.4 kJ shock impact)!"; "Salvaged bowstring_coil (x1)"; "Census #3 Filed", as often as he clicks.
9. **A merchant without a trade. (W, lead)** As the first session says: take the start off the list while the roads are shut, or give Belorgard a trade of its own.
10. **One way to own a house. (X, N, W)** Four kinds of deed are on offer: X's cottages, N's plot, a tower or an inn from the town's keepers (518 and 1300), and "Pellaemund Stead is yours for 240 coppers" from a button on the assize waystone.
    The card of the last does not say where it stands (whether it can be walked to was not tried).

**What to cut:** the practice lock's probe, the scent and census buttons, the lance charge and the calkins. They change nothing the player can use, and each breaks the spell.

## Saves

| Saved, then F9 | Came back |
| --- | --- |
| standing; just after V; in the air; in the millpond; in the barrow; there with a foe near | place, purse, pack, quests, health at 100: yes. Can walk: yes |
| after a lesson; a theft; the granary alight; in mid-war with a pledge | every key of the player's record the same; the second lesson still refused; bounty and charge kept; war, host and pledge kept |
| by the title and Continue, from the yard and from inside the barrow | yes |

- **The clock goes back to the hour** (21:45 -> 21:00). `trial-s4b` has the cure (`0b3fd2555`), this tree has not. A wounded man's health was not saved and loaded here.
- First person comes back in third.
- F5 and F9 with a page open do nothing and say nothing. That too is cured on the playtest's line (`5d1dac5a3`).
- F9 took 41 to 67 s here, on a loaded machine without a GPU. The PC must time it.

## Smaller things met
- "You let the iron falchion fall. Press E to take it up." is said of the dead outlaw's weapon (cured on the playtest's line).
- After each outlaw he kills: "Nobody else saw you, but Ketil knows your face. Word will reach the watch through the town's talk." Ketil is the dead man.
- "From up here you can see far across the valley." five times to one player.
- "a tribute of 98 coin The treasury holds"; "fat on the gleanings. the hedge-bank warren"; "the claimant's party number about 12; they are rising."
- Sixty measures of grain make sixty journal entries and sixty notices.
- Horseshoes at Dray's Forge: 3 copper a throw, no time, any number of throws; 3 of 4 won, +15. Too few throws to call it a leak.

## Drawn in (the lead's question of 20:40 ET): two days without a quest page

`qa_play_drawnin.gd` on bb7e9ebd6: seven people on the first day and three on the second, every line the talk offers, a minute in the common room and Marta's whole talk on the first evening, her talk again on the second (the harness set him before her).
**Could he say what this place quarrels about, who stands where, and what he could do? No.**

| What he asks | What he hears |
| --- | --- |
| "How are things in Belorgard?" | From everybody the same good year: "Plenty for all this season", "The barns are full and the ale is flowing", "The Lord has blessed this valley" |
| "Heard any rumours?" | A place to walk to (hillfort, grotto, reeds, warren, wolf den, bandit camp), marked on his map. That part is good |
| the same, for news | "Something bad happened at the caravan road. What, I couldn't tell you. Something." Five people cannot tell him. Once: "the wagons that never came" |
| "Tell me about someone" | One trait a person: greedy, loyal, odd, "the sort who'd follow their lord into the river". Never why, never against whom |

**What is there already and is not used.** Lyra, Orin and Marta each want "the guild seat". That is a quarrel with three sides, and no one of them names the other two. The wagons that never came have a cause in the Chronicle. The usurper stands on the board. Let the first say who
is in his way, the second why the wagons stopped, and the third what the stranger could do about it.
**Good:** rumours lead somewhere and are remembered ("As I told you"); Marta remembers his bribe the next evening: "You've been greasing palms - mine, for one."
**Repeated:** of 149 different sentences 36 came from two or more mouths; "Salt of the earth", "loyal as an old dog", "Even the ducks look pleased" and "the guild seat. And then the guild seat again, but bigger" wear out in one afternoon.
**Slips (X's voice, MQ):** Marta is a merchant in her yard, "the best chandler in Brackenford" by her own fire, and a trader the day after; Harl of the stall is a "ditch-digger"; "Everyone knows Odile is never misses temple"; "the day they stole my the money";
Odile greets the newcomer "Hilda Redbrook! Back again" (the Chronicle's name for him is Dagna of Rosenias; which one his screen shows was not read).

**The first-timer again, seed 5, 21 h:** the same first day, hour for hour. Only the empire's name differs. A player who begins again meets the same town. (PR, for row 1)
**Defeats, seed 5:** three, each single, sky and Chronicle together, with its price (45 copper, then half of what was left, a wound). Good.

## The PC must look at
1. The muster field at (-15, -74) at 08:00 after "March with the host now": does the light agree with an hour on the road?
2. The five town houses' cards (Cobb's, Pell's Tower, The Belorgard House, Dray's Forge, the Hearth-Mother): is the answer to a choice easy to see where it stands?
3. F9 in the real build: how long?

## Not proved
- Whether the rider, once down in the river, walks out on foot from every spot there.
- A save in a talk and in mid-spar: the driver was at neither when it pressed F5. On `trial-s4b` both were right.
- Plots, sieges from inside, loan default, a dictated peace, permadeath, not reached.
- Seed 11, and seed 5 for the first-timer and the fighter only; one realm preset. Co-op and gamepad were not touched.
