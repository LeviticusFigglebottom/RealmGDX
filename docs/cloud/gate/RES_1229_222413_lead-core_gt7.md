# RES 1229_222413_lead-core_gt7
- **FINAL**, GT7, 2026-12-30 16:10 UTC. claude/cloud-z-r29 **6cde80064**, the core list, **part 5 of 6: rows 5, 11, 17 and so on, 182 rows, taken by GT7, 22:36 UTC, before everything else.** Each row as the CI runs it (its own --fixed-fps, a SCRIPT ERROR counts as red). A red runs once more alone, then on 86ae59887d.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **131 green, 25 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 23 suites.

**PART 5 IS THROUGH, 05:55 UTC (rows from the front by GT7, 83 from the end by GT14, RES_..._gt14).** The reds of GT7's rows, sorted:
- **Put right, 06:26 UTC: `test_town_fair_day` is the TEST's, not the game's.** Somebody with a request of his own stands by the butts; his card is shut by "close", the test pressed "leave". Mended by the town lane (11fb704d5, fe6863b68) and green there, 14 of 14. I had called it a fault of the game: wrong.
- **Put right, 06:42 UTC: `test_life_thief_country` TH6 is no fault of the game either, as far as can be seen.** On the join's head fe6863b68 it is green in two runs of two; "break in" stands on the smithy's card at night (read off by a probe). In between the join mended the tests' town driver (11fb704d5: it shuts any card that stands in the way), the same thing as at the fair. On 6cde80064 itself I did not read the cards, so this is the likely cause, not a proved one. **So GT7's rows leave NO known new fault of the game itself.**
- **NEW, in the data (1): `test_combat_sys`**, `townsman.strike` has no telegraph (beside the known outlaw_caster).
- **NEW, but the test's (3):** `test_w_lord_live` (sleeps at the street door; green with the old rooms), `test_life_inheritance` HE6b (looks five seconds too soon), `test_playtest3_wave2` B1 (asks for the old rule of the watch).
- **Turn from run to run (3), green when repeated:** `test_w_country_run_live` (likely the snow of the day before, see RES_1230_idle_z-r29-reds_gt7), `test_w_collector_live`, `test_struck_people` SP3.
- **OLD (9):** plant_bodies PB6, sk_acts ACT1, sk_balance BL5, life_regard RG3b, life_lines LN1, pleas_left LF2, story_den SW3 and SW4, place_bodies_stand, site_puzzles_by_hand PH1. **Waits for the bake (1):** shipped_cache_fresh.
- **Notices that never reach the player** (the barrow's hoard, GT14's web that tears): one cause with GT9's row 976, `test_db_bosses_e2e`, where it is proved. A longer waiting list alone does not cure it (tried: 40 lines for 4).

- My orders let me push to RES pages and STATUS_GT7 only, not to INBOX_Z: **every red stands here at the top the moment it is known.**

**Reds so far**
- `test_plant_bodies`: PB6, the planted row only ("planted: one shut in is seen to be held (5)"): **old, the same on 86ae59887d.** Not repeated.
- `test_combat_sys`, "valley telegraphs = combat_enemies.json x 60": **partly NEW.** The known old red names `outlaw_caster.cast` and `outlaw_caster.strike` (17 rows); here it names `townsman.strike` as well (18 rows). It came with the townspeople who can be struck (86721ff96): `data` has a townsman's strike and the combat profiles have no telegraph for it. Not repeated: a table against a table, no chance in it.
- `test_w_country_run_live`: CR6 ("every trip takes the hours the post says": one trip, 363 against 480.0 minutes). Repeat alone and on 86ae59887d follow. **Green on 86ae59887d.** **Green when run again on this sha (185 s): it turns from run to run.**
- `test_w_lord_live`, L4 twice and L6 twice: **new, and the TEST's, one cause: "night 1 ... 120: slept 0 min".** The decree does not run out and the wall is not finished because no night passes. Its own `_rest_at_inn` (line 248) presses E two metres before the Flagon's street door for the card with "sleep"; since rooms_rev (FIRST_PASS) a new journey has the town's own hall there and the bed is asked for at the bar. The shared helper `LJ.stand_for_rest` was mended for that (d309edbe8), this private one not.
  By a search of the tests at this commit, five have a private helper of that kind (E at the Flagon's door, then "sleep", without `LJ.stand_for_rest` or `own_hall`): **test_w_lord_live, test_w_court_live, test_w_travel_live, test_n_weave_e2e, test_orientation_live** (the last by GT8 and others known to differ). Expect the first four red wherever a night is needed. Mend: `LJ.stand_for_rest(self, v)` in place of the stand and the spot. **Proved: 20 of 20 with `REALM_ROOMS=0`.**
- `test_w_collector_live` DC4: after the first debt is paid off (DC3), a second loan lapses and **no collector comes in 120 s** (his name is empty), so nobody can be refused; the only debt at hand is still the first, `stage: settled`. DC1 to DC3 and DC6 green. Green on the hub until 25 December; `realm_collectors.gd` changed since the owner's build (+48, -15). Repeat alone and on 86ae59887d follow. **Green on 86ae59887d.** **Green when run again on this sha (346 s): it turns from run to run.**
- `test_shipped_cache_fresh` SF02: 20 stale files; known, waits for the lead's bake (as test_shipped_cache). Not repeated.
- `test_life_inheritance` HE6b (the death told first, then the will): new in the test's eyes (red twice here, green on 86ae59887d), **but the game is right, the test looks too soon. Proved** by a copy that waits (`zz_wait_life_inheritance`, green): on the screen stand, one after the other and each by itself, "Ser Alden of Oakhaven has fallen.", after 1.4 s "... is dead. They will not rise again.", after 5.2 s "... left you a house: Alden's Cottage ...". Since the ui join a notice waits its turn while a blade is at work (`_toasts_waiting`); the row reads the screen at once. Mend: wait until the line is up. The same patience is likely all that `test_db_barrow_e2e` BE2 lacks; its BE4, where the hoard's line never came, is not answered by this.
- `test_sk_acts` ACT1: **old: the same on 86ae59887d** (and there ACT7 is red too, green here). What it says stays true and is worth a lane: a hero WITHOUT the climbing perk comes to stand on top of a 1.4 m wall by forward and the jump key (0.00 m from its top; early on 25 December he stayed 1 to 1.5 m below), so the perk gives nothing. My guess of 00:14 UTC that motion's new leap did it was wrong: it came before 86ae59887d. Not repeated.
- `test_sk_balance` BL5 (fighters lose 28 blood a fight, casters 15): old, on 4d04747b (24 December) 26 against 12 (GT8). Not repeated.
- `test_life_regard` RG3b: the realm's bread is one a day as it should be (12, 13, 13), but the second asking gets no word of refusal (the row's last value is empty). **Old: the same row, the same numbers on 86ae59887d (1020 s).** Not repeated.
- `test_life_thief_country`: TH7 (the watch asks once, then loses him) and TH8 (whom he robbed has forgotten) are **old, the same words on 86ae59887d.** **TH6 is NEW, red twice here, green there: at six closed shops of the town the card no longer offers "break in" (`act:break_in`), so no shutter is forced;** on 86ae59887d it was, at Eoinie and Sons, and told in the morning. **Green on fe6863b68: see the top.**
- `test_life_lines` LN1: 101 of 856 sentences of one afternoon come from two or more mouths (one in ten allowed): old, 103 of 857 on batch 9, 8858bd922 (GT6, 25 December). Not repeated.
- `test_town_fair_day` FD5 to FD10 (FD0 to FD4 and FD11 green): **NEW, red twice with the same words; green on 86ae59887d and on fed5ee5cd (GT6).** After he has bought from the first trader he goes to the butts and presses the key; what stands open is a person's talk ("It was green when I set out. That is how I know how long the road is."), and **it stays open**: the log says "no wait: refusal '', window open true, card false, 8.6 h". So the butts do not open, the ring does not, and the wait key does nothing: the clock stands at 8.6 h, and FD9 (evening) and FD10 (a week on) fall with it. One fault, then: at the fair a talk takes the key from the butts, or does not shut by its "leave". **Cause, found by the town lane: the test pressed "leave" where that card has "close"; a player shuts it. The test's fault, cured.**
- `test_pleas_left` LF2 (nobody tells the end of what he left): old, the same row red on batch 9 (GT7, 25 December, RES_1225_111441_z-b9-core_gt7). Not repeated.
- `test_story_den` SW3 and SW4: old, both red on batch 9 (GT7, 25 December). Not repeated.
- `test_place_bodies_stand`: **BS9 and BS11 (the words for a rider, red at every kind) are the test's patience, and old: the same on 86ae59887d.** While he climbs the prompt is empty on purpose (`valley_mounts.gd`, `prompt_for`); `is_mounted` is true before he is up. A copy that waits until `anim.mount_active()` is over has them green at both kinds tried ("Dismount at the fairy ring", "Rein in at gallows hill"). BS3 battlefield and BS0 (16 of the 77 kinds stand in this country) are the old ones. **BS5 caravanserai (after a load the place holds a "shelters" it had not before) is green on 86ae59887d;** run once more here it is green too, so it turns from run to run.
- `test_struck_people` SP3: locked on at 1.32 m, the first blow does not land (reach 1.92 m). Base run and repeat follow. **Green when run again (185 s): it turns from run to run** (the lane knows SP3 to SP9 as such; the suite is not on 86ae59887d).
- `test_playtest3_wave2` B1 (a killing in the inn calls Watchman Rusk at once, though he is away): red twice; the same thing as ROUTE-B1 of `test_playtest3_owner_route`, row 795. Since 861c5690e the watch is fetched by somebody who saw the killing, by design; so this row of the ten commits asks for the old rule. For PEOPLE to say. Not on 86ae59887d.
- `test_site_puzzles_by_hand`: cut by my two-hour clock as a whole, then finished by parts: **all twelve countries and the six places laid by hand are played to their end, none failed.** PH1 `s3_site_12 pz1` plate4 is the known old one.

## Red
- `test_plant_bodies` rc 1, 763 s, 0 SCRIPT ERROR, peak 3132 MB, 1 beside at start
    - FAIL PB6 planted: one shut in is seen to be held (5)
    - PLANT BODIES FAIL, 1 fails
    - 86ae59887d (the owner's build): RED too (rc 1): FAIL PB6 planted: one shut in is seen to be held (5) // PLANT BODIES FAIL, 1 fails 512 s
- `test_combat_sys` rc 1, 40 s, 0 SCRIPT ERROR, peak 3105 MB, 2 beside at start
    - no FAIL line; last lines:
    -     ok then it comes on again
    -     ok after two rolls the wind-up is held 14 ticks longer
    -     ok a winded hero is pressed
    -     ok slot 1's blocks leave its answer to slot 0 alone
    -     ok a 40-step skeleton fight with answers replays exactly
    - COMBAT SYS: 123 checks, 1 failed
    - 86ae59887d (the owner's build): still to run
- `test_w_country_run_live` rc 1, 214 s, 0 SCRIPT ERROR, peak 4824 MB, 2 beside at start
    - [FAIL] [CR6] every trip takes the hours the post says -- 2 trips; [[2, 363, 480.0]]
- `test_w_country_run_live` rc 0, 185 s, 0 SCRIPT ERROR, peak 4872 MB, 1 beside at start **green this time**
    - 86ae59887d (the owner's build): green 177 s
- `test_w_lord_live` rc 1, 241 s, 0 SCRIPT ERROR, peak 4554 MB, 1 beside at start
    - [FAIL] [L4] the decree runs out: the crier's notice comes down -- after 120 nights: directive 'raise_taxes', notice 'tax_notice'
    - [FAIL] [L4] the stall prices are back to the market's own -- [{ "good": "Cloth", "id": "cloth", "now": 23, "was": 20 }, { "good": "Iron", "id": "iron", "now": 23, "was": 20 }, { "good": "Stone", "id": "stone", "now": 20, "was": 17 }]
    - [FAIL] [L6] the works done, the finished wall and tower stand in the scaffold's place -- works_scaffold after 16 nights
    - [FAIL] [L6] the town wall's card -- Go on | Masons are raising Belorgard's wall on the realm's coin (the Empire of Osuric's decree): 3 more days of work. The walls stand at 2. | Leave | Belorgard | The wall works
    - 86ae59887d (the owner's build): still to run
- `test_w_collector_live` rc 1, 511 s, 0 SCRIPT ERROR, peak 4839 MB, 1 beside at start
    - [FAIL] [DC4] refused to his face: it goes on his name  -- ["", 0, { "bounty_coin": 243, "branch_id": 216172782113783817, "call": { "asked": false, "extra": 0, "from": 52140060, "paid": 243, "stage": "settled", "until": 52142940 }, "defaulted_day": 36204, "faction_id": 360287970189639681, "kind": "debt", "loan_id": 40001 }]
- `test_w_collector_live` rc 0, 346 s, 0 SCRIPT ERROR, peak 4870 MB, 1 beside at start **green this time**
    - 86ae59887d (the owner's build): green 362 s
- `test_shipped_cache_fresh` rc 1, 99 s, 0 SCRIPT ERROR, peak 4344 MB, 1 beside at start
    - [FAIL] [SF02] the rebaked files equal the shipped ones -- 20 files; STALE, rebake with tools/ci/shipped_cache_check.sh --write: craft_07480961d918b3b66b876655.bin shipped but no longer made, craft_1c894305ba78cfbf214427ce.bin made but not shipped, craft_3b20c8ca761a663a229fbbe2.bin made but not shipped, craft_44887f24780634542327178f.bin shipped but no longer made, craft_4c8d38cfad8a7f0c9c544305.bin shipped but no lo
    - 86ae59887d (the owner's build): still to run
- `test_life_inheritance` rc 1, 635 s, 0 SCRIPT ERROR, peak 4976 MB, 1 beside at start
    - FAIL HE6b the death is told first, then the will; the journal has them in that order too  [at once '', alone false, journal 14 < 15]
- `test_life_inheritance` rc 1, 649 s, 0 SCRIPT ERROR, peak 4940 MB, 1 beside at start
    - FAIL HE6b the death is told first, then the will; the journal has them in that order too  [at once '', alone false, journal 14 < 15]
    - 86ae59887d (the owner's build): green 619 s
- `test_sk_acts` rc 1, 237 s, 0 SCRIPT ERROR, peak 4986 MB, 1 beside at start
    - FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.62324756675962 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
    - 86ae59887d (the owner's build): RED too (rc 1): FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open" // FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [0.00 m from the top, before 0.00; pulled up 0] 225 s
- `test_sk_balance` rc 1, 406 s, 0 SCRIPT ERROR, peak 3167 MB, 1 beside at start
    - FAIL BL5 neither is better over the same fights  [blood lost a fight: fighters 28, casters 15; won 100% and 100%]
    - 86ae59887d (the owner's build): still to run
- `test_life_regard` rc 1, 1033 s, 0 SCRIPT ERROR, peak 4577 MB, 1 beside at start
    - FAIL RG3b the realm's bread is real, one a day  [12 13 13, ]
    - 86ae59887d (the owner's build): RED too (rc 1): FAIL RG3b the realm's bread is real, one a day  [12 13 13, ] 1020 s
- `test_life_thief_country` rc 1, 1122 s, 0 SCRIPT ERROR, peak 5289 MB, 1 beside at start
    - FAIL TH6 a forced shutter is charged, or talked of in the morning without a name  [: seen false, a loss false]
    - FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face."]]
    - FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }]
    - LIFE THIEF COUNTRY: 3 FAILED
- `test_life_thief_country` rc 1, 1133 s, 0 SCRIPT ERROR, peak 5211 MB, 1 beside at start
    - FAIL TH6 a forced shutter is charged, or talked of in the morning without a name  [: seen false, a loss false]
    - FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", "The watchman stops and lowers his lantern. He never saw your face.", "White fog lies over the witchwood ahead."]]
    - FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }]
    - LIFE THIEF COUNTRY: 3 FAILED
    - 86ae59887d (the owner's build): RED too (rc 1): FAIL TH7 the town's own watch keeps its curfew, with a word first  [after 200 s, lost, told ["A door opens down the street, and a lantern comes out of it. Deara Kinbeg of the watch: \"Who\'s that?\"", // FAIL TH8 the bounty has worn off; whom he robbed has not forgotten  [{ "": 32 }] // LIFE THIEF COUNTRY: 2 FAILED 1014 s
- `test_life_lines` rc 1, 163 s, 0 SCRIPT ERROR, peak 4714 MB, 1 beside at start
    - FAIL LN1 one afternoon, everybody asked: under one sentence in ten from two or more mouths  [101 of 856]
    - 86ae59887d (the owner's build): still to run
- `test_town_fair_day` rc 1, 233 s, 0 SCRIPT ERROR, peak 4809 MB, 1 beside at start
    - FAIL FD5 three arrows for a few coppers, the odds on every mark  ["It was green when I set out. That is how I know how long the road is."]
    - FAIL FD6 loaded, one arrow is shot and the same arrows fly; one of the town keeps it  [[] -> []; ; 4 min]
    - FAIL FD7 0 rounds with Garren Pike: he keeps the ring  [[{ "k": "Kept by", "v": "Wystan Underhill" }, { "k": "Hours", "v": "07:00 to 17:00" }, { "k": "They think of you", "v": "as a stranger" }, { "k": "You hold", "v": "929 coppers" }] | "It was green when I set out. That is how I know how long the road is."]
    - FAIL FD8 one try at each, a keepsake for each won  [{  }]
    - FAIL FD8p planted: with the old fault the ring takes his coppers again
    - FAIL FD9 at 8.6 h the games are gone and the prizes told  ["It was green when I set out. That is how I know how long the road is."]
    - FAIL FD10 a week on it is a market day like another  [["The Far Orchard", "Ashdown\'s Quiet Birds", "The Little Scale", "The Ribbon Pole"]]
- `test_town_fair_day` rc 1, 215 s, 0 SCRIPT ERROR, peak 4747 MB, 1 beside at start
    - FAIL FD5 three arrows for a few coppers, the odds on every mark  ["It was green when I set out. That is how I know how long the road is."]
    - FAIL FD6 loaded, one arrow is shot and the same arrows fly; one of the town keeps it  [[] -> []; ; 4 min]
    - FAIL FD7 0 rounds with Garren Pike: he keeps the ring  [[{ "k": "Kept by", "v": "Wystan Underhill" }, { "k": "Hours", "v": "07:00 to 17:00" }, { "k": "They think of you", "v": "as a stranger" }, { "k": "You hold", "v": "929 coppers" }] | "It was green when I set out. That is how I know how long the road is."]
    - FAIL FD8 one try at each, a keepsake for each won  [{  }]
    - FAIL FD8p planted: with the old fault the ring takes his coppers again
    - FAIL FD9 at 8.6 h the games are gone and the prizes told  ["It was green when I set out. That is how I know how long the road is."]
    - FAIL FD10 a week on it is a market day like another  [["The Far Orchard", "Ashdown\'s Quiet Birds", "The Little Scale", "The Ribbon Pole"]]
    - 86ae59887d (the owner's build): green 253 s
- `test_pleas_left` rc 1, 450 s, 0 SCRIPT ERROR, peak 4711 MB, 1 beside at start
    - FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
    - 86ae59887d (the owner's build): still to run
- `test_story_den` rc 2, 259 s, 0 SCRIPT ERROR, peak 4838 MB, 1 beside at start
    - FAIL SW4 planted: without the peace the pack is on him, and the key says nothing  [[false, [49.5, 51.1, 42.3], "[@interact] Stand still among the stones"]]
    - FAIL SW3 once it is held the pack minds its den again  [[false, [38.0, 42.3, 26.8]]]
    - 86ae59887d (the owner's build): still to run
- `test_place_bodies_stand` rc 1, 1524 s, 0 SCRIPT ERROR, peak 5618 MB, 1 beside at start
    - FAIL BS0 every kind asked for has a place in this country  [16 of 77]
    - FAIL BS11 fairy_ring at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 fairy_ring from the saddle he reads where he is  ['[@interact] Mount Bramble']
    - FAIL BS11 chalk_figure at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 chalk_figure from the saddle he reads where he is  ['']
    - FAIL BS11 resonance_spire at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.2 m/s]
    - FAIL BS9 resonance_spire from the saddle he reads where he is  ['']
    - FAIL BS11 caravanserai at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 caravanserai from the saddle he reads where he is  ['']
    - FAIL BS5 caravanserai after a load it stands as it was left  [{ "did_gift": 1998 } 8b54b84555963fe5 | { "did_gift": 1998, "shelters": 7992 } 8b54b84555963fe5 | floor 52.500; its spec occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 2257563844 | occupied { "did": { "gift": 0 
    - FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
    - FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
    - 86ae59887d (the owner's build): still to run
- `zz_wait_place_bodies_stand:fairy_ring,nomad_camp,gallows_hill` rc 1, 356 s, 0 SCRIPT ERROR, peak 5022 MB, 1 beside at start
    - FAIL BS11 fairy_ring at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.2 m/s]
    - FAIL BS9 fairy_ring from the saddle he reads where he is  ['']
    - FAIL BS11 nomad_camp at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.2 m/s]
    - FAIL BS9 nomad_camp from the saddle he reads where he is  ['']
    - FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
    - 86ae59887d (the owner's build): still to run
- `test_struck_people` rc 1, 179 s, 0 SCRIPT ERROR, peak 4574 MB, 1 beside at start
    - FAIL SP3 locked on, the first blow lands  [[1.0, "resident:2862268188163151793", "idle", true, 1.32186424732208, { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.92, "arc_deg": 140.0, "lunge_m": 0.3, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "" }]]
- `test_struck_people` rc 0, 185 s, 0 SCRIPT ERROR, peak 4624 MB, 1 beside at start **green this time**
    - 86ae59887d (the owner's build): still to run
- `test_playtest3_wave2` rc 1, 66 s, 0 SCRIPT ERROR, peak 6311 MB, 1 beside at start
    - [FAIL] B1 :: killing a patron summons Watchman Rusk immediately even when he was away on patrol — rusk_present=false rusk_mode=away
    - SUMMARY: 16/17 PASS, 1 FAIL
- `test_playtest3_wave2` rc 1, 64 s, 0 SCRIPT ERROR, peak 6492 MB, 1 beside at start
    - [FAIL] B1 :: killing a patron summons Watchman Rusk immediately even when he was away on patrol — rusk_present=false rusk_mode=away
    - SUMMARY: 16/17 PASS, 1 FAIL
    - 86ae59887d (the owner's build): still to run
- `test_place_bodies_stand:caravanserai,battlefield` rc 1, 348 s, 0 SCRIPT ERROR, peak 5153 MB, 1 beside at start
    - FAIL BS11 caravanserai at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 caravanserai from the saddle he reads where he is  ['']
    - FAIL BS3 battlefield names done at the thing, and seen  [8.2 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | You hear where the patrols ride and where they do not. (Road news: you know where to look: places near are on your map.) From what you learnt you mark the empty camp ground on your map. / after dark: You hear where the patrols ride and where they do not. (Road news
    - FAIL BS3 battlefield search done at the thing, and seen  [2.3 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | You hear where the patrols ride and where they do not. (Road news: you know where to look: places near are on your map.) From what you learnt you mark the empty camp ground on your map. | changed false]
    - FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 battlefield from the saddle he reads where he is  ['']
    - 86ae59887d (the owner's build): RED too (rc 1): FAIL BS11 caravanserai at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s] // FAIL BS9 caravanserai from the saddle he reads where he is  [''] // FAIL BS3 battlefield names done at the thing, and seen  [8.2 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | You hear where the patrols ride and where the // FAIL BS3 battlefield search done at the thing, and seen  [2.3 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | You hear where the patrols ride and where they do not. (R 323 s
- `test_site_puzzles_by_hand` rc 124 (guard: cut for time), 7200 s, 0 SCRIPT ERROR, peak 5213 MB, 1 beside at start
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - 86ae59887d (the owner's build): still to run
- `test_site_puzzles_by_hand:s10` rc 1, 1356 s, 0 SCRIPT ERROR, peak 4257 MB, 1 beside at start
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 37/38 PASS, 1 FAIL
    - 86ae59887d (the owner's build): still to run
- `test_site_puzzles_by_hand:s11` rc 1, 1183 s, 0 SCRIPT ERROR, peak 4141 MB, 1 beside at start
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 37/38 PASS, 1 FAIL
    - 86ae59887d (the owner's build): still to run
- `test_site_puzzles_by_hand:s12` rc 1, 1309 s, 0 SCRIPT ERROR, peak 4242 MB, 1 beside at start
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 37/38 PASS, 1 FAIL
    - 86ae59887d (the owner's build): still to run
- `test_site_puzzles_by_hand:laid_by_hand` rc 1, 2112 s, 0 SCRIPT ERROR, peak 4131 MB, 1 beside at start
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 29/30 PASS, 1 FAIL
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 26/27 PASS, 1 FAIL
    - [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
    - SUMMARY: 26/27 PASS, 1 FAIL
    - 86ae59887d (the owner's build): still to run

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| verify_release_readiness | 6cde80064 | pass | 2 | 0.0 | 0 |
| test_we_wind_shot | 6cde80064 | pass | 42 | 3.1 | 0 |
| test_we_roof_every_km | 6cde80064 | pass | 376 | 3.3 | 0 |
| test_foes_come | 6cde80064 | pass | 458 | 4.7 | 0 |
| test_yard_lessons_near | 6cde80064 | pass | 265 | 4.5 | 0 |
| lint_player_singleton | 6cde80064 | pass | 2 | 0.0 | 0 |
| test_theme_data | 6cde80064 | pass | 44 | 3.1 | 0 |
| test_camp_mod_e2e | 6cde80064 | pass | 220 | 4.0 | 0 |
| test_m10_prehistoric_session_e2e | 6cde80064 | pass | 50 | 3.1 | yes |
| test_craft_cache_roundtrip | 6cde80064 | pass | 91 | 3.5 | 0 |
| test_config_menu_offer | 6cde80064 | pass | 67 | 3.1 | yes |
| test_tavern_interior | 6cde80064 | pass | 115 | 4.0 | 0 |
| test_config_live_combat_valley | 6cde80064 | pass | 46 | 3.3 | 0 |
| test_settings_dead_no_more | 6cde80064 | pass | 44 | 3.2 | 0 |
| test_q10_yard_spell | 6cde80064 | pass | 42 | 3.1 | 0 |
| test_people_voice | 6cde80064 | pass | 50 | 3.2 | 0 |
| test_realm_ledger | 6cde80064 | pass | 52 | 3.0 | yes |
| test_audio_pack_146 | 6cde80064 | pass | 42 | 3.1 | 0 |
| test_valley_causal_ripples | 6cde80064 | pass | 48 | 3.2 | yes |
| test_w_place_trade | 6cde80064 | pass | 38 | 3.0 | 0 |
| test_l10n_runtime_leak_audit | 6cde80064 | pass | 52 | 3.1 | 0 |
| test_fallen_ruler_told | 6cde80064 | pass | 216 | 4.9 | 0 |
| test_kin_greets_3 | 6cde80064 | pass | 282 | 4.7 | 0 |
| test_world_opening | 6cde80064 | pass | 99 | 3.2 | 0 |
| test_config_live_fire | 6cde80064 | pass | 46 | 3.3 | 0 |
| test_water | 6cde80064 | pass | 84 | 3.9 | 0 |
| test_config_live_wave8b_world_rules | 6cde80064 | pass | 52 | 3.1 | yes |
| test_caption_places | 6cde80064 | pass | 40 | 3.3 | 0 |
| test_hub_empty_states | 6cde80064 | pass | 38 | 3.0 | 0 |
| test_wide_country_down | 6cde80064 | pass | 565 | 6.9 | 0 |
| test_pack_country_e2e | 6cde80064 | pass | 276 | 4.7 | 0 |
| test_controls_remap_journey | 6cde80064 | pass | 193 | 4.5 | 0 |
| test_room_words | 6cde80064 | pass | 44 | 3.3 | 0 |
| test_card_first_focus | 6cde80064 | pass | 42 | 3.1 | 0 |
| test_road_ways | 6cde80064 | pass | 44 | 3.1 | 0 |
| test_we_start_season | 6cde80064 | pass | 44 | 3.1 | 0 |
| test_resident_schedules | 6cde80064 | pass | 40 | 3.2 | 0 |
| test_valley_quest_board | 6cde80064 | pass | 44 | 3.1 | 0 |
| test_own_story | 6cde80064 | pass | 443 | 5.3 | 0 |
| test_w_no_money_loop | 6cde80064 | pass | 109 | 3.2 | 0 |
| test_valley_spell_deed | 6cde80064 | pass | 44 | 3.3 | 0 |
| test_cloak_falls | 6cde80064 | pass | 44 | 3.3 | 0 |
| test_ws8_dungeon_occupants | 6cde80064 | pass | 105 | 3.7 | yes |
| test_db_judge | 6cde80064 | pass | 131 | 3.1 | 0 |
| test_crime_chain | 6cde80064 | pass | 38 | 3.1 | 0 |
| test_walked_valley_soak | 6cde80064 | pass | 83 | 3.1 | 0 |
| test_ws8c_barrow_fire_save | 6cde80064 | pass | 197 | 3.6 | yes |
| test_matter_watch_moves | 6cde80064 | pass | 40 | 3.1 | 0 |
| test_ws5b_people_save | 6cde80064 | pass | 44 | 3.1 | 0 |
| test_every_card | 6cde80064 | pass | 443 | 4.8 | 0 |
| test_dismount_hillside | 6cde80064 | pass | 36 | 3.2 | 0 |
| test_sk_teachers | 6cde80064 | pass | 52 | 3.2 | 0 |
| test_sk_magic_knobs | 6cde80064 | pass | 50 | 3.2 | 0 |
| test_db_mouths_walk | 6cde80064 | pass | 254 | 3.5 | 0 |
| test_town_council_session | 6cde80064 | pass | 51 | 3.2 | 0 |
| test_quest_old_history | 6cde80064 | pass | 40 | 3.1 | 0 |
| test_village | 6cde80064 | pass | 68 | 4.2 | 0 |
| test_world_errands | 6cde80064 | pass | 42 | 3.1 | 0 |
| test_town_election | 6cde80064 | pass | 38 | 3.1 | 0 |
| test_fix_lessons | 6cde80064 | pass | 274 | 4.7 | 0 |
| test_db_site_after | 6cde80064 | pass | 46 | 3.0 | 0 |
| test_we_ice_lands | 6cde80064 | pass | 123 | 4.6 | 0 |
| test_enlist_frontier | 6cde80064 | pass | 360 | 4.8 | 0 |
| test_we_roads_e2e | 6cde80064 | pass | 201 | 4.7 | 0 |
| test_valley_site_draw | 6cde80064 | pass | 129 | 6.2 | 0 |
| test_w_lord_live -- REALM_ROOMS=0 | 6cde80064 | pass | 227 | 4.7 | 0 |
| test_plot_live | 6cde80064 | pass | 125 | 4.3 | 0 |
| test_horse_asks | 6cde80064 | pass | 44 | 3.2 | 0 |
| test_sellsword_muster_journey | 6cde80064 | pass | 290 | 5.0 | 0 |
| test_getting_down | 6cde80064 | pass | 125 | 4.4 | 0 |
| test_journey_clash | 6cde80064 | pass | 161 | 4.8 | yes |
| test_inn_key_as_told | 6cde80064 | pass | 310 | 6.2 | 0 |
| test_esc_takes_the_top | 6cde80064 | pass | 213 | 5.4 | 0 |
| test_life_bond | 6cde80064 | pass | 378 | 4.8 | yes |
| test_opening_habits | 6cde80064 | pass | 36 | 3.1 | 0 |
| test_sk_pace | 6cde80064 | pass | 38 | 3.2 | 0 |
| test_sk_grit | 6cde80064 | pass | 193 | 5.0 | yes |
| test_sk_magic_law_rules | 6cde80064 | pass | 38 | 3.2 | 0 |
| test_sk_heavy_word | 6cde80064 | pass | 34 | 3.1 | 0 |
| test_sk_magic_wilds | 6cde80064 | pass | 529 | 5.3 | 0 |
| test_sk_magic_binding | 6cde80064 | pass | 474 | 5.3 | 0 |
| test_life_wanted | 6cde80064 | pass | 211 | 4.7 | yes |
| test_life_silence | 6cde80064 | pass | 199 | 4.5 | yes |
| test_life_captive | 6cde80064 | pass | 316 | 4.7 | yes |
| test_road_life_journey | 6cde80064 | pass | 459 | 5.0 | yes |
| test_wild_evenings_journey_3 | 6cde80064 | pass | 1215 | 5.3 | 0 |
| test_war_walls | 6cde80064 | pass | 660 | 4.9 | 0 |
| test_war_preset_frontier | 6cde80064 | pass | 274 | 4.7 | 0 |
| test_siege_seen | 6cde80064 | pass | 244 | 4.8 | 0 |
| test_missing_woman | 6cde80064 | pass | 173 | 4.6 | 0 |
| test_siege_own_town_faults | 6cde80064 | pass | 386 | 4.9 | 0 |
| test_enlist_serve | 6cde80064 | pass | 366 | 4.8 | 0 |
| test_far_view_and_vote | 6cde80064 | pass | 277 | 5.0 | 0 |
| test_plot_rope | 6cde80064 | pass | 436 | 4.8 | 0 |
| test_town_brew_live | 6cde80064 | pass | 104 | 4.5 | 0 |
| test_table_sets | 6cde80064 | pass | 36 | 3.1 | 0 |
| test_plot_won | 6cde80064 | pass | 740 | 5.1 | 0 |
| test_town_penance | 6cde80064 | pass | 235 | 4.7 | 0 |
| test_ledger_as_player | 6cde80064 | pass | 159 | 4.6 | 0 |
| test_wild_places_reach | 6cde80064 | pass | 227 | 4.7 | 0 |
| test_wild_scenic_forms | 6cde80064 | pass | 52 | 3.4 | 0 |
| test_place_signs | 6cde80064 | pass | 109 | 3.2 | 0 |
| test_ct_bodies | 6cde80064 | pass | 153 | 3.1 | 0 |
| test_onward_start | 6cde80064 | pass | 38 | 3.2 | 0 |
| test_place_troubles | 6cde80064 | pass | 40 | 3.1 | 0 |
| test_voice_conductor | 6cde80064 | pass | 38 | 3.1 | yes |
| test_dg_bodies_b | 6cde80064 | pass | 294 | 3.4 | 0 |
| test_z_opening_hour | 6cde80064 | pass | 36 | 3.1 | 0 |
| test_card_keeps_keys | 6cde80064 | pass | 40 | 3.1 | 0 |
| test_rooms_kinds_3 | 6cde80064 | pass | 173 | 3.1 | 0 |
| test_wild_encounter_save | 6cde80064 | pass | 604 | 5.0 | 0 |
| test_town_duties | 6cde80064 | pass | 97 | 3.2 | 0 |
| test_db_barrow_king | 6cde80064 | pass | 125 | 3.7 | 0 |
| test_db_loot_roller | 6cde80064 | pass | 42 | 3.2 | 0 |
| test_n_land_unit | 6cde80064 | pass | 34 | 3.1 | 0 |
| test_road_breaks | 6cde80064 | pass | 42 | 3.2 | 0 |
| test_review_spells_rebuild | 6cde80064 | pass | 127 | 4.4 | yes |
| test_we_camp_journey | 6cde80064 | pass | 274 | 4.9 | 0 |
| test_sk_old_rites_country | 6cde80064 | pass | 185 | 4.7 | 0 |
| test_country_companion | 6cde80064 | pass | 294 | 4.7 | 0 |
| test_carters | 6cde80064 | pass | 133 | 4.8 | 0 |
| test_valley_named | 6cde80064 | pass | 183 | 4.7 | 0 |
| test_story_fight | 6cde80064 | pass | 127 | 4.4 | 0 |
| test_map_country | 6cde80064 | pass | 281 | 5.0 | 0 |
| test_story_play_war | 6cde80064 | pass | 516 | 6.4 | 0 |
| zz_wait_place_bodies_stand -- up_in_the_saddle | 6cde80064 | pass | 263 | 5.0 | 0 |
| test_keys_come_back_b | 6cde80064 | pass | 139 | 5.5 | 0 |
| test_keys_come_back_ways | 6cde80064 | pass | 137 | 5.4 | 0 |
| test_story_play_guilds | 6cde80064 | pass | 709 | 6.2 | 0 |
| test_story_play_faith_2 | 6cde80064 | pass | 870 | 6.1 | 0 |
| zz_wait_life_inheritance | 6cde80064 | pass | 633 | 4.9 | yes |
