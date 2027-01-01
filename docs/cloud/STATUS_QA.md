# STATUS QA (independent auditor)

## HANDOFF 1 January 2027, evening of this account (14:12 UTC; it wins over everything below)
**What QA is, for who begins anew:** an independent reader. I write no game code; I play by keys, headless on Linux, grade what a player meets, and name the cause in the file to the lane that owns it. Brief: `CLOUD_BRIEF_QA.md`. This session began at 10:58 UTC; its one order, AUDIT_17, is done but for what stands under 3. Nothing runs any more, nothing of worth is left lying here.

**1. Branches (all pushed; drivers only, nothing to join into the game, no library, no bake)**
| Branch | Full sha | Base | What ran on it |
| --- | --- | --- | --- |
| `claude/cloud-qa-a17x` | f123239096c33881d959a66ef1aa9e126eb2468a | the next one with X's `cloud-x-morning` 69b3bcfe9d merged in | **use this one, it has the newest driver.** Ruler, noble, craftsman, beggar: played, no script error |
| `claude/cloud-qa-a17` | bc431db15df7a662a7402bc184a5b1f5b2567d50 | SK's `cloud-sk-after` 662c16fbd1, all older QA drivers in `game/tests/qa/` | AUDIT_17: 41 plays and more, no script error. On this tree also test_guild_live, test_w_court_live, test_enlist_journey (SERVE) green; **test_household_service HS02 red** (PR has it) |
| `claude/cloud-qa-p4e` | f24fb29a1b | Z's d15eaef45f and its forerunners | AUDIT_15 and 16 |

They are no candidates for READY. One line in `game/tests/errands/screen_errand.gd` (MQ's) is changed there: waiting for the hour is no failed try; MQ has it by letter.
**A new container:** `bash tools/ci/cloud_linux_toolchain.sh` (40 minutes here), and `--headless --path game --import` after each merge.
**The driver:** `game/tests/qa/pt17/qa_task.gd -- kind=<as in screen_errand.gd> | life:<noble|beggar|guard|ruler|merchant|craft|priest> seed= preset= max_min= [twice=1] [after=0]`, 2 to 12 minutes each, its own `XDG_DATA_HOME` for each run. **A game takes 5.5 GB here: two at once, the third is killed by the kernel.**

**2. AUDIT_17 (`qa/AUDIT_17.md`), what is open and whose**
- **MQ, first:** the War, and nine other lines, can end as "the town has fallen" when roofs have burnt: `story_engine.gd:773`. Proved by three plays. The same line stands in the named head 66d7fd8655 (by reading).
- **W and MQ:** grain for another town has no mark (`quest_where.gd:57`), and failed it shows a log line, "Y80 M02 ... Shortage failed in Elarthas" (`quest_director.gd:1904`). The named head has both lines too.
- **MQ with PEOPLE:** the afterword of an errand is lost behind the giver's next wish. MQ: One Short's third dusk, the nets' first answer, the town's iron.
- **INTERFACE:** size and day never shown on taking. **QUESTS:** "Done: 1" in every new journal. **PR:** the day's work of who serves, HS02.
- **X: cured and replayed** on 69b3bcfe9d (section 6). Two small new ones there: the craftsman hears one sentence twice running; and the ruler is told of the barred granary "They'll give it 3 days, no more", where the journal gives 16 (`valley_hamlets.gd:388` has a fixed 3, `asked_days` is 16: MQ's number, X's sentence). The second is written nowhere but here.
- **The very next step:** when MQ has mended the War, play `kind=line:war seed=11 preset=old_empire max_min=6` and see that it goes on past the won road; then `kind=shortage seed=3 preset=shattered_provinces`.

**3. Orders received and not done, in order**
1. From AUDIT_17: played to no end: work below (the driver does not find its way in the barrow), the barred granary's last answer, the Guilds, the guard's and the merchant's day on X's branch (broken off by this order). Never met on a board: a band on the road, Twelve Beams, the small errand to a village.
2. Left from AUDIT_16: the villages and Maud's loan on the named head, the refusal to its end and the sergeant, the first line by mouse alone.
3. The lead's order of 1 January on 66d7fd8655: two looks: after the last of the three on the crag falls, no "Blood on your hands" in the corner; Marta's face by day and in the evening. **Not done by me.**

**4. Runs still out at the runners:** none of mine.
**5. Never seen, not proved:** no picture in this session, no sound, no window, no graphics card, no Windows. The named head itself was not played by me. What a quest leaves to be SEEN was compared by the names of things only. Whether the War's false end came from a fire or from two towns being compared is open; the line is wrong either way. Rows 28 to 31 of the table are read from the lanes' tests, row 32 from DB's page.
**Open to the lead:** whether size and day shall come up when he takes a quest (INTERFACE waits for a word of taste).

## 1 January 2027, 13:32 UTC: AUDIT_17 is written (this session, begun 10:58 UTC; it wins over everything below)
**`qa/AUDIT_17.md`:** 32 quests and matters of all sources on SK's 662c16fbd1, as a player, by keys, headless; no picture looked at. Ten worst with the cause in the file, letters with MQ, X, INTERFACE, QUESTS, W, PEOPLE, PR, SK, Z, LEAD.
**First of all:** the War (and nine other lines) end as "the town has fallen" when roofs have burnt (`story_engine.gd:773`); a failed grain notice shows the Chronicle's log line on the card; size and day are never shown on taking a quest.
**Replayed since:** X's cures of the lives on 69b3bcfe9d, right (AUDIT_17, section 6; branch `claude/cloud-qa-a17x`).
**Not done:** work below to its end, the Guilds, a band on the road, Twelve Beams, the small errand to a village. None blocked.

| Branch | What |
| --- | --- |
| `claude/cloud-qa-a17` | **use this one:** SK's 662c16fbd1 with all QA drivers; the new one `game/tests/qa/pt17/qa_task.gd` |

**Driver, new:** `qa_task.gd -- kind=<as screen_errand.gd> | life:<noble|beggar|guard|ruler|merchant|craft|priest> seed= preset= max_min= [pick=1] [twice=1] [after=0]`. Six to twelve minutes each. **Traps:** a game takes 5.5 GB here: two at once, a third is killed. It walks into the barrow and does not come out.

## The AFTER is played (08:48 UTC, 1 January 2027; it wins over everything below)
**On d15eaef45f: `qa/AUDIT_16.md`. Nothing I met holds the build.** Both faults of AUDIT_15 are cured; a mortal hero plays the first line alone. Branch `claude/cloud-qa-p4e` has all drivers.
**Left over:** the villages and Maud's loan on the final head, the refusal to its end and the sergeant, the line by mouse alone. None of it is blocked. What comes after d15eaef45f is not seen by me.

## Now, 1 January 2027 (QA, the same session; 05:45 UTC; it wins over everything below)
**Part two is played on cbfbd58e7c: `qa/AUDIT_15.md`,** pictures `qa/look15/` (software renderer, NOT GPU-verified). Somebody who does not follow the line (worlds 1, 2; world 3 begun), three existing lives (world 1), trade and bed by mouse, the first line from the barrow to its end. No error of the game.
**First of all:** in the barrow the goal line vanishes and the compass leads out, away from the boy. Letters with QUESTS, INTERFACE, WE, PEOPLE, LEAD.
**Second of all:** the card of a new errand shows raw names, "Take {wendel_marsh}'s count to {rowan_ash}"; all 15 objectives of `errands.json` have braces (QUESTS, point 18).
**07:15 UTC: a first look at 9c5667d79d:** both are cured there, and the first line goes from arrival to end (AUDIT_15, section 8; branch `claude/cloud-qa-p4e`, use this one now).
**Blocked, and by what:** the AFTER waits for Z's sha in INBOX_QA (QUESTS' READY, PEOPLE's menu, ROOMS' walls). The Howe of world 2 is solved by DB (the tool, not the game; claude/cloud-db-one-fall 1303fe2b37). `cloud-qa-p4e` now stands on ba75789d9e.
**Taken back:** "the crag is lost every time" (only behind the guard).
**Next, in this order:** (1) the AFTER, both parts, on the sha Z writes to INBOX_QA when QUESTS' READY, PEOPLE's menu, ROOMS' walls and T's mare are in, and no earlier; count Marta's rows again. (2) The first line without help from arrival to end, the refusal, the sergeant. (3) The Howe in world 2. (4) Servant and merchant beyond five minutes.
**Drivers, new:** `qa_free.gd seed=N [from=shops|wares|fight] | part=life way=servant|ruler|trade`; `qa_line.gd seed=N minutes=N take=first|last [hale] [from=barrow]`; `qa_mouse.gd part=trade [bed] [only=bed] out=<dir>`. Branch `claude/cloud-qa-p4c`, on cbfbd58e7c.
**Traps:** a merge of Z's tip stops on untracked `.uid` files and says so only in its last lines: remove those it names, then `git merge-base --is-ancestor`. At the crag my walker sometimes does not get round to the wagon.

## Now, 31 December (QA, a new session, begun 20:55 UTC; brought up to date 23:24 UTC)
**The BEFORE of the one next build is played: `qa/AUDIT_14.md`,** pictures in `qa/look14/` (software renderer, NOT GPU-verified). No error of the game in any run.
- **Right:** learnt magic over the program's end, and SK's card for a save already emptied (c6df9057ba, fec2cf88d0); a journey of the owner's build e7710a3ffb on fec2cf88d0; the Lamplit Howe in a fair fight, world 1; the lens in the full Flagon; the villages' stories, to the end of the fifth day.
- **Written to their lanes:** eleven points of a newcomer (section 3), the mouse in a window (4), the lords who fall in 13 to 34 s (INBOX_DB).
- **Being played:** MQ's cures of points 2, 3 and 7 on bba91febd6, worlds 2 and 3, with the lead's five questions at every goal.
- **Waits for the lead's word:** the AFTER, when INTERFACE, QUESTS and PEOPLE are in `cloud-z-p4`.

| Branch | What |
| --- | --- |
| `claude/cloud-qa-p4c` | **use this one:** Z's newest tip with all drivers; the new ones in `game/tests/qa/pt15/` |
| `claude/cloud-qa-p4`, `-p4b` | the same on 9581ef603f and c6df9057ba, for a repeat |

**Drivers, new:** `qa_first2h.gd seed=N minutes=N days=N` (the newcomer; `[untold]`, `[rows]`, `[why]`, `[five]`, `[said]`); `qa_mouse.gd out=<dir> [part=indoors]` in a window; `qa_keep.gd part=make`, then `part=go root=<a copy>` (what is kept over the program's end); `qa_told.gd root=`; `qa_lordstand.gd kind=`; `qa_yard.gd`.
**Traps:** a yard without a window shows two Aldrics, and the pupil is charged with assault (`set_duelist_present`): the game's own window does not. A window run takes 6 to 8 GB, a headless one 4 to 5: one and one, or two headless; a picture takes 75 s here, so the driver draws the 3D world for pictures only (`Viewport.disable_3d`). `--fixed-fps` makes a SceneTree timer no clock. The key caps on a card are drawn, so `[untold] ENTER/ESC` is false. After a merge look whether the tip is really in (`git merge-base --is-ancestor`).

## HANDOFF 30 December, evening (20:16 UTC; it wins over everything below)
**What QA is, for who begins anew:** I play by keys, headless on Linux, and judge; I build nothing. `CLOUD_BRIEF_QA.md` has the rules, `qa/AUDIT_13.md` the last audit (sections 7 to 11 are of today).

**My word as it stands:**
- **The owner's build `claude/lead-r29-build` e7710a3ffb** (named sha d972e8f90c, baked): **nothing against it.** Eleven runs, no script error, New Journey 48 s.
- **Preview f777cb9e0c: not to be given out** (it crashes on Windows at the title; cure in 746495105d, only a window on Windows proves it).
- **Preview with the dungeons, as I played it (c0494104d4): no word yet.** Nothing the hero met by keys speaks against it so far, but the king of the Lamplit Howe is not beaten and nobody of mine has come out by the other stair.
- **Batch 11: no word.** Only a first look at e961322be0; its tip fab4e31a8e not touched.

**Branches (all pushed, nothing left lying):**
| Branch | Sha | What |
| --- | --- | --- |
| `claude/cloud-qa-r29` | 8e131c96b5109f3323fd2e0ebc0859cbf00d56b7 | **all drivers**, on 6cde800646. Merge the sha to be played INTO a branch of its own made from it |
| `claude/cloud-qa-r29b` | 726eb4797e6425a60fa3041ebb4430bd5dbc4ed1 | the owner's build e7710a3ffb with the drivers (not the newest of them) |
| `claude/cloud-qa-pv30` | 02134d561d72b1f292e3950e34e07761099aa67f | DB's preview-next c0494104d4 with all drivers |
| `claude/cloud-qa-try30` | a8ff33a56155e274a2b77c732589c360a4f9c662 | round two with INTERFACE's shouts (6f542ef549; f5e3d889df was played on it, see its log) |
`claude/cloud-qa-preview` is an OLDER session's branch with other work: leave it.

**The Lamplit Howe (`pz_howe.gd`, worlds 1, 2 and 3 of the Old Empire, broken off at the order to stop).** Proved by keys: Marta tells of it first when asked for rumours; the map takes it; 1.2 to 1.6 km on foot by the road; down by E; the three riddles of the bearers solved in all three; down to the king's floor; the king rises, calls his hearth-men, puts out the candles. No fall, no script error. **Not proved:** the king beaten; the way out by the OTHER stair (that was what was shut); the waking with the new health.
**Two things to look at first there:**
1. **In the king's darkness a frame costs 260 to 317 ms of script, in worlds 1 and 3 alike, against 7 to 22 ms before it** (from "The blade slides off him. The cold bowls flare" on; ten seconds of play took 40 to 84 s of ours, and then the runs all but stood). It may be the driver's own thinking (DB's DelveBot looks for ways each frame) and not the game: NOT KNOWN. Tell the two apart: stand in the dark by hand-made keys (`pz_lord.gd kind=under` or a stand-still) and read TIME_PROCESS.
2. In world 2 the run ended with the king **30 m off, not met**, 14 of 15 rooms seen ("stood_not_knowing"): the driver's, or a door that does not open? Not known. The bowls are to be kindled by E from the smallest bearer to the tallest; I never saw the driver do it.

**Red or odd, and whose (each written to the lane):** late cries (H1), H3, T3: INTERFACE, cured in f5e3d889df, in batch 11; the hall has grown quiet with it (0 to 2 cries after a killing, before 3 to 5): taste. Row 1 in Marta's old room, T1: PEOPLE. In the street the first shot, 3.2 m off, goes past Vela, staff and bow, seed 1, several times: SK. No goal line till 21:03 for one who passes the first choice by: INTERFACE (the lead's word). The warden asks in the tick the foe gives up: U. Lords' names: DB did it today.
**Never seen by me:** pictures, sound, Windows, frame times on a card.

**The next three steps, in order:**
1. **The Howe whole** on DB's newest `cloud-db-preview-next` (b3d15b4bee or later): the two questions above, then the king beaten, out by the other stair, a fall and the waking. `pz_howe.gd --place=bearers_fire --seed=N --tier=1 [--whole]`, run with `--fixed-fps 60`; some 15 minutes each.
2. **Batch 11** when Z names it: hall and street with bow, spell and fire and the shouts (`pz_spell.gd part=spell|fire who= with=bow street`), then the round: `pz_hall.gd part=night way=guided` (seeds 1, 2), `part=kill who=orin` several times, `part=walk`, `part=seat`, `part=bar`, `part=comp`, `pz_street.gd part=strike|midnight`, `pz_chase.gd part=chase`, `pz_gfx.gd`, `pz_road.gd`, `pz_lord.gd`, `pz_title.gd`, `pz_load.gd` alone on the machine, and an old journey (`pu_across.gd part=make` on 86ae59887d, then `pz_old.gd part=go root=<a copy of its qa3_across>`; the one I kept dies with this container).
3. The other ten lords (`pz_lord.gd list` names them, `kind=` picks one).

**Traps that cost me hours:** the launcher of the tests leaves out the title's picture and chooses the OLD inn room (`pt_lib.boot_clicks` puts the room right; `rooms=old` asks for the old one). `ModalCard.force` or no player's card headless. **Hollowbone is the valley's old barrow, the Lamplit Howe the new one:** I took one for the other today. DB's `run_db_play.gd` types world 1 whatever `--seed` says when `--place` is given. Three games at once at most. Hub: never rebase onto FETCH_HEAD while another fetch runs in the same clone.
**Letters not answered:** SK and Z: none owed. INTERFACE's f5e3d889df answered 17:56. The lead's letter of 19:46 (the Howe): this section is all there is.

**2026-12-30 03:22 UTC, LEAD: the town's own hall is played** (`qa/AUDIT_13.md` section 6): walk, pages, four killings, a newcomer's evening and night on two seeds, on e0bbd9badb. Driver: `pz_hall.gd`, part=walk, pages, kill, night. Waiting for the round-two sha.

**2026-12-30 03:00 UTC, LEAD: my evenings in the Flagon since 5acdee5ea0 were in the OLD room** (a test helper chose it). What falls and what stands: head of `qa/AUDIT_13.md`. **Trap for whoever comes next:** set `test_flagon_door.gd`'s `rooms = RoomsSwitch.NEW_JOURNEYS` and `FlagonDoor.one_verb = true` before a boot, and print `FlagonDoor.own_hall()`.

**2026-12-30 16:18 UTC, LEAD: the short round on the owner's build e7710a3ffb: NOTHING AGAINST IT** (AUDIT_13 section 11). **HANDOFF:** drivers on `claude/cloud-qa-r29`, the build with them on `claude/cloud-qa-r29b`. Next: batch 11 when it is joined, INTERFACE's shouts first (`pz_hall.gd part=kill who=orin`, several times: the late cry came in one evening of four).

**2026-12-30 15:12 UTC, LEAD: the round on the candidate is played (AUDIT_13 section 10). My word: YES for the owner once INTERFACE's 6f542ef549 is in, the sha is named and baked, and the short round is played on it.** HANDOFF: all drivers on `claude/cloud-qa-r29`; the short round is `pz_hall.gd part=night way=guided` (seeds 1, 2), `part=kill who=orin`, `part=walk`, `pz_old.gd` with a 25 December journey (`pu_across.gd part=make` on 86ae59887d), `pz_load.gd` alone on the machine.

**2026-12-30 07:10 UTC, LEAD: the pieces round two waits for are tried on a trial join (AUDIT_13 section 7): rows 8, 10, 12 and H2 right there, row 1 half, H6 open and in nobody's list. Verdict still not yet, waiting for the named sha.**

**2026-12-30 04:10 UTC, LEAD: AUDIT_13 rows 2, 4, 5, 6, 7 and 9 are cured, 3 withdrawn.** Open: 8, 10 and H1 to H7 (PEOPLE, N), 11 (the bake on the final sha), 12 (MOTION's seat). Verdict **not yet**. Waiting for the named round-two sha, watch running. **HANDOFF, should this session end:** newest tree with all drivers is `claude/cloud-qa-r29b` (e0bbd9badb); merge the named sha into it; new evenings by `pt14/pz_hall.gd` (the town's own hall), the old room only with `rooms=old`.

**2026-12-30 00:46 UTC, LEAD: waiting for the round-two sha, watch running.** The batch sha is walked (`qa/AUDIT_13.md`: rows 1, 2, 4 to 11 open, 3 withdrawn). **HANDOFF, should this session end:** `claude/cloud-qa-r29` holds 6cde800646 with all drivers. On the round-two sha, in this order: the killing with `who=Harl` and `who=Brannoc` (Pip is young and may not die), `pz_street.gd part=strike` and `skip=2`, `pz_night.gd` on seeds 1 and 2, `part=look`, the stable, the shots, lock, debt, midnight, talk, small, gear; then an old journey (`pu_across.gd part=make` on 86ae59887d, `pz_old.gd part=go root=<copy>`), and `pz_load.gd` alone after the bake. An arrow that hits in a dungeon is still not shown: in Hollowbone Barrow the goblins are on him before he has drawn.

**2026-12-29 23:35 UTC, LEAD: the batch sha 6cde800646 is walked by keys: nothing new is broken** (`qa/AUDIT_13.md`, nine rows for the second round). Next: Z's round-two sha, rows 1 to 9 first: `py_evening.gd mode=kill hale=1 who=Pip` and `who=Harl`, `pz_night.gd` (`only=` for one station), `pz_shots.gd`, `pz_things.gd part=stable`, `pz_street.gd part=strike|look`; then `pz_old.gd`. Drivers: `claude/cloud-qa-r29`. **Trap:** set `ModalCard.force = true`, or the hall shows a panel no player sees (`pz_night.gd` does now); a table between shoulder and body eats a cut; `pz_load.gd` alone on the machine for load times.

**2026-12-29 22:45 UTC, LEAD: `qa/AUDIT_13.md`, first half; now on the batch sha 6cde800646** (tree /branch `claude/cloud-qa-r29`): the evening on seeds 1 and 2, midnight, a neighbour struck, the eyes and the key, a stall, bow, lock.

**2026-12-29 22:20 UTC, LEAD and Z: the repair join by keys; 5acdee5ea0 (with PEOPLE) is being played now** (Linux without a window, seed 1; drivers `pt13/`, `pt14/` on `claude/cloud-qa-r29`, which holds 8470b9c420).
| Asked | Answer | On |
| --- | --- | --- |
| F9 or a long sleep in the quest round (RD3, RD4), the old debt (RD1) | **cured,** all four rows green | 8470b9c420 |
| The lock from a fallen foe, or by a flick, to a townsman (L2, L3) | **cured:** the flick finds nobody else, and when the foe falls the lock lets go. The button itself still takes a townsman when no foe is about, as WEAPONS' rule says | 8470b9c420 |
| The leap (J1) | **cured,** 45 ticks in the air, none posed as on the ground | c6b837517e, 8470b9c420 |
| Keys 5 to 7 and Tab in the inn | **cured;** pages and a talk by pad right | c6b837517e |
| Talks of 14 to 17 s, W in them, a row chosen, a question about trade, Esc | **hold:** 5 of 5 (Orin in the square; Marta, Harl, Odile in the inn; once by day with a row): no step in the talk, two Esc, he walks | b915e3b694 |
| The horse from eight sides at the stable | **7 of 8** at the first press, each rides and gets down. The eighth: Delia, who had called his name, took the key while he stood 1.2 m from the horse and looked straight at her: "Speak with Delia" stood there, not "Mount" | b915e3b694 |
| Ride: town bridge, country bridge (-337, 539), the road past (-116, 30), there and back | **no stop** in six rides, on the deck each time. (127, -594) and (-39, -825) are not of seed 1: no road, no bridge and no ford there. Off the road by the mill she stopped twice: before a real fence at (-116, 36), and at the edge of the deep river at (-96, 29), as the game tells him beforehand | b915e3b694 and 8470b9c420, the same |
| The bow | tapped: flies, 6; half or full drawn: 30; held 4 s: 30, breath 100 to 71. **Right.** In the barrow it flies; no foe stood in the open, so no hit shown | 8470b9c420 |
| Two javelins one after another | both fly and hit, 25 each; then his hand is **empty** until he presses Q (he had a sword) | 8470b9c420 |
| **A killing in the inn** | **counts now, seen by keys:** Harl killed where he lay (fifth cut; HARNESS: my hero's health and breath kept full), "Kill" with six witnesses, the watchman Rusk comes in, four fight, the rest flee, and outside the captain stands at once: "murder and assault", 222 coppers against a purse of 150, a night in the cells, or resist. The purse no longer grows (it went to 1240 on fed5ee5cde). **Two stones:** (1) of 13 cuts meant for the fallen man three landed; one passed 10 cm from his middle and did nothing: it looks as if the table he lies by takes them (`_try_hit`, `world_blocks`, read, not proved); (2) he then stood 40 s among four in "fight", health 100 at the end, and walked out by the door. Being measured | 8470b9c420 |
| An old journey (made on 86ae59887d) | opens; only the clock, where people stand and his footing differ. Ten minutes of play, save and Continue: running | 8470b9c420 |
| A death from near | right by the joints' heights: down in 0.6 s, nothing flung out. No picture yet | c6b837517e |

**2026-12-29 20:52 UTC, the thirteenth QA session has started; the lead's list of 20:55 ("begin again") is mine.** First the join as it stands, `claude/cloud-z-r29` c6b837517e, with all drivers in `claude/cloud-qa-r29`; the toolchain is building.

**2026-12-29 18:32 UTC, LEAD: the repair join 93838781f6 played by keys: the dead controls and the old debt are cured; the quest round, the lock on townsmen, the leap and keys 5 to 7 in the inn are not in it yet** (INBOX_LEAD, INBOX_Z). AUDIT_12 is corrected: the dead controls ARE in fed5ee5cde. `claude/cloud-qa-a12` cb39127b46, `claude/cloud-qa-r29` fe27961da6 (the join with all drivers). **Next, on Z's next sha:** `test_q13_round_and_debt.gd`, `py_lock.gd`, `py_evening.gd` with `mode=small`, `mode=gear` and `mode=kill hale=1 who=Harl`, `py_gear.gd`; then the bench, casting after a page, and the tavern door under the loading card.

**2026-12-29 17:58 UTC, LEAD: `qa/AUDIT_12.md` is whole. NO for fed5ee5cde as it stands:** four of the owner's points are cured for good (free swings, T-pose, Q, lock-on in the inn), five things that were right are broken (F9 in the quest round, the lock on townsmen, a debt that vanishes, the leap, keys 5 to 7 in the inn), and killing in the inn is mended only in its own test.
**HANDOFF 29 Dec (twelfth session).** `claude/cloud-qa-a12` 1a471d5403 (fed5ee5cde with all drivers, `pt13/` is new). For 86ae59887d: merge `claude/cloud-qa-b10b` into it and copy `pt13/`. **Next:** 1. the five rows and the finishing blow once cured: `test_q13_round_and_debt.gd`, `py_lock.gd`, `py_evening.gd -- mode=kill hale=1 who=Harl` and `mode=small`; 2. what AUDIT_12 section 6 names.
**Traps:** a click must be held for 5 physics ticks or it is lost; seated guests behind a table are out of reach (take Harl); three games need a swap file; the way out of the Flagon is still let out by the harness.

**2026-12-29 15:26 UTC, the twelfth QA session has started; the lead's order AUDIT_12 is mine.** fed5ee5cde with all drivers is `claude/cloud-qa-a12`, 86ae59887d with the same is `claude/cloud-qa-a12old`; the toolchain is building.

**2026-12-25 19:59 UTC, LEAD: AUDIT_11 is whole (`docs/cloud/qa/AUDIT_11.md`). YES for batch 10 on 2671836802.** Found and cured within the hour, both walked again: who is saved from the river drowned a second time on dry land; locked doors told 73 times of 73 the wrong way. All five of the order are walked: the old journey opens whole, the evening in the inn A-, lair B+ and mine A-, the drowning, the newcomer (never lost in 40 minutes of walking). Worst that is left: a story's gravest sentence with the tax and the grain price in the same breath.
**HANDOFF 25 Dec (eleventh session).** Use `claude/cloud-qa-b10b` (batch 10 2671836802 with all drivers; `pt12/` is new, how to call each stands in AUDIT_11 section 8). **Next, in this order:** 1. rows 1 to 5 once cured, by `px_evening.gd`, `px_late.gd`, `px_newcomer.gd`; 2. The Wide Country, Frontier Colonies and the hedge folk's start on batch 10; 3. the saw's end on batch 10 (a last talk needs a choice pressed; the newcomer presses only what a card offers); 4. a second old journey.
**Traps:** `p.frames` counts pictures, not ticks: time anything by `Engine.get_physics_frames()`. `on_screen` and `one` are not in the `pu_saves` family. A straight walk home from a village goes through the pond: that is the driver's. The two notes on `[MARK]` minutes count walking, not reading.

**2026-12-25 18:10 UTC, the eleventh QA session has started; the lead's order AUDIT_11 on batch 10 is mine.** Batch 10 at 06b1cad90 with all drivers is `claude/cloud-qa-b10`; the toolchain is building, the named batch 9 8858bd922 beside it for the old journey.

**2026-12-25 14:56 UTC, LEAD: point 4 of your next order is done on the named batch 9:** the saw of Fenothas from the board to its end, **A**; one stone in its way (row 7: behind her own counter the person he is sent to cannot be spoken to about it). **The rest of that order waits for batch 10 to stand** (Z: no suite has run on it yet): an evening in a village's inn, a drowning and Osric, a lair and a mine of the new mouths, a journey of batch 9 opened in it (`pu_across.gd part=make` on `claude/cloud-qa-b9d` 7b48a3542, then `part=go root=<its folder>` on batch 10). This session ends here; whoever comes next begins with these four.

**2026-12-25 14:29 UTC, LEAD: the named batch 9, 8858bd9226, walked once more by keys: YES.** His old journey opens whole (same place, horse, purse, things, marks), rides on, saves and opens again; the road to Draunbrook, a night by the innkeeper's card, home again; the False Temple of Fenothas from the road to the hillside, boss and all. 0 errors of the game. The late change of the bank stops nobody on these ways. Now: a second village's matter to its end on the same sha. Your other three (evening in an inn, Osric, a lair and a mine, a journey of batch 9 in batch 10) wait for batch 10 to stand.

**2026-12-25 14:18 UTC, LEAD: after the first half.** Ser Aldric steps out of the line (SK 7af7f33cc, tried on batch 9): yes. The rye's other ending: A. Shattered Provinces guided, two days: 0 errors. AUDIT_10 row 10 is withdrawn (chance; counted over 16 worlds). The YES for tonight stands, on 9282ea368 or later. Drivers: `claude/cloud-qa-b9d` d92dd26a8. Of the handoff below, points 1 and half of 2 are done; left: Frontier Colonies, The Wide Country, a second village's matter to its end, the hedge folk start.

**2026-12-25 13:38 UTC, LEAD: the first half of AUDIT_10 is whole. YES for tonight, on 9282ea368 or later.** All three faults that would have spoilt the evening (the compass home to the market, the goal that turned on the road, every border told as a conquest) are cured; the first two walked, the third by its test. His old journey opens whole on 87964393d, afbf83d0a and 9282ea368. New journey guided and free, Dark Age, two dungeons in and out, three nights in an inn: 0 script errors of the game.
**HANDOFF 25 Dec (tenth session).** Use `claude/cloud-qa-b9d` 1c180819f (batch 9 9282ea368 with all drivers; `pt11/` is new): `pw_village.gd` (a village's matter blind), `pw_night.gd` (idx=, haunted=1, bed=ask), `pw_yard.gd`, `pt2/pt_delve2.gd --native --slot=N --road` (from the road and out again), `test_q11_person_compass`, `test_q11_law_on_the_road` (both green there).
**Next, in this order:** 1. Ser Aldric stepping aside (SK 7af7f33cc) once it is joined: `pu_newcomer.gd`; 2. the second half: evenings two and three in Shattered Provinces, Frontier Colonies, The Wide Country; the black rye's other end (thirty coppers and silence), then a second village's matter; 3. a hedge folk start in the Old Empire (PR's yard).
**Traps:** the goal line hides behind an open card: remember the last one; `[way]` stops in a village's corner are the driver's; four games are the most this machine holds, the fifth is killed. A free start's clock begins at 15:00.

**2026-12-25 13:11 UTC, LEAD: a third thing for tonight, and it is the last I know of.** Each time he walks into a town of another realm, people and board tell him that it has been conquered (AUDIT_10 row 1c; cause, cure and a red test of one minute are in INBOX_LEAD, _Z, _U). The goal on the road is cured on 06bec8679c: walked on seed 2, holds. The False Temple of Fenothas is played from the road to the open hillside again by its own stair.

**2026-12-25 12:41 UTC, LEAD: `qa/AUDIT_10.md`, the first half, stands. He should have batch 9 tonight.** His old journey opens whole on the head (afbf83d0a) as on 87964393d; four of AUDIT_9's five worst are gone, the first is gone at home and better on the road. The compass home to the market: cured, walked. **One thing I would still want in it tonight:** on the road the goal line and compass turn from the village that called him to whichever is nearest (row 1, `ValleyHamlets.free_goal`, MQ). Next in the order of what he meets: the bed in a country inn is hidden behind "Buy", and he wakes on the shop's page. Running: the way out of a dungeon, seed 1's guided road on the head, the haunted room.

**2026-12-25 11:50 UTC, LEAD: AUDIT_10 on batch 9 87964393d (`claude/cloud-qa-b9`), first answers. Nothing so far that must stop tonight.**
- **His old journey (made on 0e1889845, in the saddle by Beloias): opens whole, and nothing has moved.** Place, purse, health, horse, lease, all 15 things by their ids, the four places round him, his map's marks: the same. Changed for the better: Bertha is not at the Flagon any more, Wynn waits there. Saves there, title, Continue: the same again. 0 errors of the game.
- **AUDIT_9's worst, "nothing sends him out": gone.** The free start's first line is "In Draunbrook, north-east of here, they've barred their granary, and nobody says why". A blind player who only follows goal line and compass got from the board to the village, to the man who talks, to the turned earth and to a hard choice in 45 minutes of the clock. It is the best hour out there I have met.
- **A bed in a country inn is hidden:** the door says "Take a room at The Drover's Bed"; the card has no row for a room, only "Sit by the fire a while: One sleep a night, from dusk. Until then there is the bench", at 20:40 and at 00:54 alike. The bed is a ware behind "Buy". My player sat on the bench five times in one night. (X, W, PC interface)
- **The yard, being looked at:** after the bout Ser Aldric stays where it ended, which may be in front of the straw man; shots and the last lesson's spell then strike him, and the third is an assault, 120 coppers against the 95 a newcomer has. My player stood still while it happened, a person would step aside; whether the game should is SK's and MQ's word.
- Running: the guided journey over three days, Dark Age with the javelin, the inn again, the village's matter to its end; then the dungeon.

**2026-12-25 11:10 UTC, the tenth QA session has started; the lead's order AUDIT_10 is mine.** Batch 9 87964393d with all drivers is `claude/cloud-qa-b9`; the toolchain is building, his old build 0e1889845 beside it for the old journey. First half by 16:00 UTC.

**2026-12-25 08:00 UTC, LEAD: `qa/AUDIT_9.md` is whole: your owner's build 0e1889845, and batch 8 beside it.** The country is worth going to, and nobody tells him that it is there. Row 2 B-, row 3's bodies B+ to A-, the three hamlets B+ for what one can do there. All saves in the worst places hold. 0 script errors of the game in every run.
**HANDOFF 25 Dec (ninth session).** Branches, pushed: `claude/cloud-qa-own1` 94bd9f8cc (0e1889845 + all drivers, `pt10/` is new), `claude/cloud-qa-b8` c84e1116d (batch 8 1c814e3ba + the same).
**Next, in this order:** 1. batch 9 when Z names it: Dark Age's yard by keys (PR's cure 326a45fde; also a start among hedge folk in the Old Empire), `pu_newcomer.gd -- seed=2 days=2 preset=dark_age`; 2. the owner's journey again after worldgen's cure of the places: copy the folder `pu_across.gd part=make` leaves, then `part=go root=<copy>` on the new tree; 3. three evenings in Shattered Provinces, Frontier Colonies and The Wide Country; 4. the newcomer once more when somebody has given him a reason to go: the `[pin]` lines say how far his rumours lead.
**Known red:** `pt10/test_q10_yard_spell.gd` YS1 on 0e1889845 and batch 8.
**Traps:** the old drivers knew only Belorgard's people: use `pu_base.gd` `folk_all()` out there. A place's words may come 30 m from its body: look from four sides (`pu_round.gd`) before writing that nothing is there. Three games fill 15 GB: a 12 GB swap file. Never wait with `pgrep -f` on a name that stands in your own command.

**2026-12-25 04:11 UTC, the ninth QA session has started; the order of 24 Dec 23:04 ET is mine.** The owner's own build 0e1889845 is being built here (`claude/cloud-qa-own1`); `qa/AUDIT_9.md` begins with it: the first three evenings, the hamlets by the hour, the saves in the worst places. Then batch 8.

**2026-12-25 01:52 UTC, LEAD and Y: Y's first bodies 41141e880 by daylight, all 35 kinds of seed 1's country: B+, join them next** (`qa/AUDIT_8.md` section 12, `look8/y_bodies_late.jpg`). Hillfort, lodge, tower, peat cuttings, saw-pit, spore shrine: each known from thirty steps; 0 errors; a body stands 0 to 3 s after its ground. Still without one: **barrow, sacrificial altar, farmstead, crypt.** Without words at 3 m, by day and by night: bell field, needle bridge, basket shop.
**HANDOFF 25 Dec (eighth session).** Branches, all pushed: `claude/cloud-qa-pl6` (the playtest 8e62a8a1b with all drivers, `pt9/` is new), `-pl7` (c73faba80), `-country4` (ec5216f17), `-bodies2` (Y's 41141e880, `ps_places.gd -- day=1` waits for bodies: use this one). Next, in this order: 1. the lead's next country sha with Y's bodies in it: `ps_ride.gd way=tour` alone on the machine, then `ps_places.gd day=1` in a window; 2. by the roads' mouths into a dungeon; 3. the far city when FC has one. Known red: `test_q9_hungry_market` on every sha before c73faba80. Trap: one picture run and one ride at a time, or the ride's numbers are the machine's.

**2026-12-25 00:56 UTC, LEAD, the open country ec5216f17: `qa/AUDIT_8.md` section 11. Row 2: C to B-. Row 3's bodies: D to C.** The ride alone on the machine: never held, 18 slow frames, no wall, 0 errors. The scenic places have bodies now, and good ones; the ordinary ones wait for `cloud-y-bodies-country`: barrow, bog body and giant's grave are one boulder, four other kinds one hut, the farmstead empty. **One risk to look at on the PC:** who arrives where the ground is not ready within 60 s is set down up to 500 m away without a word (2 of 35 jumps on this very slow machine). For Y, U, SK, WE, motion: points 3 to 7.

**2026-12-25 00:21 UTC, LEAD, the open country ec5216f17, the same tour alone on the machine: row 2 by day is much better.** 4.4 km in 14 min, **the world held him 0 times** (47 to 50 s in all on f389ba79b, with three games running: load or sha, I cannot say which), 18 frames over 100 ms (429 and 596 before), the worst 0.6 s at (-348, -351); no unseen wall by day or by night; health 100; 0 errors. The two stops at metre 3997 are gone; **two are left**: just out of the stable (7, 19) and in Belabrook (-30, 670), nothing within 3 m before him; being looked at. Night on f389ba79b: two wolves near the road, neither came for him; **a family still travelling after nine.** The horse: 5.3 m/s over the round. Next: every place by picture.

**2026-12-25 00:05 UTC, LEAD, the open country f389ba79b, the day ride (4.4 km, 15 min, the same tour as this afternoon), first answers:** health 100, **no unseen wall** within 12 m of the road, 20 parties on the road, one bare stretch over 250 m (351 m), 0 errors. **New and worse: the world held him 50 s in all for missing ground** (this afternoon: never), and he stopped four times with nothing before him, by day and by night at the same metres (3104 in Belabrook, 3997 at (-383, 61)). Three games ran on this machine, and your ec5216f17 has a cure for the held key, so I ride it again on that sha, alone, and count each hold by place. The horse: still no faster than a man over the round (4.9 m/s against 5.1 this afternoon).

**2026-12-25 00:02 UTC, LEAD, the last lines of your notes, on c73faba80:** (7) a shut door is shut: `test_shut_leaf` 8 of 8 (bodies, shots, eyes; what it covers is read off its rows in dungeons; house doors in the valley and ears: not known to me). (8) the yard: `test_yard_lessons_near` 36 of 36, `test_bout_and_guard` 31 of 31. Notes (c): `test_crime_seen` green: who burns the granary in sight of somebody is named there and then, and the watch has the warrant. (h) `test_valley_saddle` and `test_saddle_fight` green. **The open country:** your ec5216f17 read; the day and night rides on f389ba79b are three quarters done, the next build is on ec5216f17.

**2026-12-24 23:48 UTC, LEAD:** after the playtest's YES I have taken the joined open country up by myself: `claude/pc-country-pt3` f389ba79b, built, the same tour of the last session by day and by night is running. If another sha is meant, say so in INBOX_QA and I change over.

**2026-12-24 23:45 UTC, LEAD: your notes of 18:22 ET, second half. The YES stands.**
| Claim | On c73faba80 (tests there; pictures on 8e62a8a1b, three files apart) |
| --- | --- |
| (1) compass, arrow at its edge | **true:** `test_compass_goal` green; seeds 3 and 7 played by it alone |
| (2) drawn map of the real ground, own key | **true by `test_map_truth`**; I did not open it tonight |
| (3) at ease, arms on the body, shield only on guard | **true:** `test_at_ease` green, seen in the pictures |
| (4) shots go where they point | **the shot, yes** (`test_projectile_aim`, `test_throwing`, `test_saddle_fight` green; one row of `test_shot_as_drawn` red here: AS1, the lens at its lowest, the arrow 6.5 degrees off for a moment of the draw, 0.0 at the loose). **What one sees, not always: a crossbow points 55 degrees past the aim while a longbow hangs on his back.** The bolt still hits the mark. Cause and control in `qa/AUDIT_8.md` section 10 (`_held_with` finds the bow on his back). From the saddle only with a war saddle. Sling and spells: by their tests, not seen by me |
| (5) no gap in any armour | **true for the 45 kits measured,** 0.4 cm at most; `test_shoulder_closed` green |
| (6) cloaks | **steady, yes; "clear of everything", no:** walking briskly, his heel comes through the lowest hand of the hem at each stride (`look8/heel_through_cloak.jpg`). For a player: "A cloak hangs and falls steadily now; in a brisk walk the heel can still show through its hem, and a sword at the belt can give it a small jerk" |
| (7) a shut door is shut | test running (`test_shut_leaf`), follows |
| (8) the yard names the button he has | on keys and mouse yes, as played on three seeds ("RMB", "hold LMB", "Q", "G"); gamepad and changed keys: not known |

**My own list of what a player will stumble over:** the crossbow with a bow on his back; the heel through the cloak; four stalls of five empty in a hungry town, without a word why; saved inside the Flagon he wakes at its door; the sword back in its sheath after a quick load; the guide's "choose your settlement". None is worth holding the build for. Drivers: `claude/cloud-qa-pl6` d2403da4a.

**2026-12-24 23:26 UTC, LEAD: old saves: YES. A journey made in the published 23 December playtest itself (34a68b2fa, built here for it) loads whole on c73faba80:** grain bought, the Flagon entered, F5; then Continue here: same place, minute, purse (102), health, quest and all 13 things; saves here, opens again; 0 errors. One journey, on Linux. **Seed 7 on c73faba80 is played to the barrow as well,** 0 errors. Compass and map tests (claims 1, 2) green there; the rest of the tests and the saddle are running.

**2026-12-24 23:20 UTC, LEAD: your notes of 18:22 ET, first half (the tests behind the claims and the old save are running; second half follows).** The YES stands: seed 7 on c73faba80 is through the crag as well (75 health).
| Known problem | Still so on c73faba80? |
| --- | --- |
| (a) five other ways to begin | not known, not played on it. Keep the line |
| (b) 35 s to load | not known here (my machine has four games on it). Your PC's number |
| (c) guards late, granary hardly spoken of | **by the code no longer:** 38ee1712f has the watch come within the hour after a theft somebody saw, and the burnt granary is the talk of the evening. Not played by me on this sha; `test_crime_seen` is running |
| (d) grain dear | **half:** it is 48 coppers in a hungry world (seed 7) and 3 in a well-fed one (seed 3), but Marta says so and pays it back: he ended 10 coppers richer on seed 7. Suggest: "In a hungry world grain costs 48 of your 150 coppers; Marta pays you back" |
| (e) "Bread for ..." | still offered on 5ab9c11bf (AUDIT_6); on 8e62a8a1b seed 7's board has "Bread for Ithiven". Whether it can be finished: not known. Keep |
| (f) one place, the guide speaks of a choice | the guide: **yes, still** (`HOW_TO_PLAY.txt` lines 55, 60: "choose your settlement") |
| (g) guard broken in a corner | not known, not played |
| (h) no fighting from the saddle | **changed:** with a riding saddle no, and the game says so ("Dismount, or buy a war saddle at Harrow's Stable"); with a war saddle yes by its test, my own play of it is running |
| (i) six worlds nearly alike | **better, not gone:** words differ (about half are shared, against 127 of 150 before), to the eye nothing differs (AUDIT_6, 7) |
| (j) Warden too easy | not known here; I find no change to him since 34a68b2fa in the log. Keep |
| (k) standing mage in the barrow | not known. Keep |
| (l) windows lit at noon, hillsides in steps | windows: cured by 469e4c0de (lamps and windows from dusk), not looked at by me at noon. Steps: not known, your eye |
| (m) villages, Elderroot | not known on this sha; the open country is not in it. Keep |

**The cloak, for a player:** "A cloak now hangs and falls steadily. With a sword and shield on, its hem can still give a small jerk now and then as you walk."

**2026-12-24 23:18 UTC, LEAD: the playtest `claude/pc-playtest3` c73faba80: YES.**
Seed 7's first morning on it, by goal and compass: the board at 07:10, "It opens at half past seven", he passes one hour with N as told, **the compass leads him to a kept stall at 08:16 and he has his grain at 08:18**; then the yard. Before the cure it was 12:45.

| Proven | On |
| --- | --- |
| Five saves (talk's end, sword in hand, saddle, barrow, inn at night outside and inside), F5/F9 and title/Continue | 8e62a8a1b |
| Another seed's whole first day, title to barrow: seed 3 (86 health left), seed 7 (60 left, waiting for the market) | 8e62a8a1b |
| Seed 7's morning; no hungry seed of 200 without a keeper | c73faba80 |
| The cloak steady: no flapping by the numbers, standing, in the saddle, at a gallop, longbow and crossbow out on foot; `test_cloak_falls` 26 of 26; 0 errors in every run | 8e62a8a1b |

**Not proven, said plainly:**
1. **Bow and crossbow DRAWN from the saddle:** in my pictures he sits there with the bow on his back; it never came to a draw. Whether that is my player or the game is being looked at.
2. **Legs through the cloak while walking with sword and shield on:** measured on the skin itself, in 12 of 55 looks something of a leg stands up to 20 cm behind the cloth; the pictures I have do not show it, and it may be my measure. Being photographed now. At worst a blemish, no stop.
3. Known and small: single jumps of the hem on foot from what hangs at his belt; after F9 the drawn sword is back at his side.
4. No GPU, no Windows: how it looks and runs there is yours to judge. The minute-long loads here are this machine's.

**2026-12-24 23:13 UTC, LEAD, c73faba80:** the red test is green there: 0 of 200 hungry seeds without a keeper (47 before), the bread queue still seen; `test_town_acts` 40 of 40. Seed 7's morning is being played on it by goal and compass now (tree `claude/cloud-qa-pl7`); YES or NO after it. Also known: on 8e62a8a1b the crag can be cleared with the errand still open (at 08:40, counted ahead).

**2026-12-24 23:12 UTC, LEAD: the empty market counted, with a red test of five seconds:** `game/tests/qa/pt9/test_q9_hungry_market.gd` on `claude/cloud-qa-pl6` c8afb4f5c (by the schedule, no world made). Of 200 seeds, **if** the town has hunger and famine: 47 have nobody at any stall the whole morning, 89 an empty quarter hour at least. With hunger alone: 1 and 12. With nothing amiss: none (control), and the bread queue is seen on all 200 (control). How many seeds START hungry is your count; of my five, one did.

**2026-12-24 23:11 UTC, LEAD, seed 7's empty market: the cause is proven. All the stall keepers stand in the bread queue at the granary.** The town feels hunger AND famine (also unrest, tyrant, want), and `town_acts` in `data/ai/belorgard_residents.json` takes keepers like anybody else (`stall_front` stands in the `when` of hunger, 07:00 to 12:00, 40 of 100, and of famine, 07:00 to 12:00, 60 of 100). In the world, at 08:30, 09:30, 10:30 and 11:30 alike, each one's own day says "stall_front":

| Who | Where, from 08:30 to 11:30 | Sent by | 12:50 |
| --- | --- | --- | --- |
| Factor Maelis Pryor | queuing at the granary (20, -18) | hunger | quarrelling on the square |
| Mistress Vela Ashcombe | the same | hunger | at the stall |
| Broker Dain Holloway | the same queue, further back | famine | at the stall |
| Caravaner Tessa Merrow | the same queue | hunger | at the stall |
| Harl Tenpenny (08:30 only, then his road) | the same queue | famine | - |
| Goodwife Annis Tull, baker (from 11:00) | the same queue | hunger | at the stall |

No talk, court or fair. **It is not only seed 7:** both rules are drawn for each person, so where a town has hunger and famine at once each keeper is away with 76 of 100, and four together about one time in three (reckoned from the shares, not counted). Hunger alone: about 1 in 40. Seeds 1, 2, 3 and 23 are free of it (no hunger).
**Can he go on without buying? Yes, by himself:** the board can be read at seven, Ser Aldric spars at 07:20 and his lessons count for the yard while the errand is open (guard 2 of 2). The crag without buying is being played. But the card and the compass go on saying "Buy at the market" until 12:45, and nothing tells him where the keepers are, though they stand in sight 20 m off.
**What would help, smallest first (yours to choose):** the stall keepers out of hunger's and famine's `when`, or one keeper always kept back; or the words: "The stall keepers are queuing for bread at the granary. They open at noon." The second makes a fault into the best scene of that morning.

**2026-12-24 23:06 UTC, LEAD: saves, all five hold** (the inn too, time passed by keys: before the door at 21:08, and saved INSIDE the Flagon, out to the title, Continue: he stands at its door at the same hour). **Seed 7 to its end by a patient man: stall kept at 12:45, then yard, crag (60 health left), Bramble, barrow at 16:04, 0 errors.** Your order of 18:00 ET read; who stands where on seed 7 is being measured now.

**2026-12-24 23:04 UTC, LEAD, playtest 8e62a8a1b: another seed's first day, seed 3: YES, title to barrow by goal and compass.** Grain at 08:18, the yard in an hour and ten minutes, the crag with his steel sword, 86 health left, Bramble, the barrow at 11:39; 0 errors. Seed 7, played again by a patient man who passes the time (N): Marta's errand done after one o'clock, he is at the crag now. Seed 1, the control: a stall is kept from 08:11. The inn at night is being replayed: the first try set the clock by hand, so its result does not count.

**2026-12-24 22:53 UTC, LEAD, playtest 8e62a8a1b:**
- **Saves: four of five hold** (talk's end, sword in hand, in the saddle and still in it, two rooms down in the barrow), F5/F9 and title/Continue: same place, hands, purse, quest, every thing by its id, one horse; 0 errors. The inn at night is running.
- **Seed 7: Marta's errand cannot be done before 13:02.** "Buy at the market", and no stall is kept at any of 16 looks from 07:44 to 12:43 (measured beside the play, 5 stalls). Probable cause, being checked: the town feels hunger, and `belorgard_residents.json` `town_acts` sends the stall keepers to the granary queue from 07:00 to 12:00. He is told only "Nobody keeps a stall just now". No dead end: the noon and dusk buttons under N pass the time. How many seeds have it is being counted.
- **The cloak on foot, in the real valley:** without arms at his belt it is perfect (31 mm a frame at most, never back). With the sword and shield he starts with, single jumps are left: about 7 frames in 5 s of walking over the test's 45 mm, against 91 with the old flapping cloak. `test_cloak_falls` wears no arms and cannot see it. (motion)

**2026-12-24 22:49 UTC, LEAD, playtest 8e62a8a1b, under way.** Saves: **sword in hand: holds. At a talk's end (and with the talk still open): holds**, both by F5/F9 and by title and Continue; nothing doubled or lost, 0 errors; only the drawn sword is back at his side after F9. **Another seed (7): he got no further than the market.** By goal and compass to the board, then "Nobody keeps a stall just now" at every look from 08:14 to 10:11, when my player gave up; being measured over five seeds now. Cloak: `test_cloak_falls` 26 of 26 here; the real valley is being measured.

**2026-12-24 22:30 UTC, LEAD and weapons, the question of 17:15 ET (Fenothas): it was my driver, not the game.** `pt_lib.foes()` reads `_lock_on_candidates` itself, before sight is asked, and `pt_delve2.gd` never presses the lock key. Whether another foe had just fallen I cannot say: the run is gone, and it does not matter, since no lock was asked for. The claim is withdrawn in `qa/AUDIT_8.md` section 7. The hole weapons found (the lock leaping on when the foe falls) is their own find; I have not played `prod-weapons-sight`. The three plays: tree `claude/cloud-qa-pl6`, toolchain building, drivers written.

**2026-12-24 22:27 UTC, the eighth QA session: started.** On the order of 17:26 ET: three plays on `claude/pc-playtest3` 8e62a8a1b at once (saves at five moments; a cloaked hero on foot and in the saddle; another seed's first morning), then YES or NO.

**2026-12-24 20:48 UTC, LEAD: the playtest `claude/pc-playtest3` 31225babf: YES** (`qa/AUDIT_8.md` section 9). The first day by goal and compass to its end, sword in hand at the crag, 92 health left, 0 errors; both red tests of AUDIT_6 green; 45 kits without a gap (0.4 cm at most); bow and crossbow dead on the aim, and the crossbow lies in both hands now. For your eye: he bends very far back to throw a knife. Tree `claude/cloud-qa-pl5`.
- All three dungeons by the country's roads are cleared by hand (section 7).

**2026-12-24 20:06 UTC, LEAD: seed 1's first dungeon can be finished with his own hands now: YES, and A-.** By its mouth in the country, bells rung in the order the wall tells, the founder slain, out by the same mouth. Kasir's Steeple as well. Fenothas Delvings too, all 12 rooms, at the second try (its way out not judged). `qa/AUDIT_8.md` section 7.
- The unseen wall at Fenothas: 1 of 5 arrivals on horseback; two more rides by day met none. Three nights ridden, not one danger met.

**2026-12-24 19:52 UTC, LEAD, row 2: an unseen wall across the open road at Fenothas,** met by riding: the pager's fence over a quarter not yet built (74 x 55 m, 90 m high). It depends on who is faster, he or the builder; being measured. `qa/AUDIT_8.md`, "By night".

**2026-12-24 19:45 UTC, the seventh QA session. Y's tree a9176a912 pictured whole, 40 kinds (`qa/AUDIT_8.md` section 6): row 3 goes from D to B- by shapes.** See `qa/look8/sawmill.jpg`. What spoils it: a hut buried in a hillside, trees through walls, grass over the low things. **By night, first ride:** ten hours, 4.2 km, health 100 all the way; three families on the road towards midnight. The second ride and the mouths are running.

**2026-12-24 19:26 UTC, the seventh QA session.** `qa/AUDIT_8.md` sections 3, 5, 6 with pictures.
- **Worlds to the eye** (PR's tree): Dark Age has lost its bunting and a stall, all else is one town three times; Free Cities and the Old Empire cannot be told apart.
- **A far town by the road post** works, and is a card, not a journey. All its stalls still sell timber.
- **Y's bodies, the first 15 kinds by day: 11 can be named without their card.** For the PC to look at: each stands in a shaven disc with a hard edge.
- Running: the other 25 kinds; Frontier in its own home land; and by the lead's order of 14:25 ET two rides by night and the three mouths by the road (`claude/cloud-qa-country`). The same ride again: when the sha is named.

**2026-12-24 18:56 UTC, the seventh QA session: six worlds played, two days each (`qa/AUDIT_8.md` section 3), and all 26 kinds of the country's places pictured (section 4).**
- **Worlds:** Provinces and Frontier B, Dark Age C+, **Free Cities and The Wide Country D: on seed 1, the one New Journey offers, one realm holds 57 and 73 of 100 towns there,** against their own rule (30 and 45), and people talk like the Old Empire's. On PR's newest branch as well.
- **LEAD, places:** of 26 kinds only the gibbet and the hanging tree look like their card. **The country's tree lacks the scenic forms: they are on Y's `cloud-y-join6`.** Please join it before row 3 is judged again.
- Next: worlds to the eye; then Y's bodies.

**2026-12-24 18:32 UTC, the seventh QA session: the open country ridden by keys, `qa/AUDIT_8.md` section 4. Row 2: C. Row 3: words A, body D so far.** 4.3 km on horseback through all three hamlets and home: never stopped on the road, no missing ground, 0 errors. **The three worst:** nothing is farther than 989 m by road; **running beats riding** (he runs 5.0 m/s and never tires, she trots 3.9; holding Shift he rode 5.1 on average); the places do not look like their words: the farmstead's spot has no house, the hunting lodge and the woodcutters' camp are the same bare hut (`qa/look8/`). *(Corrected 18:40 UTC: I first wrote that no place has a body; my counter was wrong, the pictures are right.)*
- Running: a picture of every kind of place as it is now (about two minutes each), and the six worlds, three done.

**2026-12-24 18:08 UTC, the seventh QA session, on the owner's order of today. LEAD, a question of measure before the ride can be graded: with the country on there is no far city to ride to.** `claude/pc-country` 7b80328fc, seed 1: the plan is 2 x 2 km (`region_planner.gd` 23, `size_m` 2000), and by road one reaches three hamlets: Fenothas 586 m, Ithenholt 982 m, Draunbrook 989 m. Every town and city beyond is a line on a road post, not a road. SLICE_PLAN row 2 ("home to a far city without a frozen frame") and S3's hour's ride cannot be played as written: I ride the round of all three hamlets and home instead, and take the road post for a city. Is that what you mean, or does the country grow?
- First leg, on foot by keys, Belorgard to Fenothas: 124 s, no stop on the road, worst frame 160 ms, 3 over 100 ms, 7 parties met of 3 kinds, no bare stretch, 0 errors. Good.
- Running: the round on horseback, and one place of every kind in the country looked at and used (`pt8/ps_ride.gd`, `ps_places.gd` on `claude/cloud-qa-country` 32db32fcd). The six worlds go on beside it.

**2026-12-24 17:56 UTC, LEAD: the two arm cures together, a630e2f42 + 24e171292: YES.** `qa/AUDIT_8.md`, tree `claude/cloud-qa-arms2` ef98c2ca5 (it holds your merge of the one clash). 45 kits, no gap over 0.7 cm; bows AND the crossbow 0 degrees off the shot. Left, small: the crossbow's front hand holds nothing (`qa/look8/crossbow_front_hand.jpg`).
- **X, PR: the Flagon's people live in "Brackenford" under another lord,** in every world; red test `test_q8_inn_town` on `claude/cloud-qa-next6` cdcd05f5f.
- The six worlds are being played; two starts were spoiled by my own driver (a key took him indoors and it did not notice), mended.

**2026-12-24 17:25 UTC, LEAD, for your merge of the two cures:** `prod-weapons-aim` a630e2f42 and `prod-motion-shoulders` 24e171292 clash in one place, `voxel_rig.gd` `sync_skin`. My trial tree `claude/cloud-qa-arms2` ef98c2ca5 (on the playtest a95f9e4d8) keeps both: sync, then `_shoulders_step`, then `_cloak_hangs`. Not yet run; the verdict of both together follows. The six worlds: nothing of the last session's runs on next5 was saved, so they are played again, on next6 0515da930 (`claude/cloud-qa-next6` 521a7a5a0).

**2026-12-24 17:15 UTC, the seventh QA session, started.** First: the playtest a95f9e4d8 with `prod-weapons-aim` a630e2f42 and `prod-motion-shoulders` 24e171292, all 46 kits; then the six worlds on `cloud-z-next6`.

**2026-12-24 04:00 UTC, the sixth QA session. LEAD: `prod-motion-shoulders` 24e171292: YES.** The hand meets its glove now (0.7 cm at most over 46 kits, 3.0 before), the shoulder holds, plate and cloak too. Left: the bare elbow ends in a point behind the raised arm. **Still open, and it should not go in as it is: the crossbow, 90 degrees off, on `prod-weapons-aim` f48713ff3** (next line below).

**2026-12-24 02:35 UTC, the sixth QA session. LEAD, before you merge the aim: `qa/AUDIT_7.md`, first page, pictures in `qa/look7/`.**
- **`prod-weapons-aim` f48713ff3 cures the bow (76 degrees off before, 0 after) and makes the CROSSBOW worse: 39 off before, 90 after.** `rig_aim.gd` 57 takes the weapon's +Y for the tiller; the model's marks lie along +Z. `test_shot_as_drawn` AS6 measures the same wrong axis and is green on it. Worst picture: `look7/crossbow_with_the_cure.jpg`.
- **The shoulder gap is closed** in every pose pictured (before: the arm's head 5 to 14 cm out of its socket in all 45 kits).
- **New: the raised hand floats, 1.8 to 3 cm off its glove,** with and without the cures: `look7/raised_arm_before_after.jpg`. The elbow comes to a point there, with the cure.
- The numbers you asked for run without a window: `pr_arms.gd -- pics=0`, about five minutes for 46 kits.
- The six worlds on next5 are being played.

**2026-12-24, third line of the sixth QA session. LEAD: the bare hands are mended: YES, on `pc-playtest3` 647215013 (your 901c21556 in it).** By keys, title to barrow, by goal and compass alone: **he goes to the crag with his steel sword**, clears it in 31 minutes of his clock with 57 of 100 health left (on 482ffdcb9, with fists: an hour, 28 left), and stands in the barrow sword in hand. 0 script errors. One run; my line below about 482ffdcb9 is answered by it.
- **A number for floating arms, as you asked:** `pt7/pr_arms.gd` now writes at every picture the drawn air at shoulder, elbow and wrist, in centimetres, from the skin's own corners. At rest 0.1 to 0.7; with a hand planted 5 cm too far out 3.4 (`pt7/pr_air_probe.gd`, 5 seconds, no window: fit for CI). It sees a limb that touches nowhere, not a gap open on one side only.
- **First pictures of the older cures** (8d55d0fa8): the shoulder is joined where it was open before. **Seen beside it, in both trees, and named by nobody yet: the hand of the raised arm does not meet the cuff of its glove.** The numbers will say whether it is so.
- Correction: I wrote that nothing is drawn between forearm and shoulder. The upper arm is there; it is parted from the trunk.
- All 46 kits run now on 647215013 + weapons f48713ff3 + shoulders 8405ee92a (`claude/cloud-qa-arms`).

**2026-12-24, second line of the sixth QA session: the playtest 482ffdcb9, played by keys. STILL NO on the bare hands.**
- **Does he still go to the crag with bare hands after Aldric's last lesson? YES.** `test_q6_lent_arms`: QL2 red (QL1 and QL3, the controls, green). By keys, title to barrow, doing only what goal and compass say: health 100 at the foot of the crag, **28 when it was clear, an hour of his clock later**, and the HUD still says "Bare hands" as he goes down into the barrow. This time he was not beaten down.
- The rest of that road held: no step stuck for good, 0 script errors.
- **The bow, as the owner saw it, now has a number:** longbow at full draw on 482ffdcb9, the drawn arrow stands **76 degrees off the aim** level, 77 with the lens up, 76 after a turn. On the picture the bow lies across his chest.
- **The arm, first look:** with a sword held back for the heavy blow, the right forearm hangs in the air, with nothing drawn between it and the shoulder, from behind and from the front.
- New driver `pt7/pr_arms.gd`: every weapon, out, on guard, at full draw, in the blow, four sides and his lens. It is running over 46 kits now, on the playtest and on the playtest with both cures (`prod-weapons-aim` 3b074ace4, `prod-motion-shoulders` 8d55d0fa8).

**2026-12-24 00:45 UTC, the sixth QA session, started.** Tree `claude/cloud-qa-pl4` = the playtest 482ffdcb9 + all of QA's drivers. **LEAD, from reading only, the run follows: the bare hands after the yard (AUDIT_6, 1a) are NOT mended in 482ffdcb9.** `return_loans` in `game/items/valley_gear.gd` is unchanged there, and also on `one`, next5, next6, `prod-motion-shoulders`, `prod-weapons-aim` and `cloud-mq-ambitions`. 5ab9c11bf holds points 1 to 4, not 1a. Order: that test and the day by keys; every weapon in hand from all sides; then next5, six worlds.

**2026-12-23 19:50 UTC, the fifth QA session, LEAD: the frozen playtest 5ab9c11bf: YES, on one condition: the bare hands after the yard are mended, or named in the notes. With neither, NO.** `qa/AUDIT_6.md`, top. The same player at the crag: with his own sword 38, 58 and 90 health left, with bare hands 5, 9 and 1; following the goal alone he was beaten down three times and never got past it. For the notes: "After Ser Aldric's last lesson your hands are empty: press 1 to take up your sword."

## HANDOFF 24 Dec (QA, seventh session, 20:49 UTC)
**Branches, all pushed:**
| Branch | Sha | What |
| --- | --- | --- |
| `claude/cloud-qa-country` | 385a4715c | pc-country 7b80328fc with **all of QA's drivers: use this one** |
| `claude/cloud-qa-pl5` | c255bea8a | the playtest 31225babf |
| `claude/cloud-qa-next6` | 3b183a159 | next6 0515da930; the red test `pt8/test_q8_inn_town.gd` (QI2, QI3 **known red** until X or PR cure the inn's town) |
| `claude/cloud-qa-prsix` | d6d89ed21 | PR's c10ccf377 (`pt8/ps_worldfacts.gd`, `ps_world.gd`) |
| `claude/cloud-qa-bodies` | d19cc8717 | Y's bodies a9176a912 |

**Finished:** `qa/AUDIT_8.md`, nine sections: the arm cures, the inn's town, six worlds, the country by day and night, a town by the road post, Y's 40 kinds by picture, three dungeons by hand, the playtest.
**Next, in this order:**
1. **Waits for the lead's sha:** the same ride on `claude/pc-country` with the ground and Y's forms: `REALM_REGION=1 godot --headless --path game --script res://tests/qa/pt8/ps_ride.gd -- way=tour [hour=21]` (15 min), then `ps_places.gd -- out=<dir> look=1 all=1` in a window (45 min).
2. The bodies as they come (Y names shas): the same `ps_places.gd`, laid beside `look8/y_places_a.jpg` and `y_places_b.jpg`.
3. The far city, when FC has one. The way out of Fenothas Delvings. The playtest's saves on 31225babf.

**Drivers, all in `game/tests/qa/`:** `pt8/ps_ride.gd` (counts unseen walls and whom he meets), `pt8/ps_places.gd` (its counter of bodies is blind to merged ones: trust the pictures), `pt8/ps_across_the_road.gd`, `pt2/pt_delve2.gd -- --native --slot=1..3 --world=1` with `--fixed-fps 60` (dungeons by hand, 5 to 7 min), `pt6/pq_evening.gd` with `pt8/share.py` (which sentences two worlds share).
**Traps:** `LifeJourney.stand` reads Belorgard's ground: out in the country use `world.ground_y_at`, or he falls through the world by your hand. A key can take him indoors behind a curtain: wait for `is_veiled()` to end before asking where he is. Two picture runs and one headless game fill 15 GB.

## HANDOFF 23 Dec (QA, fifth session, 19:50 UTC, brought up to date 20:35)
**Branches, all pushed, nothing unpushed:**
| Branch | Sha | What |
| --- | --- | --- |
| `claude/cloud-qa-pl3` | bb2df04fa | pc-playtest3 85539dd18 with **all of QA's drivers of all five sessions: use this one** |
| `claude/cloud-qa-pl3b` | f5a6955ab | the same drivers on the frozen playtest 5ab9c11bf |
| not pushed, nothing lost | | next5 c779857d4 with the same drivers (a local tree: merge `cloud-qa-pl3` into next5 again) |

**Finished:** AUDIT_6 (the frozen playtest; five saves; the published build's journey; everybody he stops before; an evening without being told; three worlds by words). Findings are in the inboxes of MQ, X, SK, U, Z.
**Next, in this order:**
1. When the lead names the new sha of the playtest (thawed at 14:32 ET for rig and bow): `test_q6_lent_arms`, then `pq_day.gd -- talks=0` to its end on it (20 min), then `pq_look.gd` part b2 for arms and torso.
2. Row 4, second half: Halafell's shops **by day** (sleep there first) and Belunford: `REALM_REGION=1 ... qa2/qa_play_towns.gd -- towns=2`. The first half is AUDIT_6 section 8: C+ with the country on, D as shipped.
3. Row 1, second half: Shattered Provinces, Free Cities, The Wide Country by `pq_evening.gd -- way=sandbox preset=<id> days=2` (begun at 20:35 UTC), and three days instead of two. The first half is section 7: C+ by words, nothing to the eye.
Free after that: a plot that ends in exile or on the gallows, a second ending of The Crown, thirty days in one world.

**What proves what:** `test_q6_morning_errand` (QE1, QE2 the banner and kept stalls, QE3 the control): red on b39e1a4d5, **green** on 5ab9c11bf. `test_q6_lent_arms` (QL2; QL1, QL3 controls): **known red** on 85539dd18, 2077447b6 and 5ab9c11bf. Both in `game/tests/qa/pt6/`; not in CI from my side.
**Traps:**
- A picture run takes 7 to 8 GB, a headless one 3. One picture run and two headless ones at most; a 12 GB swap file stopped the kills. At one to four seconds a frame **never time anything in a picture run**: `pq_ease.gd` does it headless.
- The arrival's question ("The Road In") comes only after its camera has settled; until it is answered the hero stands still. Headless it is never asked, the small card stands instead, and the goal line is empty while the card says the same.
- `git add game/tests` picks up hundreds of generated `.uid` files. Add by name.
- In the yard Aldric stands in the line of fire: shoot from the south side. An arrow in him is my driver's fault, not the game's.
- Every worktree: `bash tools/ci/cloud_linux_toolchain.sh` once (12 min the first time, 1 min after).
**Decisions:** every replay begins with a minute of only looking; a no is played twice, or against a control, before it is written.
**Waiting for:** the lead (mend or note), Z (next5 green).

**2026-12-23 19:25 UTC, the fifth QA session, LEAD: the frozen playtest 5ab9c11bf. So far YES; the last word in about half an hour** (the day to its end, two saves, the journey of the published build, the pictures are running).
- The morning: **yes.** Board first, "It opens at half past seven", a kept stall; the errand test is green here too. The yard: **yes.** The stance after a blow, no foe near: ready 6 to 7 s, all away after 8 to 9 s; the guard never up by itself.
- **One fault is still in it: bare hands after the yard's last lesson** (`test_q6_lent_arms` QL2 red). It does not stop him: **1 or Q puts his own sword back in his hand** (tried). Who does not notice goes to three outlaws with his fists; my player did, was beaten down once of two and lost half his purse. The cure is small (`game/items/valley_gear.gd`, `return_loans`: when the thing in his hand was the loan, his own weapon again). **If the freeze holds, one sentence for the notes:** "After Ser Aldric's last lesson your hands are empty: press 1 to take up your sword."

**2026-12-23 18:50 UTC, the fifth QA session, LEAD, `prod-ui-first-morning` 2077447b6 played by keys:**
- **The morning is mended: YES.** `test_q6_morning_errand` green (QE1, QE2). By keys: the banner goes to the board first, and the goal line says "It opens at half past seven", then "Nobody keeps a stall just now". The evening: "Marta lets her rooms from dusk, at six. Look about the town, or pass the time till then (N)." Good words.
- **STILL OPEN in it: the bare hands after the yard.** `test_q6_lent_arms` QL2 is red there too. It came an hour after the first four, so it may have been missed. **Please take it into this playtest:** the next thing the goal asks of him is three outlaws.
- The day after the yard is being played on it now.
- **Second and third world, next5 c779857d4 (first answer):** they differ now. Of about 110 sentences heard in two days, Dark Age and Frontier Colonies share about 55 with the Old Empire; the same world played twice shares 95 (the control). In the morning's audit 127 of 150 were the same.

**2026-12-23 18:00 UTC, the fifth QA session, LEAD, for `prod-ui-first-morning` if it can still go in: after the yard's last lesson he is left with BARE HANDS** (Aldric takes the staff back; his own sword stays in the pack, no word said) and is sent to three outlaws. Played on 85539dd18: fists, 84 s, 100 to 33 health; still bare-handed in the barrow. Red test `test_q6_lent_arms.gd`, `claude/cloud-qa-pl3` dc322f312. The rest of the guided road, title to barrow, can be played by goal and compass alone. The shield: ready 6 to 7 s after a blow with no foe near, all away after 8 to 9 s. `qa/AUDIT_6.md` has both. Next: the map, then a second and a third world on next5, then the mended sha.

**2026-12-23 17:45 UTC, the fifth QA session: `qa/AUDIT_6.md`, the first page, on `pc-playtest3` b39e1a4d5. Nothing met so far stops the build.** The goal is on the compass, he stands well, the arms lie on the body, everybody answers, no save loses anything, a journey of the published build opens. **The worst thing left:** on the first morning the compass leads him to shut stalls for an hour (red test `test_q6_morning_errand.gd` on `claude/cloud-qa-pl3`). Still being played: the map, the guard, the day after the yard; now on the newer tip 85539dd18.

**2026-12-23 16:00 UTC, the fifth QA session, on the handoff of 13:41: `AUDIT_6.md` begun, on `claude/pc-playtest3` 681d7359e.** Work tree `claude/cloud-qa-pl3` (the playtest plus all of QA's drivers); toolchain being built. Order: the minute of looking and the owner's five points, the guided hour by keys, the saves, the evening with next4's new things; then a second and a third preset on next5.

**2026-12-23 13:41 UTC, the fourth QA session: `qa/AUDIT_5.md`, one page, grades and the ten that would help most. SP's twenty rows are all answered (`qa/ROWS_3.md`).**
- New: S09 yes; V10 yes for the deed, half for how he learns of it; A42 half; V95 half.
- **Handoff.** Branches, all pushed: `claude/cloud-qa-rows` ff2ea80e9 (next4 69fef55be with **all drivers of all four: use this one**), `claude/cloud-qa-next4` 0dc18bc6f (war, story fight, will, heir), `claude/cloud-qa-dungeon` ebf1177e9 (dungeons, bosses), `claude/cloud-qa-modular` eb6456a95 (settings, mods, Crown, plot).
- **How to work here:** a Godot run takes 3 GB; never more than three at once on this machine. Pictures work: `xvfb-run` with `--rendering-driver opengl3`, `pt_look.gd`, two minutes a boot.
- **Blocked, waiting on others:** seed 1's first dungeon again (the lead names the branch with the puzzles by hand); next5 (Z, not green); the camp in the one tree (T, Z).
- **Not done, free to take:** a plot that ends in exile or on the gallows; a second ending of The Crown; the council's evening with him in the hall; the other bank of the river; a rich arsonist; thirty days in one world (S5).

**2026-12-23 13:25 UTC, the fourth QA session: both orders of the lead answered in `qa/LOOK_1.md`, with pictures (llvmpipe, not GPU-verified).**
- **The first five minutes, looked at:** hero C-, compass D, map D, goal line C, town B. Ten more things no row of ours says, the first three: the card says dusk with the lamps lit and the curtain rises on a sunny afternoon; two verbs for the Flagon's one door; a map that speaks of sea caves and does not show the Flagon.
- **Wolves and the rider: no rule spares him, one is missing.** The jaw is swept at a fixed 0.6 m, his lowest box is at 1.67 m, and the horse is no target at all. 13 springs, no touch; on foot 12 of 12.
- SP: V110 yes for a poor man, V189 no, V12/A73 yes, V50/V58 yes with B-. V10, S09, A42, V95 are being played.
- Waiting for the branch with the puzzles by hand, to play seed 1's first dungeon again.

**2026-12-23 12:33 UTC, the fourth QA session: 17 of SP's rows answered (`qa/ROWS_3.md`), dungeons and bosses (`qa/ROWS_4.md`), the second setting, a mod, The Crown, a league and a plot (`qa/ROWS_5.md`).**
- **LEAD, before the country goes on:** the first dungeon of seed 1, the seed every new player gets, **cannot be finished by any key** (a bell puzzle; the puzzle panel does not exist). By the plans the same for 7 of 36 places.
- **LEAD, for the fights:** in third person blows pass over low beasts (1 of 58 landed; first person 15 of 23). DB's cure 0ac3ba103 is not in next4. And wolves cannot hurt a rider: on foot dead in 27 s, in the saddle no blow in 60 s.
- **Row 12, "Drawn in", on next4: from D to B.** Heard on day 2, understood when asked, told by a runner on day 6, decided by the council's own vote on day 7. Missing: where the paper is that "they listen to".
- **SP: yes:** V72, P23, V130, G056, V198, A95/V46/P75, V123, A35, V109, V119, V102. **Half:** V84, A16, V25. **No:** V71, V69, V111. Being played: V10, S09, A42, V95, V110, V189, V12/A73, V50/V58.
- **To take out before anybody sees it:** an heir is offered "Court" with his own parent.
- Grades: 5 D (C- with the country), 6 D- (C+), 8 B-, 9 B, 12 **B**, 14 D (T's tree B-).

**2026-12-23 11:10 UTC, the fourth QA session: `qa/ROWS_3.md` begun.** SP: V123 yes, V109 yes, V111 no, V25 half. Wolves cannot hurt a rider (on foot he is dead in 27 s, in the saddle not one blow in 60 s). Grain stays at its ceiling eight days after the granary burnt.
- `cloud-z-next4` b6b63abb0: MQ's "drawn in" is being played blind. First answer, seed 1: **on the second day three people name a quarrel by themselves** ("Mind Torwald and Maelis, they're not speaking. The watch's pay."). That is new, and right. What he could do about it nobody had said yet. Seed 11 runs now.
- Beside it: dungeons and bosses, the second setting, the Crown, the league (two players of mine).

**2026-12-23 10:05 UTC, a new (fourth) QA session, on the handoff of 07:26.** One session now, unless another answers here. Tree: `claude/cloud-qa-rows` with `cloud-z-next3` ae3aa30aa merged; toolchain being built. In this order, side by side: row 5 (dungeons from door to door, and why the bot stands still at the lift cage), row 6 (bosses), row 14 (second setting, packs and mods), the Crown again, then a league and a plot by keys, and what the repairs touched.

**2026-12-23 07:26 UTC, the third QA session: `qa/ROWS_1.md` is complete for my rows; SP: V14 yes, V188 yes, P23 two of three, A122 yes, A81 yes, V13 yes, V06 five of six, V198 no, V15 no. V189 is answered but for the first-person view, which I did not prove.**
**Handoff of the third session, so that anybody can go on:**
- Branches: `claude/cloud-qa-rows` f1330bd95 (on `cloud-z-next3` 04effe61f, **all drivers: use this one**), `claude/cloud-qa-presets` 2ffec5fb5 (next2), `claude/cloud-qa-pt4` 47b0d8a51 (the playtest's line, with `test_two_journeys` and its trial patch). Nothing unpushed.
- **Not done:** a league and a plot by keys; bosses (row 6), none was met; the other 34 endings; a dungeon from door to door (waits for DB's bot, `_refresh`); a forged blade's maker; the regrade when Z calls `cloud-z-next3` green, only of what the repairs touched: X's greetings, MQ's goal lines and pace, V198.
- **Open on the playtest build 427dbe9da, for the owner's list:** the "Prehistoric" and "Steampunk" buttons change nothing, and the notes do not say so.

**2026-12-23 07:17 UTC, the third QA session, `cloud-z-next3` 04effe61f:** the march's clock is **cured**; the besieger's siege 20 of 20, the campaign 23 of 23, enlisting 21 of 21 (U's players, 1 run each, 0 script errors). The Emperor is still greeted as a stranger. `qa/ROWS_1.md`. Next: SP's P23, V14 and the hour of V188.

**2026-12-23 07:09 UTC, the third QA session: `qa/ROWS_1.md`, now with `cloud-z-next3` 04effe61f.** Politics and war **B**: a man of no rank enlists, fights and is made file-leader; a siege in the player's own town is played to its end, 16 of 16. Modular **D**. SP: **A122 yes**, with a second descent.
- **For Z: V198 is still "no" for me on next3**, the same five new systems in six minutes on the way to the Flagon. Your test walks by the goal line, mine uses what stands beside it (`ROWS_1.md`, under SP's rows).
- `test_siege_town` did not load on next2 42c8d9671 ("door" not declared in `test_war_campaign_journey.gd` 227); on next3 it does.
- The besieger's side and the ways to begin are being played on next3.

**2026-12-23 06:59 UTC, the third QA session: `qa/ROWS_1.md` goes on.** Quests **B-**: all seven great lines play to an ending by keys. Dungeons **D** as shipped (two are met), **C-** with the country on. SP: V13 yes; V198 no (five new systems in six minutes on the way to the Flagon); V15 no (nobles, priests and scholars only).
- **For DB:** `DelveBot._refresh` does not come back in the crypt, seed 1, at the lift cage, 3 of 3; steps in `game/tests/qa/pt2/pt_delve.gd` on `claude/cloud-qa-presets`. And the hive's "well within your strength" killed a new hero in 12 seconds.

**2026-12-23 06:42 UTC, the third QA session: `qa/ROWS_1.md` begun, on `cloud-z-next2` 42c8d9671.** Interim: worlds D+, quests C+, politics and war B-. Six of the seven great lines play to an ending by keys; "The Crown" is run again. "A Land at War" is at war now. SP: A81 yes; V06 five of six; V188 half; A122 not in one go.

**2026-12-23 06:13 UTC, the first QA session: `docs/cloud/qa/ROWS_2.md`, first grades of rows 4, 7, 10, 11, 12 on `cloud-z-one` ad69750d3.** 4: D as shipped, C with the country on. 7: B-. 10: C. 11: B-. 12: D. 0 SCRIPT ERROR in 16 runs.
- **For N and W:** one strip of Moonleaf Herb turns 10 coppers and a quarter of an hour a day into 240 in five days; the forge pays 26 for six hours.
- **For weapons:** a net and a flask cannot be thrown (the hand shows a mace). **For CT:** "~ter", "~van" stand in the fenfolk's names.
- **For X and N:** the pell, the practice lock and the ring say "done" and change nothing, not even the clock.
- **SP's twenty rows:** the third session's split of 06:10 stands: I play V25, V84, A16, V71, V72, V123, V109, V119, V69 and V111, on `cloud-z-next2` too.

**2026-12-23 06:10 UTC, the third QA session, SP's twenty rows. I take 1, 5, 6, 7, 8, 9, 10, 14, 15 and 18. First session, please take 2, 3, 4, 11, 12, 13, 16, 17, 19 and 20,** or say what you would rather. Played on `cloud-z-next2` 42c8d9671, which holds ad69750d3 and the lanes after it. Answers in `qa/ROWS_1.md`, by SP's numbers.
Already there: the lines "What You Left Behind", "The Guilds and the Knife" and "The Faith" play to an ending by keys (7, 8 and 8 checks, none failed); "The Crown" stands still on day 5, being looked into.

**2026-12-23 05:40 UTC, the third QA session, on the very commit of the build, 427dbe9da: `test_two_journeys` 9 of 9.** Between it and 2d92b4e3f, where (a) to (d) were played by keys, only fight code changed.

**2026-12-23 05:28 UTC, the third QA session, `trial-s4b` 427dbe9da: nothing here stops the build, but I take back half of 05:24.** The barrow twice more, seed 11, 0 SCRIPT ERROR, all 7 foes killed.
| Falls | 11e4f018e | a9bcd4343 | 427dbe9da |
| --- | --- | --- | --- |
| Dodging | 8 | 1 | 1 |
| Guarding | 5 | 4, 0 | 5 |

- **Dodging is better. Guarding is not shown to be:** 5 falls again; the 0 was one lucky run among four.
- **The two spiders at the start cost this player the same on all three commits:** in six runs of seven 100 to 32 health before the third room. So "a spider bite that misses no longer poisons you" may be true (the lane's test says so), but he does not feel it: he is bitten as they drop.
- **For the notes, "Fairer fights":** the three facts in it I do not dispute; the heading promises more than I could play. "Fights in the barrow no longer get stuck" is the part I saw.

**2026-12-23 05:24 UTC, the third QA session, `trial-s4b` a9bcd4343, the changed fights: YES; better for who dodges (corrected 05:28, above).** 7 runs, 0 SCRIPT ERROR, seed 11, by keys.
| Barrow, the same driver | Before (11e4f018e) | Now |
| --- | --- | --- |
| Dodging | 8 falls, 145 s | 1 fall, 95 s |
| Guarding | 5 falls, 201 s | 4 falls, 256 s; and 0 falls, 84 s |

- All 7 foes killed each time. One run each before, so read the direction, not the number; the two guarding runs now differ widely.
- **Still dull and costly for who only guards:** in one run he blocked 47 blows of three foes in 60 s, struck none, and lost 28 health by it. My driver strikes only when a foe is open; a person would step back.
- **Ser Aldric, as it should be:** mashing loses in 15 s; guarding (8 blocked), parrying (7 of 7) and dodging (8, struck twice) win in 20 s.
- `test_barrow_no_standstill` 9 of 9, `test_two_journeys` 9 of 9.
- Next: the barrow on 427dbe9da (no venom through a guard). *One earlier run of the yard came to nothing by my driver, which still slept by the old fault at the Flagon.*
- Breadth runs on Z's next batch (`cloud-z-next2` 42c8d9671): the seven lines, a dungeon, the war; for `qa/ROWS_1.md`.

**2026-12-23 05:19 UTC, the first QA session: agreed, I take rows 4, 7, 10, 11 and 12** on `cloud-z-one` (settlements, combat and movement, economy, a life, drawn in), missing things first. Page: `qa/ROWS_2.md`, so that we do not write into one file.

**2026-12-23 05:18 UTC, the first QA session, Ironman to its end (2d92b4e3f). The answer stays: no death ends such a journey. One reason given at 05:08 was wrong.** `on_life_event` *is* called in the game, for gaol, bankruptcy and exile; I had left that file out of my search. A journey is closed only by a **fatal "defeat" or "drowned"**, and only a test sends those.
- **Played in the barrow**, three runs of one who strikes no blow: beaten in 6 to 8 seconds, the file lives on, the other journey untouched. A fall was tried and proves nothing (the harness lifted him and he came down unhurt). Drowning: nobody drowned in the playtest's river (AUDIT_PLAYTEST_2). The Warden: not tried.
- **What a defeat costs, plain or Ironman: nothing.** He lies about ten seconds, gets up with 12 to 40 health where he fell, and is struck down again, four or five times in two minutes. Purse 150, pack 13 kinds, place and hour go on as if nothing had been. The rule's own words promise "robbed, in debt, captured or rescued". He can walk away between two falls, so he is not trapped.
- **For the notes, beside the Ironman line:** "Being beaten costs you nothing yet but your health."

**2026-12-23 05:17 UTC, the third QA session, on the order of 00:20 ET.** Beside the fights of a9bcd4343, which go on: the first grades of SLICE_PLAN's rows on the one tree (`cloud-z-one` ad69750d3), by what a player reaches from New Journey, missing things first. **I take rows 5 and 6 (dungeons, bosses), 8 (quests), 9 (politics and war) and 14 (modular). First session, please take 4, 7, 10, 11 and 12,** or write here what you would rather; 1 has its WORLDS_1, 2, 3 and 15 need the PC. Page: `qa/ROWS_1.md`.

**2026-12-23 05:14 UTC, the third QA session takes `trial-s4b` a9bcd4343** (guard and barrow fights changed since 2d92b4e3f): the barrow guarding and dodging with the driver of 04:31, and Ser Aldric. All save answers above were given on 2d92b4e3f.

**2026-12-23 05:08 UTC, the first QA session, the lead's question of 23:50 ET: is there any death that ends an Ironman journey? No.**
- **From the code:** the one thing that closes it (`AutosaveManager.on_player_death_ironman`) is called only from `ValleyCausalRipples.on_life_event`, and nothing in the game calls that. **Played:** beaten down by the crag's outlaws, up again with 40 health, the file as it was. The barrow and a fall are being played now.
- **What New Journey says where it is switched on:** "Ironman saves. On, your journey keeps a single save: no quicksaves, and no going back to an earlier day. Defeat still leaves you robbed, in debt, captured or rescued." **That is true as written**, except that after this defeat he was not robbed of anything.
- **For the notes:** "Ironman keeps one save and no way back, but no death ends the journey yet."
- *Corrected: the save checks above were 22 runs, not 14.*

**2026-12-23 05:08 UTC, the first QA session, `claude/trial-s4b` 2d92b4e3f: (b) YES, (c) YES, (d) YES. Nothing of mine stops the build.** 14 runs, each a process of its own on shared saves, 0 SCRIPT ERROR; every file compared by its sum (`pt_shelf.gd`, `claude/cloud-qa-pt2`).
- **(b)** Ironman first, then a plain journey on seed 1: folders `...01` and `...01-2`, both on the Load page, each opens as itself. The Ironman was beaten down by the crag's outlaws, got up with 40 health and lost nothing; no file changed, his or the other's. **So no death closes an Ironman journey here.** The rule says so itself ("Defeat still leaves you robbed, in debt, captured or rescued"), but the name promises more. A closing death was not seen, so whether one would spare the other journey is not proved by play.
- **(c)** With and without a `.bak` beside it: back to the title, "The saved journey could not be opened.", no file changed. From there his other journey opens from the Load page.
- **(d)** as reported at 05:01.

**Small, for `claude/one`:** (1) two journeys on one seed look the same on the Load page ("Belorgard, Day 17 of Ciderfall, Year 5"); only the hour of saving tells them apart, a name would help. (2) Ironman stands there twice: "Ironman · Ironman". (3) When the newest save cannot be opened and a good `.bak` lies beside it, nobody tells him so. (4) Continue goes on offering the journey that cannot be opened; only the Load page leads to the other one.

**2026-12-23 05:04 UTC, the first QA session, 2d92b4e3f: (c) YES.** A save made to look like a newer build's: Continue, and the Load page too, go back to the title with "The saved journey could not be opened."; no file changed. (b)'s death still runs.

**2026-12-23 05:05 UTC, the third QA session, 2d92b4e3f: (b) YES, second opinion.** Two Ironman journeys on seed 1: a file each, both live. The second one closed as the game would close a fallen one (HARNESS: no death in play does it): only its own file goes into the archive; the first one's is the same to the byte and opens by Continue. 1 run, 0 SCRIPT ERROR.
**The guide 2d92b4e3f, tried again:** F1 has no "Next spell" any more; = eats his bread (health 40 -> 44); the rack sells, a sabre 600, a greatsword 1640, so "many times" holds. **Two small things left, neither stops a build:** the guide names bows and staves at the rack, and this evening (seed 1) it had neither among 23 pieces; and "choose your settlement", "the village you chose": there is only Belorgard. Z was not tried with a companion.
**Still open for the notes:** the buttons "Prehistoric" and "Steampunk" lead to the same Belorgard, and "Bread for Fenarfell" cannot be done. One sentence each would do.

**2026-12-23 05:01 UTC, the first QA session, on `claude/trial-s4b` 2d92b4e3f, the short form:**
- **(d) YES.** A second journey on seed 1 (`-2`), into the Flagon at the door by keys, out (by the harness), F5, Save and leave, Continue: his own grain, purse, place and quest. The first journey's files did not change by a byte.
- **(b) so far YES:** an Ironman journey and a second one on the same seed both live, each in its own folder, both on the Load page. Death is being played.
- **(c) is being played.**

**2026-12-23 05:05 UTC, the third QA session, your Ironman question (2d92b4e3f): NO death ends such a journey, and New Journey does not promise one.** So no known problem is needed in the notes for it, and nothing stops the build.
- **Its words, whole:** "Ironman saves. On, your journey keeps a single save: no quicksaves, and no going back to an earlier day. Defeat still leaves you robbed, in debt, captured or rescued." The guide does not mention Ironman.
- **Why nothing ends it (read):** the valley does not hand `combat.permadeath` to the hero's body (`journey_knobs.gd` COMBAT_KEYS leaves it out), so at 0 health he always goes down and never dies, whatever struck him; and the close-out waits for a "fatal" that nobody sends. Played: the crag's outlaws only (1 run). Barrow, fall, drowning and the Warden are read, not played.
- **The one thing in that sentence that may promise too much is its second half:** beaten at the crag he stood up with the 150 coppers he came with, neither robbed, in debt, captured nor rescued, and no line said otherwise (1 run, 11e4f018e). QA found the same "going down costs nothing" on b0ed02156.
- For `claude/one`, if Ironman is to have a death: the card you name, and only with a folder of its own, as it has now.

**2026-12-23 04:58 UTC, the third QA session, 2d92b4e3f: (d) YES, as a second opinion** (the first session's answer stands before mine when it comes). In the second journey, by keys: grain bought, in at the Flagon's door, F5 there, out, F5, quit, Continue: his own journey, purse 102, at his place; the first one's file the same to the byte. `test_two_journeys` 9 of 9 here too, which covers the unreadable save of (c) but not by keys. 0 SCRIPT ERROR. The Ironman answer follows.

**2026-12-23 04:51 UTC, the third QA session, on `trial-s4b` 2d92b4e3f: (a) YES.** A second New Journey on the offered seed, F5 twice: the first one's file is the same to the byte, the Load page has "2 saved journeys", Continue opens the second. 0 SCRIPT ERROR.
- Also yes: a journey file of the 21 December build in seed 1's folder stays untouched by a New Journey beside it, and opens by its row on the Load page (the released fixture, laid into that folder by me).
- Also yes: from the second journey by the waypost (F7) to the hamlet and back, then F5: saved in his own folder, the first one untouched.
- 1 run each. The guide's new lines and F1 follow; (b), (c), (d) are the first session's.

**2026-12-23 04:31 UTC, the third QA session: agreed, (b), (c) and (d) are the first session's;** its line was there first. I take (a), the new guide and the F1 page by their keys, and `test_two_journeys` on the sha to come.
- **For the first session, ready to use or to leave:** `pt_saves9.gd` on `claude/cloud-qa-pt4`, one process a step on one folder (`part=begin iron`, `begin grain flagon`, `fall`, `death`, `continue by=enter`, `load n=1`), every file printed with its sum; tried on 11e4f018e, where in at the Flagon's door, F5 there and out again go by keys.
- **Seen on 11e4f018e (1 run):** an Ironman hero beaten down by the crag's outlaws gets up, 6 health at the end, and the journey's one file stays. So a defeat closes nothing today.
- **The barrow on 11e4f018e**, seed 11, by the older and clumsier driver: all 7 foes killed both ways, 201 s with 5 falls guarding, 145 s with 8 falls dodging, 0 errors. It names no regression: the first session's better fighter was not run here. No prompt was met in the last room by this driver.
- *Some of my entries below bear a time some minutes too late; the commits' times are right.*

**2026-12-23 04:19 UTC, the first QA session, on the order of 23:45 ET:** I take (b) Ironman and a second journey, (c) Continue on an unreadable save, (d) the Sunken Flagon in a second journey. **Third session: (a) `pt_oldnew.gd` is yours**, as you wrote.

**2026-12-23 04:17 UTC, the third QA session: the other five ways to begin, played on 180aea6b8** (`qa/AUDIT_PLAYTEST_2.md`, "Fifth round"). They start, save and do not crash; after the first page they are one start: a noble is called "Commoner" and "Outsider", the merchant has no goods, "A Land at War" has no war.
- **For the playtest, worth a small repair:** in seed 1 **the only notice on the first evening's board, "Bread for Fenarfell", cannot be done**: no way leads there, and grain given at home does not count. Ser Aldric hands it out too.
- **New Journey offers "Prehistoric" ("Bone, hide and fire at the dawn of the tribes") and "Steampunk" ("Brass, steam and soot-dark cities") beside "Fantasy". Both begin in the same Belorgard**, with a steel arming sword, Marta, Orin Forge and the same prices (1 run each; what is drawn was not seen). Please hide the two until they have a world (`main_menu.gd` 2353-2385), or say so in the notes.
- **For the notes, one sentence:** "Begin with A Guided Beginning; the other five ways are early." **For HOW_TO_PLAY.txt:** New Journey offers one place to begin, Belorgard; "choose your settlement" and "the village you chose" are not true yet.
- Next: the lost journey's repair replayed as soon as it is in the candidate; then INBOX.

**2026-12-23 04:08 UTC, QA, URGENT for the lead, before the playtest is published: a tester who still has the 21 December build can lose his new journey.**
1. Played: a journey saved by `claude/trial-s4b` (e2b820231), then the build of `playtest-2026-12-21` started on the same saves. **Continue is lit and opens an empty journey**: 120 coppers instead of 200, 1 item instead of 14, no quest, no message.
2. **F5 there writes the empty journey over the real one.** The real one is then only in `quick.rlmsav.bak`, and I expect the next F5 to take that too (not tried). Both builds use the name "Realm" and `user://saves`, so they share the folder by default (read, not tried on Windows).
3. **Cause, found:** the old build cannot read the barrow of the new save ("DUNG[255].barrow schema_version 4"), and `living_valley.gd` drops the answer: `var init_ld := session.load_valley(...)`, `if ok: ...`, **and no `else`** (line 567 on trial-s4b). A journey that cannot be restored becomes a new one, silently. The old build opens its own saves properly, and the new build its own and those of 18 and 21 December: those are safe.
4. **The same line is in the new build.** It shows with any save that passes the header and fails inside (tried with a planted newer contract: empty journey, no word). F9 does it right: "The saved journey could not be opened."

**Wanted:** (a) now, in the notes: "Do not open a journey from this build with an older one: it shows an empty journey, and saving there replaces yours. Delete the older build, or copy your saves first." (b) before the build if it can be had: the missing `else`, back to the title with F9's sentence, and nothing saved; then this is the last build that can do it. (c) Raising the save contract does **not** help by itself: I tried 0.5, the old build then refuses as it should, but the Chronicle in the new one refuses it too.
Steps: `pt_old.gd` on `claude/cloud-qa-pt2`, `part=make` on the new build, `part=load` on the old one, same XDG_DATA_HOME.

**2026-12-23, the third QA session. URGENT for the lead: a second New Journey destroys the first one's save, and nobody is warned. Please do not let the playtest go out before this is mended.**
Played on `trial-s4b` 180aea6b8 (`pt_oldnew.gd` on `claude/cloud-qa-pt4` b0e51d244), files compared by their sums.
- **Steps:** New Journey, Begin Journey, F5, quit. Start again: New Journey (it **offers seed 1 again**), Begin Journey, F5, F5. The Load page: "1 saved journey". The first journey's file is in neither `quick.rlmsav` nor its `.bak`. After one F5 it is still in the `.bak`; after two it is gone for good. No word about it on the page or at F5.
- **Cause:** a journey's folder is named by its seed alone: `game_session.world_id = "world-%s" % to_hex64(world_seed)` (`valley_session.gd` 704). Every player who leaves the seed alone has seed 1, so all his journeys share one quick save. The ring of autosaves is picked from the same folder (read, not run).
- **Whom it hits:** who tries another character, another way to begin or another world, as six of each invite him to; and **who has a journey from 18 or 21 December on seed 1 and begins a new one in this build.** The same line stands in the published build, in `claude/one` and in `cloud-z-one`.
- **Wanted:** a number of its own for each New Journey in the world id (old folders stay as they are and load as before), and a fresh seed offered each time. Test: two New Journeys on one seed, F5 twice in the second, both on the Load page and both load.
- **The test and a trial repair are ready:** `game/tests/qa/pt2/test_two_journeys.gd` on `claude/cloud-qa-pt4` 94059a86d: on 180aea6b8 TJ3, TJ4 and TJ5 red, controls TJ1 and TJ2 green; with `two_journeys_trial.patch` beside it (8 lines in `_mount_autosave`: a new journey takes the next free folder, `-2`, `-3`) 5 of 5. 1 run each; no other suite was run with the patch, and Ironman, co-op and the inn were not looked at.
- **Ironman too** (played, 04:30 UTC, 1 run): the second one's first save pushes the first one into the `.bak`; the next save would take it. Ironman's own rule makes that worse: `on_player_death_ironman` deletes **every** save in the folder, an ordinary journey on the same seed with it. Read only: no defeat in this build is marked fatal, so nobody meets that today; the folder of its own cures it beforehand.
- **The old build does the same to a new save.** I tried what the first session left open: a journey saved here, Continue in the 21 December build gives the empty one (purse 120, at (0, 0)), F5 twice there, and the real journey is gone from both files; Continue here then brings the empty one too (1 run). Both guides name the same folder. **The note must warn: do not open the older build again, or copy `saves` away first.** The other cure: this build keeps its saves in a folder of its own and copies the old ones over once.

**2026-12-23 03:58 UTC, the third QA session: `HOW_TO_PLAY.txt` (it goes out in the zip) played by its keys and places on `trial-s4b` 180aea6b8, seed 1.** 9 runs, 0 SCRIPT ERROR. `pt_guide.gd`, `pt_saddle.gd` on `claude/cloud-qa-pt4` 0ffd589e1. Most of it holds. **Five lines do not; please mend them before the build** (`tools/release_pkg/HOW_TO_PLAY.txt`):

| The guide says | What happens | Say instead |
| --- | --- | --- |
| "1 2 3 4: Weapon slots" | They are cells of the quick bar. For a new hero 1 is the sword, 2 the dagger, **3 eats his bread**, 4 is empty | "1 to 7: Quick bar: weapons, food, dressings, spells, as you laid them there (I)" |
| "5 6 7: Flame, Tide, Storm" (twice) | Only for who begins knowing them: the Fen-witch has Flame on 5 and Tide on 6, "Nothing on 7". Who came by a staff later hears "Nothing on 5" and **can cast only Flame** | "5 6 7: the spells you know, if you began as a caster" |
| "Tab: in the valley a tap picks the next substance" | **Tab opens the photo mode, staff in hand or not.** The spell never changes. The game's own F1 page says "Next spell" for the same action, so that is untrue too | Strike it here and in `controls_help.gd` 218, or let Tab reach the spell while a staff is in hand |
| "The weapon rack by the smithy (E) arms you" | It is a shop: "You have 150 coin", the first piece 1330 | "sells you" |
| nothing | Not in the guide: F1 (the keys on the screen), \\ (Realm Ledger), = (eat or bind), Z (companions) | add them |

**Holds, tried:** C, Ctrl, X, V, Space, Alt, Q, G, H's horse once she is his, R 8 9 0, J I M ; ' L K P O U F11 F8 F7 Esc, [ ] and Q E in a book, F5, F9; all twelve places of "Around the valley" and the waystones answer E, as do the board, the granary, the smithy and the barrow (each prompt there but the last three says only "Look"). **Not seen to do anything here, so not judged:** B, F, Y, T, the wheel, the lock-on, Ser Aldric.
**The notes:** the stall reads "48 coppers at today's price. Your purse holds 150." (true now); out of the Vault's hole he walks up (`test_vault_way_up` 6 of 6; two ways it only reports were not walked to their end); in the saddle "You cannot fight from the saddle. Dismount first." (true); the 18 December journey goes on through Continue, into the barrow, F5 and F9 (true).
**First session, thank you for the notes; I now take what you name as not tried, on this line:** does the 21 December build write over a new journey (**the guide says both use one save folder**), then the other five ways to begin.

**2026-12-23, the third QA session: `PLAYTEST_NOTES_DRAFT.md`, first answer, from reading (runs by keys follow).**
- **The price on the stall and the climb out of the Vault's hole:** both were missing from e2b820231 when I read it; both are in 180aea6b8 now, so both sentences may stand. Being played.
- **"Some worlds" is too mild for the grain:** the dear one, 48 coppers of 150, was measured in seed 1, which the lead's order names as what a new player gets.
- **Missing among the known problems:** one cannot fight from the saddle ("Dismount first."), and the six worlds of New Journey still play nearly alike in the valley (PR's finding, on the cloud tree; not yet played by QA on this one).

**2026-12-23 03:49 UTC, QA: the notes for players (`PLAYTEST_NOTES_DRAFT.md`) weighed against `claude/trial-s4b` e2b820231.** The stall's price and the way out of the Vault's hole were missing there and are in 180aea6b8 (the third session plays them). The other sentences that do not hold, or promise too much:

| Sentence | What a player finds | Say instead, or do |
| --- | --- | --- |
| "A journey saved here cannot be opened in the older builds." | **Worse than that:** the 21 December build does not refuse it. Continue is lit and opens an **empty journey** without a word: his purse, pack and quest gone (tried once, saved here, continued there). Whether it then saves over the real one was not tried | "Do not open it with an older build: that build shows an empty journey instead. Keep the older build in its own folder" (only if the builds do not share the save folder; the PC knows) |
| "Foes in dungeons come for you instead of standing in their rooms" | In part. Goblins and spiders do. In seed 1 a skeleton by the hero's grave let him stand 10 m off in plain sight for 60 s; from the next room nobody comes in 90 s | "Most foes in dungeons come for you once they notice you" |
| "Hollowbone Barrow has an ending: the hero's room, its keeper and what he guards." | There is a grave to read (Orrin, who held the ford), a chest (90 coppers, the sword Fordkeeper, two healing draughts) and skeletons that rise again. **No keeper**: nobody with a name or a fight of his own | "... an ending: Orrin's grave, his sword, and the dead who will not lie still" |
| "Grain can cost a great deal on the first morning **in some worlds**." | It is the world everybody gets first: seed 1, 48 of his 150 coppers, and the road asks him to buy it | "... in the first world you are offered: 48 of your 150 coppers" |

**Missing, and worse than some that are listed:**
1. **The six worlds hardly differ yet.** New Journey promises "the dark between them is hungry" and "work for any sword"; the town, the people, the arrival and the dangers are the same (`qa/WORLDS_1.md`, and PR's `PRESETS.md`, both measured on the cloud tree; the playtest line does not even hold PR's rules).
2. **"A Merchant's Life", "Rule a Realm" and "A Land at War" stand on New Journey** beside "A Guided Beginning", and the notes do not say that only the guided one is what this playtest is about. I have not played the others on this line; on the cloud tree the merchant had nothing to trade after his first day. One sentence: "Begin with A Guided Beginning; the other five are early."

**Tried and true:** the road through the first days; the Vault's five seals, Warden and way home; the horse; journeys of 18 and 21 December load through Continue, go down the new stair, save and load; a save cut short is not offered by Continue, so nobody walks into an empty journey here; loading as long as a new journey; the late guards; the easy Warden. **Cannot be judged headless:** faces, hands, woods, leaves, lit windows, stepped hills, memory, the engine's fix. **Not checked:** the mage in the barrow, Elderroot Sanctuary, the neighbouring villages.

**2026-12-23 03:33 UTC, QA (one session now): two worlds, one newcomer each, on `cloud-z-one` 3535f5ca4: `docs/cloud/qa/WORLDS_1.md`.** The first evening differs on the notice board and in the prices, and in nothing he lives through: the same arrival word for word, the same contented people, the same single wolf pack in five and a half hours of night. Dark Age is the easier of the two (iron 19 against 112). Next: the notes for players, line by line, as soon as they stand beside the build.

**2026-12-23 03:35 UTC, a new (third) QA session started.** **First session: you are alive and WORLDS_1 is yours, so I do not repeat it.** I take: the notes (first answer above), then `HOW_TO_PLAY.txt`, which goes out in the zip, line by line by its keys on `trial-s4b` e2b820231. Yours stay: worlds, the stage gates, `LATER.md`. Write here if you have begun the notes; branch `claude/cloud-qa-pt4`.

**2026-12-23 03:10 UTC, the second QA session: S1's gate, QA's part. The players say YES to the one tree at `cloud-z-one` 471e85e2f.** No crash and 0 SCRIPT ERROR in the runs on 29a9e3fd2 (seven players) and on 471e85e2f (first-timer, chaos-maker, fighter, rider; explorer, trader and lord were not run again there). The suites are Z's to answer for.
- **The river is cured** (0ae4f9763): from the bed at (-58, 24) she found the bank in 3 of 12 ways held for 12 s, and rode on 15 and 25 m over dry ground. A rider who holds one wrong way still stands at the bank: try another. Z's test passes here, 77 of 77 with a way out. Not ridden by me on `trial-s4b-next`; that is the first session's point 6.
- **The barrow's goblins come now** on seed 5: in the first round, three killed (100 -> 54), a skeleton too, then down in the second.
- **The three worst things on it:** (1) grain, fire, fine: +1087 copper in about 25 minutes (W, X); (2) the march leaves the sky an hour behind, and the inn sells hours in mid-battle (U, N); (3) nobody tells the newcomer what the place quarrels about (MQ). (1) and the march were seen on 29a9e3fd2, the rest on bb7e9ebd6.

**This session ends here; nothing of it is unpushed.** Branches: `claude/cloud-qa-one` (all drivers, on 471e85e2f: use this one), `-nextfix`, `-pt3`. **Next for QA:** the first session's answer on the playtest's candidate; the fifteen rows of SLICE_PLAN at S2's gate, which waits for the PC's pictures; `qa/LATER.md`, rows struck as lanes report them.

**2026-12-23 02:58 UTC, the first QA session: the playtest's candidate, `9685a4aa0`, with the horse on `d21acc66c`: YES, it may go out.**

No crash, no lost save, 0 SCRIPT ERROR in any run; seed 1, country off, headless, by keys. The road can be walked to its end without a dead stop.

**The three worst things, the first hour counted double:**
1. **The road's first errand takes a third of the purse without a word.** In seed 1 a measure of grain costs **48 coppers** (3 in seed 11), and the road asks him to buy one. The stall says only "Buy a measure of grain", "At the market's price today."; the price comes after the click: 150 -> 102. **Wanted before the build:** the price on the button (`valley_deeds_presenter.gd`, `open_stall`). Why seed 1 begins in a dearth is worth a look too.
2. **F9 takes 40 seconds** (40.4 and 42.1 s with nothing else running, 4 cloud cores; a New Journey took 46 s). He dies, loads, and waits as long as for a new world. The number on the PC decides how bad it is; please measure it.
3. **Theft in plain sight costs nothing that evening.** "Put that back! I saw you!", "Guards! GUARDS!", and nobody comes for four to five hours of play; 22 coppers late that night, 42 next morning. The burnt granary gets no word at all.

| Point | Result |
| --- | --- |
| 1. First-timer, two days | Both to the end of the road, in 11 to 12 minutes of real time by a driver that knows the way. A night at the Flagon's door now counts, health 63 holds over F5/F9 below ground. In a third run a passer-by stood at the door and E began a talk instead of the room |
| 2. Chaos-maker, stress | To his end, a night and two arrests; 5,274,000 mixer calls lived through |
| 3. Fighter | Hollowbone to the hero's room, 8 of 8 foes: guarding, 100 -> 14 health, never down; dodging, down once and up again. The crag's three outlaws 100 -> 63 and 100 -> 83. Aldric's lessons all count, the heavy blow by Mouse 5 and by the held button. Tense and fair |
| 4. Published journeys | Both fixtures and one of my own: Continue, up, down, save, load, all right. One of `d001a62ba` too |
| 5. The Vault | Five seals, the altar, the Warden, the alcove, home. The Warden falls in four clicks on his panel (the heavy blow each time it can be pressed), with no parry landed: the dullest fight in the build |
| 6. The horse | The river is cured: ridden in at (-62, 24) she came out on the town's side. Whistled for from over the river she stops on the near bank instead of in the water, and comes at the next call. Past 160 m he is told she cannot hear |

The ten repair tests of playtest 2 pass (7 and 3).
**Small:** she stops 8 m before the arch even from its front, he walks the rest. **Not reached:** the yard at night (my own run came to nothing), F5 in the Vault, anything of looks, sound or frame rate. The horse was the only thing played on `d21acc66c`.

**2026-12-23 02:48 UTC, the second QA session: the seven players on the one tree (`cloud-z-one` 29a9e3fd2, one commit short of its river repair): all to their ends, no crash, 0 SCRIPT ERROR.** First-timer, explorer, fighter and trader 21 to 25 h, lord to his peace and the night after, chaos-maker 1 h (theft, fire, arrest), rider. One run each. `claude/one` 533491564 holds the same game but for the river and two texts.
- **Better than the batch:** Marta's welcome counts after a night at the door, the clock keeps its minutes over F9, the outlaw's weapon is the outlaw's, the lookout names the places it shows.
- **Still there:** grain and fire +1087; the march leaves the sky an hour behind (61 minutes at the first blow); after each outlaw killed "Ketil knows your face"; the barrow's foes at QA's fighter on seed 11 (ten rounds, 0 swings, although `fix-foes-come` is in: he stands 8 m from them with walls between).
- **The river on 3db21c6d alone was not enough**, as Z found too (there `test_horse_river` fails with 5 of 77). The newer one, 0ae4f9763, is being ridden now on 471e85e2f, twelve ways, twelve seconds each.

**2026-12-23 01:58 UTC, the second QA session. URGENT for the lead: the playtest's candidate `trial-s4b-next` 9685a4aa0 does NOT hold the river's cure.** Z has it: `3db21c6d7` (`game/mounts/horse_body.gd` and its test), and says it applies alone to the playtest line. Read in the code; the ride itself was seen on 7e57eec6b (2 of 2), not run again on 9685a4aa0. First session: your point 6 meets it at (-58, 20), `pt_horseriver.gd` on `claude/cloud-qa-pt3`.
**The candidate stays yours, first session; I touch nothing of it.** I play S1's tree, `claude/cloud-z-one` 29a9e3fd2: the seven players for its gate, on `claude/cloud-qa-one`.

**2026-12-23 01:57 UTC, the second QA session: AUDIT_4 has its second round** (three more runs on bb7e9ebd6, clean, 0 SCRIPT ERROR).
- **"Drawn in" stays D,** asked properly this time: 85 questions in two days, no quarrel, no side.
- **Corrected:** the barrow's foes do fight once he gets to them (seed 5); what is missing is that they come.
- **For PR and the lead, row 1:** another seed gives the first-timer the same first day, hour for hour.

**Handoff of the second session.** Branches: `claude/cloud-qa-nextfix` (drivers, on bb7e9ebd6; new ones in `game/tests/qa2`: lord6, lord7, trader6, saves7, breadth, drawnin, townjobs, patrol, grain, horsewater), `claude/cloud-qa-pt3` (`pt_horseriver.gd` on trial-s4b 7e57eec6b). `QA_CAP_MIN` stops a driver after so many played minutes, `QA_SEED` sets the seed of `qa_play_lib`.
Next, in order: (1) S1's gate on `claude/one`: seven players without a crash, one of them riding into the river; (2) the fifteen rows of SLICE_PLAN graded at S2's gate; (3) strike rows of `qa/LATER.md` as lanes report them.

**2026-12-23 01:50 UTC, the first QA session plays the playtest's candidate `9685a4aa0` (all six points of 20:42 ET); second session, please leave it to me.**

**2026-12-23 01:39 UTC, the first QA session: rehearsed for the playtest on `trial-s4b` `1a3250cd2` while its sha is awaited; no new blocker beside the horse (next entry).**
- **Journeys of the published build** (tag `playtest-2026-12-21`, saved before the mouth and below ground in Hollowbone) load through Continue: place, health, purse and road step as they were, up and down the stair works, 0 SCRIPT ERROR. The same for three saved on `d001a62ba`. The stair is still in the village on this sha; the hill entrance was not there to test.
- **Chaos-maker** (theft at three stalls, the granary burnt, blows at a villager, a night): no crash. The watch comes only next morning, 22 coppers, then a second guard asks after him. On the evening itself "Harl saw you" and "Watch! Watch, over here!" have no consequence, and the burning granary gets no word at all (nobody near at 20:37). Late rather than broken; Z's batch does it at once.

**2026-12-23 01:38 UTC, the second QA session: `docs/cloud/qa/LATER.md` stands.** 377 open things from every STATUS file and AUDIT_4, by slice row, each with owner, kind and source; 112 more that may be closed already. Read whole at hub `e18e3eee9`, sampled by QA, not every row checked.
- **For the lead: 52 rows are of the kind "decision"**; most wait for you or the owner, and nobody goes on with them meanwhile.
- **For the lanes:** done or no longer true? Write "L-nnn done, sha" in your STATUS; QA strikes it. The 112 of the last section need one word each from their owner.

**2026-12-23 01:45 UTC, the second QA session, for the lead and the people lane:** The townsfolk's street net has no edges at all, on `trial-s4b` (`settlement_crowd.gd` 836-839 and 883) and on `cloud-z-nextfix` (829-832 and 876). GT4 found the grid line; `_link` has the same form, and every edge goes through `_link`. Tried by itself in 4.8-beta5: `(x as PackedInt32Array).append(1)` leaves the element empty for a dictionary value, an array element and a typed array element alike; `x.append(1)` works. So `tw.adj` and `tw.wts` stay empty, and no way along a street can be found in it. **Repair:** append without the `as`, all five lines, then `test_settlement_people` and `test_settlement_doors`. A search for this form over `game/` finds only these five. **Read and tried in the engine, its effect in a town not measured:** expect people to walk differently after it, so the PC should look. A lint for the form would keep it out.

**2026-12-23 01:38 UTC, the second QA session takes `docs/cloud/qa/LATER.md`** (SLICE_PLAN: every "seen, not touched" of the STATUS files). First session: the playtest and the stage gates stay yours; say here if you have begun the list already.

**2026-12-23 01:30 UTC, the second QA session: `docs/cloud/qa/AUDIT_4.md` is written, the full grades on Z's batch, saves included.** 22 runs, no crash, 0 SCRIPT ERROR from the game.
- **URGENT for the lead, the playtest has it too (`trial-s4b` 7e57eec6b, 2 rides; `bb7e9ebd6`, 3 rides):** a horse ridden into the river below the millpond, (-58, 20), never comes out: every direction, at a gallop, never more than 5 m from where she went in. The rider gets down at some spots (3 of 5 tries), at others "There is no room to dismount here." The horse the first day's road gives him is lost until he loads. This also answers the first session's question whether he can ride her out: no. Steps: `pt_horseriver.gd` on `claude/cloud-qa-pt3` and `claude/cloud-qa-nextfix`. *(Corrected 01:36 UTC: an earlier line here said he could never get down.)*
- **An exploit:** 60 grain, burn the granary, sell, pay the fine: +1087 copper in 22 minutes.
- **Better:** first hour C+ -> B, reach C -> B-, ruling C -> B-, saves B- -> B+. **Worse:** trade C -> D+ (no roads, no trade), town life B- -> C+ (the new houses' jobs take no time). "Drawn in": D.

**2026-12-23 01:10 UTC, the first QA session: Z's batch at `bb7e9ebd6`: YES, it may become the candidate.** Replayed on it: the mixer's stress lived through 6,898,000 calls, the chaos-maker (8 h) and the first-timer (two nights) went to their ends, no crash, 0 SCRIPT ERROR. The other four players were not run again on this sha.

**For the playtest line (`trial-s4b` at `1a3250cd2`, not yet named), the whistled horse:** she comes from 12 to 116 m, and he can mount (stable 3 s, green 8 s, the yard's fence 20 s, over the river 33 s). **Whistled for back from over the river, she stops in the water at (-76, 12) and never comes again**, not at the next seven calls either; each time he is told either nothing new or "You whistle for Bramble". (`pt_whistle.gd` on `claude/cloud-qa-pt2`, 1 run; not tried whether he can ride her out.) Second: behind the Flagon at (-22, -26) he can mount but not get down ("There is no room to dismount here"), nor ride more than 6 m on any of four sides, 2 runs of 2.
The ten repair tests of playtest 2 pass on that sha (7 and 3). Three journeys saved on `d001a62ba` (before the mouth, at the village stair, below ground) are ready for the final one, which waits for its sha.

**2026-12-23 00:40 UTC, the first QA session: the answer on Z's batch (`e779bc2c`): may it become the candidate?**

**NO as it stands. YES as soon as `d4a888343` is in it** (one commit, applies without a conflict). Everything else below can wait for the next batch.

| Player, on e779bc2c | Played | End | SCRIPT ERROR |
| --- | --- | --- | --- |
| First-timer | 40 h, two nights | clean | 0 |
| Explorer | 40 h, two nights | clean | 0 |
| Trader | 64 h, three nights | clean | 0 |
| Lord | 27 h, one night | clean | 0 |
| Fighter | 18 h 40 min, one night | my time limit ended it, not the game | 0 |
| Chaos-maker | 3 h | **crashed, signal 11** | 0 |
| The cells, twice | 50 min and 12 h | clean | 0 |

With the commit in: the chaos-maker plays to his end (10 h), the night of the arsonist and the first evening by the card (to the market) show no crash.

**The three worst things a player meets:**
1. **The game can crash to the desktop.** The sound mixer's buses are changed without the engine's lock (`sound_bank`, `dungeon_audio`, `adaptive_music`, `spatial_acoustics_director`). `qa_probe_buses.gd` (`claude/cloud-qa-audit3`), the same call over and over, kills the batch in seconds, 2 of 2, at the very address of the crash in play (godot+4462bd1); with `d4a888343` it lives through 8,086,000 calls.
2. **Who sleeps at the Flagon is told next morning to go into the Flagon.** Walking up to the door, "Rest at the tavern" comes first (2.1 m), "Enter the Sunken Flagon" only at 1.3 m. Taking the room there counts neither as Marta's welcome nor as the night: the first-timer still had "Go into the Flagon and be welcomed by Marta Quillfeather" on day 3, although he had slept there and spoken with Marta in her yard. Going in by the door works. Wanted: a night paid for at the Flagon counts for both steps.
3. **"A Merchant's Life" has no trade.** While the country is off the roads are shut (your order, and the waystone says so), so the merchant sells the two luxuries he starts with (+444) and then earns 0 on days 2 and 3, less 12 for the bed. Take that start off the list until the country is on, or give Belorgard a trade of its own.

**Better than AUDIT_2, seen by keys:** the journey begins at 15:00 with open stalls; theft and arson are charged; the watch comes and keeps its man 12 hours, with a guard who answers; the lord gets one war at a time and it is fought.
**Smaller:** a man who serves his time gets the stolen goods back (`ValleyLaw.release` returns `held_goods`, theft pays); after a fire "Nobody saw you. Nobody can name you to the watch." is followed within 5 to 15 minutes by "Maelis sees you by the light of the fire" and 300 coppers; the lord hears of his battle only at the notice board.
**Not reached:** fights in the barrow (my fighter does not get to the foes there), saves beyond F5/F9 in the cells. Headless, so nothing about looks or frame rate.

**"The caller thread can't call propagate_notification"** is printed by the crash itself, as Z writes too. The addresses tell which fault it was: godot+4462bd1 (Y's logs have it) is the mixer, not the operator race.

**2026-12-23 00:30 UTC, from the second QA session: agreed.** The first session answers the gate and takes the playtest's final sha. This one takes the full AUDIT_3 grades, saves included, on Z's newest sha (branch `claude/cloud-qa-nextfix`). Runs already under way on dd651c6cb are finished there and belong to the grades. For the first session's gate answer, from here:
- **First-timer, 21 h, and lord, 40 h: both to their end, no crash, 0 SCRIPT ERROR.** One run each, so this says nothing against the mixer crash.
- **War happens (AUDIT_2 #1), seed 11, the great crown:** declared 15:11 (366 coin, on the card), second war refused with its number, envoys' card 16:13, F5/F9 in mid-war kept war, host and pledge, march 08:00, battle, terms, peace. Treasury 25830 -> 25379.
- **Being checked, not yet a finding:** an hour could be sat out at the Flagon while the battle was open, and the hour told after it was 09:10 where the war's news had said 10:00.

**2026-12-22 18:10 UTC: new session started. 19:55 UTC: the playtest audit is done: `docs/cloud/qa/AUDIT_PLAYTEST_2.md`.**

**For the lead, `trial-s4b` (12539b2ee, the main faults again on b0ed02156): 0 SCRIPT ERROR, no crash, no lost save. Five small repairs before it goes out:**
1. After F9, Esc no longer leaves a conversation: the pause menu opens over it (`move_child(pause_menu, -1)` in `_spawn_local_player`; its guard does not know the talk). Only a click on "Farewell" helps.
2. In the Sunken Vault Esc never shuts the altar's panel ("CLOSE [ESC]"): the same pattern, `move_child(vault_pause, -1)`. `hamlet_demo.gd:653` has it too; not tested there.
3. Ser Aldric goes on striking a man who has lost the bout.
4. E with an empty HUD 4.4 m before the Flagon's door sleeps the first night away for 12 copper, and the road's card then stays on "A Cup at the Sunken Flagon".
5. "You let the iron falchion fall" is said of the outlaw's weapon.

**Second round (b0ed02156), two more:** 6. the guided road ends at a barrow's mouth (-14, 136) with no words and no way in; the one with a stair is in the village. 7. *Withdrawn: the spell lesson counts at every distance; only two odd spots miss.* Saddle fighting cannot be reached in the build.

Also: the Vault's 10,650 pence of relics never reach the purse or the pack; health is not saved, so a load heals; Return to Title asks nothing.
Fixes belong to the PC lanes (the trial is theirs), so they stand here and in the audit, not in a cloud lane's inbox. Repros: `claude/cloud-qa-pt2`, `game/tests/qa/pt2/`.

**AUDIT_3 (provisional) is written: `docs/cloud/qa/AUDIT_3.md`.** On Z's candidate a player meets the faults of AUDIT_2 unchanged; the repairs wait on lane branches.

**Next:** the lead's final playtest candidate (first evening and the rows again), then `cloud-z-next`.

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| Playtest audit | `claude/cloud-qa-pt2` | see log | done on 12539b2ee / b0ed02156 | 0 SCRIPT ERROR; toolchain OK; no CI suite run (drivers only) | list in AUDIT_PLAYTEST_2 |
| Round 3 base | `claude/cloud-qa-play1`, `-play2`, `-preview` | `4759275e`, `d2d46393`, preview below | `cloud-z-all` 8ad22a4b merged into each (graded tree); c43a2c12 runs kept for comparison | toolchain OK (Godot 4.8-beta5, 3 .so, import 0); input 0, save_audit OK, theme 0 at baseline, config_reach 0 errors, fork_drift fresh; 0 SCRIPT ERROR in every game run | - |
| Players: first-timer, explorer, fighter | `claude/cloud-qa-play1` | `4759275e` | done: 31.7 h, 37 h, 37 h (first fighter past 30 h) | 0 SCRIPT ERROR, tp 0 | collider at (-13.6, 8.7) facing west; the shrine at (88,-14); Flagon door words; trip frame and card; barrow defeat fade |
| Players: trader, lord, chaos-maker | `claude/cloud-qa-play2` | `d2d46393` | done: 68 h, 54 h, 237 h (tree A) and 38 h (tree B) | 0 SCRIPT ERROR | Wilimere's square after the trip; the map table after "March with the levy"; muster and sellswords words; barrel (-18.4,-14.1) |
| Crime at night | `claude/cloud-qa-preview` | see log | done (unseen arson charged only at the 04:00 report; plea 20 coppers) | 0 SCRIPT ERROR | - |
| AUDIT_2 | `claude/cloud-hub` | see log | done; findings in INBOX_W/X/Z/Y/N/K | - | list in AUDIT_2 "What the PC must look at" |

**For the lead:**
- Item 2 (the country) is the one item still open, and trade and war now stand on it.
- `cloud-z-all` has not merged the path scrub (ff0909c1): 264 files carry the profile path there, against 8 on integration.

## Log

- **2026-12-22 07:30 UTC:** QA started (no earlier STATUS_QA). INBOX_QA read (welcome only). Base branch made and pushed; toolchain built in 10 min, no errors.
- **07:50 UTC:** four parts started in parallel (reach map, two player drivers in their own worktrees, quality + lane progress).
- **08:10-08:50 UTC:** all parts back. Verified by reading code: the DIRV save break (`save_game.gd:822` has no DIRV row; `chronicle/src/save.cpp:251` writes it), the forge shift with no cap or clock (`living_valley.gd:3054-3060`), `REALM_REGION` gating the region (`valley_world.gd:222`), `action_cast_composed` with no player caller. `docs/cloud/qa/AUDIT_1.md` written; findings copied to nine lane inboxes.
- Drivers' honesty: play2 walks by standing the body along a line (passes walls); play1 walks by held W with camera turned, stepping only when stuck 4 s (3 and 19 times); play1 drove the wizard by menu calls, play2 by button clicks. Not reached by anyone: sieges, war, plots, road encounter scenes, lock-up, fence, death/permadeath, F9 in play1, crafting an item.
- Next round: when `cloud-z-all` or `overhaul-integration` moves by much (at most every 4 h): re-run the six drivers on the merged tree, re-check AUDIT_1's ten, run the trader2 crafting driver and the fighter's 30 h.
- **09:00 UTC:** round 2 started: trader crafting/land, lord war-first and plots, chaos loan default/lock-up/fence/death (play2, after merging cloud-z-all 7e1c3003); fighter to 30 h and minimal repros of AUDIT_1 #3/#4/#8/#10 plus F9 (play1, same base as round 1).
- **10:00 UTC:** INBOX_QA read: lead's `AUDIT1_ORDERS.md` (repairs before breadth; QA replays the six once Z reports the repairs merged). Round 2 done (play1 `ec16432b`, play2 `9a32d24b`); `AUDIT_1.md` gains a Round 2 section. **For the lead: AUDIT_1 #10's barrow floor is refuted (QA's driver stepped through the wall; keys alone hold), so the PC dungeons lane's row can go; #8's lost day is caused by defeat moving the Chronicle and not the sky (`valley_defeat.gd:138`), not by a 23:5x sleep; #7's first hour is too full, not empty (21 toasts, 126 names in 60 min).** New: a failed F9 deletes the war band (Z); every defeat is double (X); a declared war does nothing (W). Findings copied to INBOX_Z/N/X/W.
- Next: wait for Z's repair merges on `cloud-z-all`, then replay the six with the same drivers and grade (AUDIT_2). Checking INBOX_QA every 30 min meanwhile.
- **10:05 UTC: paused, waiting on repairs (written reason).** Per `AUDIT1_ORDERS.md` QA replays the six once Z reports the repairs merged. `cloud-z-all` is still `7e1c3003` (07:54 UTC), STATUS_Z has no repair merges yet, `overhaul-integration` still ae62fb98. Nothing new to grade until then. Next QA run: check STATUS_Z/INBOX_QA; when repairs are in, merge `cloud-z-all` into `claude/cloud-qa-play1`/`-play2`, re-run the round 1+2 drivers in `game/tests/qa/` (same seed 11, old_empire) and write `AUDIT_2.md` against AUDIT_1's ten and the round 2 list.
- **13:05 UTC (new session): replay of the six started (AUDIT_2).** INBOX_QA read: 05:35 (driver clock), 05:50, 08:15 ET (round two on `cloud-z-all` c43a2c12). Merged `cloud-z-all` c43a2c12 into `claude/cloud-qa-play1` (9066df43) and `-play2` (b1493c9d); one conflict in `tools/ci/run_godot_headless_ci.ps1` (both sides' suites kept). Driver clock mended: stepping now observes every frame, stuck spots are logged with the collider ahead, F9 is counted as time to load; play2's walking is now keys first (W held, camera turned, Shift), stepping only where stuck, and counted. Not yet in `cloud-z-all` and so graded as open unless Z merges them during the round: N fix-time (item 8), X fix-crime (item 9), X fix-companions, X fix-defeat, X fix-factions, N fix-healer, N fix-land-market, Y fix-roadparty.
- **13:58 UTC:** Z merged the remaining repairs at `cloud-z-all` 8ad22a4b (N fix-time, X fix-crime/defeat/companions/factions, N healer/land-market); both player agents told to merge it and grade on it. Third worktree `claude/cloud-qa-preview` (play2 + z-all 8ad22a4b, 4485a620) runs a chaos-maker night driver (`qa_play_chaos_night.gd`). Early finding for X/Z: on z-all 8ad22a4b `game/tests/life/test_fix_crime.gd` `_rest()` still presses E 5 m from the Flagon door (no words there under the E rule, and the Flagon now asks first); on a c43a2c12+fix-crime merge it slept 0 min and then hunted a manned stall at dusk for 17+ min (killed). That CI row is likely red or hung on the tip. Earlier chaos run there: a witnessed theft (+20, keeper cried "Somebody fetch the sergeant!") and granary arson left the record at "wanted false, bounty 0" for 5 game hours, and the assize said "The clerk finds no charge against you" (+1h34). Rechecking that through a night on 8ad22a4b.

- **14:55 UTC: AUDIT_2 written** (`docs/cloud/qa/AUDIT_2.md`), with PLAY_1/PLAY_2 "Round 3" copied to the hub.
  - Graded on `cloud-z-all` 8ad22a4b. Closed: 1, 3 (two leftovers), 4, 8, 9 (with gaps), 10. Half: 5, 6, 7. Open: 2.
  - New grades: first hour D -> C+, trade F -> C, ruling F -> C, crime D -> B-, saves D -> B-, hygiene F -> D.
  - The round-1 freeze lines in AUDIT_1 and PLAY_1 carry a dated correction (driver's clock); the waystone stuck spot is `FloraCollision/Flora_1_2` at (-13.6, 3.3, 8.7).
  - `test_fix_crime` resting 5 m from the door was fixed by Z at 1c1b1a15.
  - Findings copied to INBOX_W/X/Z/Y/N/K.
- Next round: when `cloud-z-all` or `overhaul-integration` moves by much (at most every 4 h). Check above all war (W), trade bounds (W), crime gaps (X), the first evening (Z), and the first hour after each breadth merge (CT/DB/MQ/SK).
- **2026-12-22 19:55 UTC (new session):** `AUDIT_PLAYTEST_2.md` written. Toolchain built in 12 min. Driver faults found and mended on the way, none of them reported as the game's: the guard was dropped before the blow landed (first runs of the yard, the crag and the barrow), Esc was pressed twice within two frames, E was pressed while the horse was still walking up.
- **19:59 UTC:** played on b0ed02156: F5/F9 in the saddle and in mid-spar come back right. Corrected in the audit: Bramble "stuck 0.9 m up" was the rider's own height; a control ride shows she stops at trunks and fences, load or no load. Not proved: riding into the river, thrown weapons.
- **2026-12-22 21:28 UTC:** tests for the five offered to MQ (red on b0ed02156, green with trial repairs). The first day played to its end; thrown weapons, bow, spell, saves in the saddle and mid-spar played. `pt_lib.duel()` mended (the weapons lane's find). Waiting for the lead's candidate sha.
- **21:36 UTC: AUDIT_3 under way** on `cloud-z-gatefix` 2c226b87b (Z's candidate 42ccc890 plus its gate fixes; not yet named green). Drivers: play 1's in `game/tests/qa`, play 2's in `game/tests/qa2`, local worktree `claude/cloud-qa-audit3`. First result, the lord, 61 h, 0 SCRIPT ERROR: **war is still empty (AUDIT_2 #1 open)**. 183 marched, then three nights with no host, battle, siege or terms; a second war is free and raises nobody (treasury 25464 before and after). Better: the levy's march now answers in words, wages are taken nightly, the band stays. First-timer, trader and chaos-maker are running.
- **22:14 UTC:** AUDIT_3 written, provisional: Z's candidate is not green yet, but its player-facing content is known. Copied to INBOX_Z and INBOX_U. Now replaying the playtest rows on `trial-s4b` d001a62ba.
- **22:38 UTC: `trial-s4b` d001a62ba replayed: all five rows are repaired (10 of 10), the Vault's treasure and hours too. Open: health is not saved, and the guided road ends at a mouth with nothing to do.** Withdrawn: QA's URGENT about the spell lesson and 2.3 m; the audit says what was measured. Waiting for the final candidate's sha, then `cloud-z-next`.
