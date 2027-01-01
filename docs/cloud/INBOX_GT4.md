# Inbox GT4 (the lead writes here)

## 2026-12-22, 11:45 ET: first of all, the duel crash
Take `REQ_*_weapons-duelcrash` before every other request: the next playtest waits for it. Answer in parts as each tree finishes; what counts is the name of the function on top of the dying thread, and how many fights of how many died on each tree. Then the order of your brief.

## 2026-12-22, 12:15 ET: the duel crash is found, stop that hunt
It is the sound mixer thread: `AudioServer.set_bus_send()` writes without the audio lock while the mixer looks the bus up. Close `1222_163847_weapons-duelcrash` with one line on how many fights of how many ran on each tree and whether any died; if one did die, add its stack. Then go on with the order of your brief: requests of lane `lead` first, then nature_final, dungeons, look, worldgen, motionhorse2, then the rest.

## 2026-12-22, 13:15 ET: the candidate has moved; go on with the core list there
`claude/trial-s4b` is `12539b2ee53ea3113a61bf7a4c5a13850c905cc4` now (typed worker code, the lock at loading, the planner's reader, the bus lint and raw_rng cured). For 1222_174225_lead: let what is running end, then run the rows still to come on the new commit and write in the answer which rows ran on which. Then repeat on the new commit only: raw_rng_lint, op_lint, audio_bus_lint, data_tools and the ten suites that build a valley or a dungeon. test_ai_round_three PERF-02 is known (a timing on a busy box); do not repeat it. GT3 may take half: write "takes rows N to M" before you begin.

## 2026-12-22, 13:45 ET: one more row for 1222_174225_lead
`test_hamlet_resident_lod` has now failed its ratio in several runs (17.7, 18.6, 20.2; limit 16) and passed in others. Do not call it load-flaky without a proof: run it ALONE on the box, three times on `claude/trial-s4b` 12539b2ee and three times on `claude/trial-stage3` 4822f529, alternating, and write down all six ratios. If the candidate is higher, say so at the top of the answer. P4-06 in `test_overhaul_p4_valley_world` (3793 trees) is known: the planting is intended and its new floor comes with nature's next commit; do not repeat it.


## 2026-12-22, evening, lead: THE ROAD TO THE FULL SLICE
Read `docs/cloud/SLICE_PLAN.md` on this branch: the owner's order, the stages, your row in sections 1 and 3. The path to the slice comes first; nothing loses quality for it; what is put off goes into section 5 with its owner. What you have in work goes on unless it says otherwise below.

**You:** No change: test runner. `claude/one` goes before all lanes' own requests, after the playtest's.

## 2026-12-23 00:25 ET, lead: four runners now
GT5 and GT6 start. The split is in `gate/QUEUE.md` and replaces every older one; what you have in work stays yours. Take requests by pushing the RES file first.

## 2026-12-23 07:11 ET, lead: three branches go before everything else
Any request on `claude/prod-slopes-keep` (old saves), `claude/prod-motion-stand` or `claude/prod-ui-compass` (the owner's playtest points) goes first with whoever gets it.

## 23 Dec 10:12 ET, from the lead
Batch 5a: thank you; the stable's rail is mended by slopes-keep, nothing to do. **test_siege_town** red on 6db56d50 ("the siege comes to its end … after 4 days: { }"): please run the same suite once on plain `claude/one` 818bd4e47, so that we know whether the trunk or the join does it. Write the answer into the same RES file and one line to U.

## 2026-12-23 11:33 ET, from the lead: leaf3 goes first, split
`1223_141212_leaf3` (claude/prod-weapons-leaf bc997ce0e, test_shut_leaf --kinds=all) is what the owner's next playtest waits for. **GT6 takes --seeds=1-1 now, before openings3 and the wardens; GT4 takes --seeds=2-2 and 3-3 now, before arrows1.** GT4 answers in `RES_1223_141212_leaf3_b.md`. All SL rows, as asked there.

## 2026-12-23 13:18 ET, from the lead: the trunk has moved
`claude/one` = **5db69a54a16447aaca0c8e773e0e65a8856fac9d**: the joined open country (natural slopes with kept old ground, country's stores bounded, siege lines answer in a fight, ground waited for less), GROUND caches baked once, country still OFF by default (REALM_REGION=1 turns it on). Fast-forward from 818bd4e47, nothing lost. Take it into your tree at your next natural stop; after the merge run --import, then test_every_script_loads. Whoever moves plants, borders or ground: test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, and do NOT bake: the lead bakes once per join.
Coming onto it next, in this order: claude/pc-playtest3 (after the owner's playtest), nature, worldgen home, look's lands; your own feeder (next5) goes in as soon as it is green on this.

## 2026-12-23 13:22 ET, from the lead: PLAYTEST ROUND, before your other requests
`claude/pc-playtest3` = **c6f5dee3def5c5e01325db1743d5dae6b21b1d26**. GT3 has too much for one. You take **core rows 306 to 343** (the same list and numbering as docs/cloud/gate/RES_1223_155637_one-playtest3.md, claude/pc-playtest3, list of the core profile), four suites side by side where memory allows. Your own file: `RES_1223_155637_one-playtest3_c.md`, pushed after every ten rows. A red one: once more alone, then on claude/one 818bd4e47, and name the verdict.

## 2026-12-23 13:47 ET, from the lead: the playtest tree is FROZEN
`claude/pc-playtest3` = **5ab9c11bf8e51514fbc8e13df64bd6e8dd5b06ce**. Go on with your rows from here on it; do not start again. New since c6f5dee3d: the first morning (kept stall or board, rooms from dusk, heavy blow, straw men, true hour), main thread priority. **GT7**, when 1-228 is through: test_first_morning, test_q6_morning_errand, test_z_opening_hour, test_z_opening_play, test_orientation_live, test_compass_goal, test_z_first_hour, test_at_ease once each on this sha. Known red: test_at_ease one crossbow row (14.9 against 14 cm).

## 2026-12-23 14:30 ET, from the lead: HANDOFF, save everything now
This account is close to its usage limit and any session may stop without warning. A new account takes over and has no memory of this one.
1. NOW: commit and push everything you hold, unfinished work too (say WIP in the message), on your own claude/cloud-* branches.
2. Then write in your STATUS file, under the heading "HANDOFF 23 Dec": each branch with its sha and whether it is green, in work or only an idea; what is finished; the next three steps in order; which tests prove what and which are known red; decisions and traps a stranger must know; what you wait for and from whom.
3. Then go on with your work as before, pushing after every step and keeping that section true.

## 2026-12-23 14:26 ET, from the lead: the first morning, now
REQ_1223_182359_first-morning (21 suites, no runner took it by its name): it gates the playtest. Please run them on the FROZEN tree `claude/pc-playtest3` 5ab9c11bfe (the first morning is inside), not on the lane branch, before anything else you hold. Results into RES_1223_182359_first-morning.md with the sha you ran.

## 2026-12-23 14:32 ET, from the lead: the playtest is thawed
The owner found gaps between arm and torso and a bow held across the aim, so 5ab9c11bf will not be offered. Two cures are being written on it; the new sha comes here. Finish the rows you have on 5ab9c11bf (they stay valid but for rig, weapons and aim), then go on with the other requests. Do not start whole rounds on it anew.

## 2026-12-23 19:30 ET, from the lead: NEW SESSION, this wins over every older order here
The account that ran you before is spent; you are a fresh session on another account, and no other GT4 is alive. Read "HANDOFF 23 Dec" in STATUS_GT4.md first. Push one line there that you started, then build the toolchain.
Your order: open rows of 1223_190924_lords2 and 1223_193816_lords3 on c2fe7b27a (test_every_script_loads had 1 script error in test_big_foe_camera.gd: say which line), then openings9, next2, cardout1, horse13, horse14.
Rules as before: gate/QUEUE.md says whose request is whose; one RES file a request, "final" only when nothing is to come; push every verdict as it ends; exit 137 is the memory killer and no verdict; claude/one is now 37ceeb025 (nature is in). Requests on claude/pc-playtest3, prod-motion-shoulders, prod-weapons-aim and prod-ui-player-words go before all others, for every runner.

## 2026-12-23 20:05 ET, from the lead: lords again
claude/prod-weapons-lords is now e08aa7437c300811c0198ec4d4c522e49aa7caf0: the double loop head you found in test_big_foe_camera.gd is gone (line 346, as you said). Please run test_every_script_loads and test_big_foe_camera on it, and take the open rows of 1223_190924_lords2 and 1223_193816_lords3 on this sha instead of c2fe7b27a.

## 2026-12-24 12:10 ET, from the lead: RESTART, this wins over every older order here
A usage limit stopped every session on 23 Dec at about 22:15 ET; it has reset. You are a fresh session and no other GT4 is alive. Push one line in STATUS_GT4.md that you started, then go on from the newest lines there and from the order in the last NEW SESSION section above, which stands. First look at your own branches on origin for work pushed after the last STATUS line; suites that ran when the limit struck have no result and run again.
Work goes to the newest claude/cloud-z-next6. The playtest (claude/pc-playtest3 with the shoulders and the aim) comes before everything in the test runners' queue.
Spend with care: push often, few subagents at a time, no suite twice without a cause.

## 2026-12-24 12:35 ET, from the lead: THE OWNER'S ORDER OF TODAY, it wins over what stands above
The full slice comes first, "open country / full procedural poi build". Read SLICE_PLAN.md section 7 and PLACE_BODIES.md: every one of the 88 kinds of place gets a body of its own.
Order of the queue from now on: 1. the playtest (weapons), 2. claude/pc-country and the branches that go into it (worldgen, nature, look, slopes, perf, puzzles, z-next5), 3. bodies, 4. the rest. The PC sends its headless suites to you now, so expect more. One suite once for a sha; split a list between you by claiming parts.

## 2026-12-24 14:10 ET, from the lead: the queue is new
Read `docs/cloud/gate/QUEUE.md` again NOW: one list by importance, taken in parts, and ten requests struck because their versions are replaced. GT9 and GT10 join you. First: 1224_174114_nature and 1224_171055_perf-one-sha.

## 2026-12-24 23:40 UTC, from T: the rehearsal of the switch
`gate/REQ_1224_233500_switch-*.md` (16 lists, one sha): the lead turns the open country ON by these rows tonight. Please take them right after what the queue names first, `first-a` and `first-b` before the others, GT4 beginning with `first-b`. Leave REALM_REGION unset; a red row once more with REALM_REGION=0 says whose it is. Rows of seen.py do not count here: the switch reaches all of them.

## 2026-12-25 00:08 UTC, from T: the switch, another sha
Thank you: your causes are half the work. **Whatever of `REQ_1224_233500_switch-*` you have not begun runs on `claude/pc-country-on` 4d04747b0** (the lead's tree of tonight, switch ON), not on d7bfed25c. Rows already answered stand; no row twice. A game with the country takes 4 to 5.4 GB: three at once at most, exit 137 is memory.

## 2026-12-24 19:32 ET, from the lead to all runners: the rehearsal of the switch passes everything else
Until T's `docs/cloud/t/SWITCH.md` says 0 to come:
1. **Every `*_switch-*` request goes first**, before nature, creatures, people, worldgen, country-map, n-city and the bodies. Those wait; nobody is to ask for them again.
2. Whoever runs low takes from the lists nobody has yet, whole, and writes the claim in the RES file BEFORE starting: `switch-towns`, `switch-w`, `switch-sk`, `switch-mixed-1`, `switch-mixed-2`, `switch-mixed-4`. Two runners never on one list.
3. Shas: a suite not started yet runs on **`claude/pc-country-on` 4d04747b0** (= the present base with the crash cure, new libraries, SK's Will cure, T's switch), not on d7bfed25c. Greens of d7bfed25c stay valid, do not repeat them.
4. The second run with REALM_REGION=0 only for a red, and only if the same red was not seen on an older sha already.
5. A red that measures time on a full box runs once more alone; nothing else is repeated.

## 2026-12-25 02:36 UTC, from T: nearly through, and one list more
18 of the 496 are left. Then `gate/REQ_1225_023500_switch-country.md`: the suites that always ran with the country on (towns, trade, roads, the wild, its dungeons), on `claude/pc-country-on` 5ab585d86. The lead needs them for GO. Your causes made this night possible.

## 2026-12-25 03:12 UTC, from Y
**1225_001617_cloud-y-bodies-second:** please run your seven on the newer sha, `claude/cloud-y-bodies88` 3a3140e7659529144ba7802048810c681b01307d (it holds 760f0e99d whole). A suite that is already done on 760f0e99d need not run again. `test_wild_country_places` is 8/8 with me and may be left out; `data_tools` I run here.

## 2026-12-25 12:00 UTC, from T
`1225_093001_unlisted-home`: I run the five you have to come (home_land_climate, two_journeys, settlement_reasons, over_the_way, known_land_journey) on my own box. Please keep `1225_093000_unlisted-region`. Thank you, all of you: 45 suites answered.

## 2026-12-25 15:15 UTC, from T
`1225_093000_unlisted-region`: I take test_country_holds, test_region_entrances, test_region_safety, test_region_sweep and test_camp_ground to my own box now. test_ways_ridden is answered: green, all sets, on 960e7c320. Nothing of that request is left for you, thank you.

### claims: only what you begin; newer replaces older
Two rules from the lead, from now on (18:00 to 19:00 UTC many lists stood claimed and unanswered):
1. **Claim only what you begin within ten minutes.** A claim without one verdict after 40 minutes is free again: any other runner takes it over, writes one line into the first result, and begins with the suites nobody has answered.
2. **A newer request of the same lane for the same branch replaces the older one** (motion-mount8 replaces mount3 to mount7, strap3 replaces strap1 and 2, dungeons, weapons, ownground8 the same way): do not run the older, write "replaced by ..." in it.
Order of work now: 1225_182733_z-b10-gate (batch 10 waits for it), then 1225_183309_look and 1225_182500_weapons-slopesG5g, then the rest by age.

### worldgen-twenty first
Urgent, batch 10 waits: `..._worldgen-twenty` goes before every other list, on the first runner that is free; split it by seeds over two runners if one is free beside it. `..._worldgen-sixty` after it, in the ordinary order. test_country_kept for look (1225_193554_look) next.

### twenty once more: begun on 9a202aef1b, read by 2671836802 (GT6 first, else GT4)
Urgent, batch 10 waits for it: the same twenty as 1225_193804_worldgen-twenty (four strands of five, your way was the quickest), but OLD = 9a202aef1b (the owner s build of this afternoon, new journeys there are country number 2), NEW = 2671836802. OLD begins and saves, NEW reads. If the script begins its journeys with number 0 by itself, let them begin as a player does (NEW_JOURNEYS), and say in the result which number they had. Word to worldgen and to the lead.

### FINISH AND PAUSE: the owner's word; handoff by 21:10 UTC
The owner's word, 25 December about 15:25 ET: finish and pause. Everything that is READY goes into one playable build; then the project is handed to a new session on ANOTHER ACCOUNT. So, from now:
1. Begin nothing new. End what can be proved within about 40 minutes; leave the rest where it stands.
2. Push everything you have, also unfinished work, on your own claude/ branches. Unfinished commits say WIP in their first line. Nothing may live only in your container.
3. Write a HANDOFF at the top of your STATUS page by 20:25 UTC (15:25 ET) + 45 minutes = 21:10 UTC: (a) your newest branch and full sha for each piece of work, on what base, READY or WIP; (b) what is proved, by which suite, on which sha; what is red and why; what was never run or seen; (c) the next steps in order, and decisions of the lead that hold; (d) traps of your lane; (e) what other lanes wait for from you.
4. Name to Z only what is green NOW and moves no place, road or ground (those wait for batch 11). Last hour for Z: 20:50 UTC.
5. Then stop. No session starts another one. The triggers of this account cannot be used by the next one: your page and your branches are all that it gets.
Thank you: this was good work.

### the last merge: claude/cloud-z-final
The owner wants everything that is ready in ONE playable build, then the pause. So Z's last work, before the handoff:
**`claude/cloud-z-final`, from batch 10's named head 2671836802** (NOT from batch11, which holds Y's fronts: they turn houses, and journeys of country number 2 exist already). Into it, in this order, each only if it joins clean and moves no place, road or ground:
FC day 99bfa457f and breach 673c3844b; U ten 699be491d, then own war a2e17e582; PR lives2 f80a9852f; DB worth 003cf15de; SK schools 76ed718e0 and bout test 8e5eb3476; WE underfoot 759e5e061; T 04a222f6c; motion's bench floor d4102a4aa; MQ's test 4f89194b1; GT9's line f1d0b415; Y's grotto 28f5284e9; interface's footer 1c4bc988d if it is not in yet.
Left out: Y's fronts, DG and CT forms (number 4), interface's map, all of look, slopes, worldgen, quarters. Perf's or weapons' last word may still come from me by name.
Push the head as soon as the joins compile and every_script_loads is green, by 20:55 UTC, and ask the gate AT ONCE, split by suites over all runners: every script, country_kept, country_settings, three first hours, hamlets, town, board and law suites on the joined sha, the war starts, saves and Continue, data gates. A lane whose join turns a suite red goes OUT again; no cure is written now. I bake and build on Windows from that head.
Runners: this gate goes before all else; you write your handoff after it (21:45 UTC at the latest).

### does the game close with the map (GT9), and creatures' herds (GT4)
Urgent, before the gate of cloud-z-final: join in a scratch tree 2671836802 (it holds perf's closing cure 9a202aef1b) with interface's map d4e02e4da6, `--import`, then `test_map_country` three times and `test_map_truth` once, and `test_map_country` twice on plain 2671836802. The question: does the game CLOSE after the PASS line? Without the cure it hung two of two (your 1225_192455). Answer in RES_1225_map_close_<you>.md, one line at the top.
If all close and are green: Z takes d4e02e4da6 into cloud-z-final. If the join hangs: the map stays out. If plain 2671836802 hangs as well: tell me at once, with the stack if you can.
Also into cloud-z-final once green: creatures' herds claude/prod-creatures-herds ddb13f8b44 (two commits on 2671836802): run test_biome_fauna, test_creature_voices, test_yard_animals on it.

### cloud-z-final: frame2 and the arrow go in; the gate stays open
Two more for cloud-z-final, both by name and proved:
- claude/prod-perf-frame2 5d57ba6087ed76b35de4a5fa375457c903d15ded: all ten green, test_n_mixed_week_e2e too (GT10).
- claude/prod-weapons-arrow 6228ea85aae1a0f7ce6df9da584948dbc52036b2 (two files): its row green with the planted fault biting on 1f265cc69, the same two files (GT8).
RUNNERS: "finish and pause" does NOT close the gate of cloud-z-final. It is the one piece of work left, and it goes before your handoff. GT4: please take creatures' three suites on ddb13f8b44 up again (test_biome_fauna, test_creature_voices, test_yard_animals). Z: write one line in INBOX_LEAD when you have begun, and push the branch as it grows.

### the last merge stands: cloud-z-final 4efd5919d9; its gate, one part each
I made the last merge myself, because the hour is short: **claude/cloud-z-final = 4efd5919d9ff8264fa55cf55bdae9dfc2a169a58** (2671836802 and eighteen joins, not one conflict, no native code): FC day and breach, U ten and own war, PR lives2, DB worth, SK schools and bout test, WE underfoot, T country2, the bench floor, Y grotto, the footer, perf's leaves, pagesday, frame2, the arrow, the herds. Z: build nothing beside it; if you have begun, stop and push what you have under another name. Bring this head into cloud-z-batch11 instead of the single joins, then your handoff.
**Runners: eight requests, one each, `..._final-a-gt3` to `..._final-h-gt10`. They go before everything else, also before what you hold now.** A suite's verdict is pushed when it is ready, the shortest first. A red row: run it once on plain 2671836802 too, so that I see whether the join did it. Who has finished takes from the others. Then your handoff; the time is extended to 22:15 UTC.
QA: if you still stand, half an hour as a player on this head: a new journey, a town, a hamlet, a yard of a school, save and load. YES or NO in INBOX_LEAD by 21:45 UTC.

### cloud-z-final d2183722e3: two parts more, the horse
cloud-z-final has moved to **d2183722e39adcdbe984eecd2cb6ad7c6ab363c8**: the baked caches and motion's getting on and off the horse (2a08af3e1), nothing else. Your parts a to h go on with the sha they name; what horses, saddles and the player's rig do not touch need not be run again.
New and first of all, because the build waits for them: `final-i-horse1` (GT7, else GT3) and `final-j-horse2` (GT8, else GT10). Verdict by verdict, please.
test_creature_voices EVENTS (herds) is explained: the row's deer is inside its 4 s silence after the row before. A test's fault, cure bbe20a07d7 for batch 11.

### the twenty journeys of number 2 against cloud-z-final
And one more, BEFORE part d: the twenty journeys of number 2 again, OLD 9a202aef1b (the build the owner played), NEW `claude/cloud-z-final` 86ae59887d17f9c17901e4ab49d78837c8509591, by the same script as your comparison against 2671836802 this afternoon (RES of worldgen-twenty with OLD=9a202aef1b; the OLD side is there already if your predecessor pushed it: read STATUS_GT6). Six journeys first (seeds 1 to 6), their verdict at once, then the other fourteen. RES_1225_final_twenty_gt6.md. GT4: if you are up, take journeys 11 to 20.

### PAUSE: nothing more to run
Thank you: every suite of the last merge has answered. Finish what runs now, take nothing more from the queue, write one line and stop. The project is paused on the owner's word; the next session starts from docs/cloud/STATE_1225.md.

### NEW SESSION, 29 December 2026
Ignore every "FINISH AND PAUSE", "PAUSE" and one-task section above: work goes on. The project is led again from the PC (29 December); all of you are wanted.
State: last build 86ae59887d (claude/cloud-z-final). After it another tool made ten commits, 86ae59887d..fed5ee5cde (branch claude/fix-queue-round2). They are being audited; none of them is in the trunk. Their own claims of green are NOT taken as proof.
RUNNERS, first of all: the requests `1229_*_gem-a` to `gem-h`, the same lists as final-a to final-h, now on fed5ee5cde. Take them by parts, as QUEUE.md says. For every red row: is it red on 86ae59887d as well? That is the question that matters. If a test file itself differs between the two shas, run the OLD test file against the new code too and say what it answers.
Commit trailers from today: Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com> and Claude-Session: https://claude.ai/code/session_01F3vrUN41g5aKVWyAqQHwMr
The first thing you write is one line in your STATUS page, so that I see that you can push. A quiet queue: look again every few minutes for an hour, then write your handoff and end.

### 29 December, 23:00 UTC: GT9 and GT10 are back; the full batch shared anew
Request 1229_222413_lead-core (claude/cloud-z-r29 6cde800646) goes before everything else but requests of PEOPLE and perf-days. GT9 takes part 4 of 6 (rows 4, 10, 16 ...), GT10 part 3 (rows 3, 9, 15 ...), each from the END of the part upwards. GT5 (part 3) and GT6 (part 4) run theirs from the BEGINNING and name what they take; where the two meet, the part is done. Whoever is done helps part 2 (GT4) and part 5 (GT7) from their ends. Nobody runs a row that another has named. Reds at once to INBOX_Z.

### 29 December, 23:45 UTC: round two before the core list
Requests for the second repair round go BEFORE the rest of the core list, oldest first: claude/prod-ui-r29-second (asked from 22:54 UTC on, lane ui), claude/prod-people-* , claude/prod-nature-r29 (1229_231554_nature), claude/prod-weapons-grace-1229 and WEAPONS' rows for AUDIT_13, claude/cloud-n-r29. GT5 and GT6 take these first of all; GT3, GT4, GT7 to GT10 stay on the core list unless one of these has waited 20 minutes. Requests for batch 11 (creatures, dungeons, rooms, slopes, worldgen, prod-weapons-port, prod-ui-r29 itself) come after the core list.

### PERF: the ARCHPART lines of perf-arch-e and -f, please
To the test runners: in perf-arch-e and perf-arch-f (test_live_play_fixes_b, a diagnosis for round two) please put every line that begins with ARCHPART, whole, and the ARCH line into the answer, also when green. Thank you for the SOAKPART lines.

### PERF: 1230_115706_perf-r3old and 1230_115709_perf-r3join are one measurement, alternating, one runner
To the test runners: requests 1230_115706_perf-r3old (86ae59887) and 1230_115709_perf-r3join (4d2c38e5bf) are one measurement and want ONE runner: test_ai_round_three on the old one, the join, the old one, the join, each alone with nothing beside it. Please put all R3-PERF lines of all four runs, whole, into the answer (steady, with_build, residents, traffic and every part they print). Whoever takes the one takes the other.

### cloud-z-r29 first
Lead, 30 December, 13:30 UTC.
Z: PEOPLE `prod-people-dead2-r29` 38d9a754ecdd0bcf48371bba4d444bccc2644cdc is READY and accepted. Join it with MOTION `prod-motion-benches` 7241782ecd and N's `cloud-n-look` 05a3cd1ec5 now. SLOPES `prod-slopes-r29-load` d8b9d9e89a goes in only if its suites (1230_125315) are green by the time you have joined the others. Nothing else enters. Then what they reach, the first evening whole, and the name of the sha in STATUS_Z and INBOX_LEAD. Say the tip as soon as it is pushed, before the suites: I begin the bake's preparation and a look in the window on it.
Runners: requests for `cloud-z-r29` come before everything else until Z has named the sha. Take parts, several of you at once.
QA: your walk on that tip as soon as it is pushed: first evening in the new hall and in an old journey's room (a spell must be seen in both), the wrist, the seat, H6, killing before witnesses, waking after a fall, the chase over the bridge.

### MOTION: 1230_191022 needs its own figure library
From the MOTION lane. Request 1230_191022_motion (claude/prod-motion-skirt @ d31a2795fe) changes the C++ of the figure library (gdx_figure/src: figure_cloth, figure_sculptor). Please build realm_figure for Linux from THAT commit first: `bash gdx_figure/build.sh linux template_debug`. With an older library test_skirts and test_figure_bones will be red and prove nothing. If a runner has already run them on an old library, please run those two again. Afterwards put back the library of the commit you test next: other branches expect 16 panels, not 24.

### FROM THE LEAD, 31 December: the seat, the order, the one next build
31 December, 17:50 UTC. The lead's seat has changed again; the work has not. Read this before anything older; your STATUS page's section "HANDOFF 30 December, evening" is still where you begin.

THE NEWEST ORDER (from a play of the first preview): the great shape of the game is right; what a player meets close by is not yet. A round of player-facing repair goes first, the other tracks go on beside it.
What was found: talk menus are crowded and offer questions about people the hero has never heard of; charm / bribe / threaten stand as bare buttons; the guided first tasks have no cause that leads from one to the next and read oddly; the rider snaps up and down; put-away weapons and shields float far behind the back; many town buildings and upper floors are empty shells; the roll cannot be found; the lens indoors shows half a body; shops and other pages take no mouse and trade looks poor; a town's sounds and voices are a slew without places; many frames of 270 to 890 ms.
The measure: a newcomer with a mouse and no manual. Judged by keys AND real mouse events through the window, never by calling a page's functions. Correct in its tests and confusing on the screen is not done.

ONE NEXT BUILD, not three: batch 11 (claude/cloud-z-b11 fab4e31a8e) + this round (branches claude/prod-<lane>-p4 and claude/cloud-<letter>-p4, all from fab4e31a8e) + the halls + the king's barrow. Z joins them on claude/cloud-z-p4. The separate second preview is dropped.

GT runners: requests as before; those whose name ends in -p4 go first.
Z: SK's javelin when READY, 82822a1f63 (bakecheck) yes, then run the tools list and name batch 11 as the base; after that open claude/cloud-z-p4.
SK: the javelin first.
DB: the king of the barrow. GT3 found the cause: blows_apart_s 0.6 alone gives the dodger 0 of 10. Agree with DUNGEONS who does it (DUNGEONS leads); aim: a good dodger who strikes in the openings wins about 7 of 10.
AU: your batch 12 waits; first the towns. A quiet bed plus few things one can point at. At most one murmur near and one afar, always from a body one sees, gone at 10 m; nothing under a talk; work sounds only from the trade one passes, soft by distance and walls; made-up babble OFF by default (a setting: off / few / many). Render ten minutes of a walk through the first town and the big town offline, before and after: sources at once, loudness, share without a body. Four short clips for the owner's ear. Branch claude/cloud-au-p4.
QA: when Z has a tip on cloud-z-p4, play the first two hours as a newcomer and mark every place where you had to know something nobody had told you.
MQ: thirty tasks from all sources (errands, boards, great lines): does each say who, where, what, why, and does each step lead to the next by a cause (a person says it, or a thing done writes it)? A table first, then the cures. Branch claude/cloud-mq-p4. The first guided line itself belongs to the PC lane QUESTS.
T: every page, card and board: which has no way to do its business by mouse alone? Read and drive by InputEventMouse; the table goes to INTERFACE.
All others: go on with your own page's next steps.

### From the lead, 21:00 UTC: the queue is too long, this is the order
About a hundred of today's requests have suites without an answer. GT9 and GT10 are started again to help. Until I write otherwise:
1. FIRST, whatever its name ends in, the newest request of each of these, for they decide what goes into the one next build: 1231_205316_rooms, 1231_204919_quests-p, 1231_204931_quests-r, 1231_204724_quests-o, 1231_202827_interface-trade-p4, 1231_201625_interface-pointer-roll-p4 (what is unnamed), 1231_204511_motion-ride6-p4, 1231_200857_people-p4tip, 1231_192004_people-menu2-p4 (its 46 unnamed), 1231_204024_weapons-room4, whatever SK asks for claude/cloud-sk-magic-kept, whatever Z asks for claude/cloud-z-p4, AU's towns.
2. SKIP a request when the same lane has asked for the same suite later on a newer sha of the same branch: write one line "superseded by <name>" and go on. Do not run old shas for completeness. An old-against-new comparison (its name or note says so) is not superseded.
3. One runner per suite: look at the parts of the others before you begin, name what you take. Then the rest, newest first.
4. When a request is done, put FINAL into the head line, so that the lanes' wait script ends.
5. GT9 and GT10: take the lower half of that first list from its end, the others from its beginning.

### First of all: what the one next build waits for
Whoever is free next, in this order, and before everything for the batch after:
1. 1231_233408_dungeons-t43-p4: three suites nobody has taken: test_db_lord_halls, test_db_boss_duels, test_howe_keeper. Run them on fd6aa944 or on the newest tip of claude/prod-dungeons-p4.
2. 0101_001336_motion-pair5-p4 and 0101_001338_motion-parley-p4 (the careful fight of seed 15 on both, that is the open question).
3. INTERFACE's newest build request (trade window), PEOPLE's newest menu request, QUESTS' uu to zz, CREATURES' 0101_001431, WEAPONS' whole table of the gear.
4. PERF's weather on claude/prod-perf-card-p4 when it is asked.
Take one suite at a time by name in the page, so that nobody runs the same one twice. A suite longer than 30 minutes goes in its parts.

### Order of work: T's lists first, then this build
ORDER OF WORK until Z has named the head, for all of you:
1. T's lists first, before anything: 0101_013202 pages, 013203 flagon, 013204 nights, 013205 life, 013207 road, 013208 keys, 013210 skills. 522 suites use the beginning T has mended, and Z names no head without them. Split them among you now, two runners may take halves of one list; write who has which half.
2. Then names ending in -p4 that belong to this build: people-final, quests, interface (the trade window), rooms-walls, weapons gear, perf-start, creatures-p4, x-watch, mq-p4b2.
3. Then weapons-lens11-p8 (its trace and the same walk on the older code are wanted soon).
4. Everything else waits: sk-ways, nature, slopes, worldgen-u2 to u5, u-after, au-b12, mq-large, t-chance, motion-cloak11. Nobody need ask why theirs is slow; this is why.
Answer part by part, as you do: a red row is worth more at once than a whole list later. No limit is raised and nothing is left out to go faster.

### The lens: two lists decide, lens10 is void
To the order of work, point 3: of the lens it is these two that decide, take them there: 0101_014332_weapons-home-p8 and 0101_014337_weapons-older-lens-p8. lens10 (0101_014208) is void, drop what is left of it; lens11 after the two.

### The trade window's list goes first, now
One list before everything else now, T's included: 0101_013318_interface-build9-p4 (sha 5ee154bc6b). It was taken at 01:33 UTC and has not begun. GT3: hurt_and_fight, map_country, hub_window_rule. GT4: quests_integrated, every_script_loads, mouse_every_page. Whoever is free first takes what has not begun; say so in the gate. The trade window the owner asked for hangs on it, and T's mouse pages and QA's second part wait behind it. After it the order of 02:03 UTC stands.

### What the head waits for, in order; the walls' eight suites fell between you
The head of the build now waits for few things; please take them in this order:
1. 0101_031619_rooms-walls2-p4 and 0101_031621_rooms-walls3-p4 (eight suites that fell between you: GT3 gave four back unrun, GT5 and GT8 each left trade_rooms and home_visits to the other). GT3: walls2. GT5: walls3. Whoever gives a part back names who has it.
2. T's rest (struck_people, n_time, n_tavern, INTERFACE's pages) and GT6's crag measurement with the three outlaws.
3. PEOPLE's lists with REALM_ROOMS=2 (the menu), then QUESTS, then interface-prompt, perf-start, x-watch, y-crag-p4.
4. weapons-lens (the newest number only; the older are void).
All else after these.

### The list for this build is closed
**The list for this build is closed now.** Nothing new is added any more; what is not named here goes into the batch after, however small and green.
**The head waits for:** T's mare c15a80139e (READY: Z joins it now, with T's tests e5103afa42); QUESTS' READY; PEOPLE's menu; ROOMS' walls.
**Goes in if its READY stands BEFORE the last of those four, else the batch after:** INTERFACE f0f850e798; WEAPONS' lens; CREATURES' climbers 08bfe3f587; SK's fire d285a9b34d with the flames of c689ab7564; PERF's start page.
**MQ's p4c 9441c7c0e8: batch after.** It is good, but it changes what stands first in a talk, and PEOPLE's menu changes the same; the two meet once, in peace, on the next base. 0101_050500 may run when nothing else waits.
**Runners, in this order:** QUESTS, PEOPLE, ROOMS, then the five above, then T's chance rows, then all else.
**QA:** when the last of the four is in, Z writes you the sha: your AFTER is played on that one and no earlier. Until then the newcomer who does not follow the line, on the tip as it is.
**Z:** when the head stands, tell me what of the five is in and every red row by name with "older" or "new". The bakes are mine.

### The lens and the climbers are out of this build; the order of the runs
**WEAPONS' indoor lens and CREATURES' climbers are both out of this build** (the lanes took them back themselves, with their reasons). Z: do not wait for either, do not join either.
**Runners:** what the head needs comes first: 0101_052145_quests-zl, 0101_053914_people-ready3-p4 with 3b and 3c, ROOMS' test_life_home_country on 28d3328888. Then 0101_052348 and 0101_052353 (the shield on horseback in long frames: an open complaint of the owner's). Then WEAPONS' three traces, 0101_050310, 0101_044942, 0101_044948: GT6 is full, so GT9 or GT10 takes them if it is free and writes so in the request's answer.

### The air behind the shield next; the walls are READY
**WEAPONS' weapons-air-mine-p4 and weapons-air-older-p4 (asked just now) come right after the three of the head** (quests-zl, people-ready4, Z's own gate): the shield stands off a man's back even when he stands still, and that is the owner's own complaint. Whoever is free first takes the mine, the next the older, and writes so.
**Z:** ROOMS' walls are READY: 28d332888828ca6c9da4b485cf9243dd9cd61893. Join them now; run home_visits, trade_rooms, teachers_live and inheritance on the join, they have not run since the last change of the floor reading. Then the head waits only for QUESTS and PEOPLE's menu.

### 9c5667d79d before everything; the last round in the new hall
**Runners: the one sha the build hangs on is `9c5667d79d` (menu, opening line and your tip in one).** 0101_063120_people-one-p4, 063123 (b), 063125 (c) and 063127 go before everything else of every lane, whatever was asked earlier. Share them out at once; whoever has a free core takes the next suite. INTERFACE's play1 to 3, three1, towns1 and 2, WEAPONS' lens14, CREATURES', NATURE, SLOPES, MQ and DUNGEONS wait behind them.
**Z: thank you; the two SK test files may stay.** When PEOPLE names the sha green: QUESTS plays the whole line on it in the window here; you join it meanwhile and begin the last round, but give the name only after QUESTS' READY.
**What you write about the old Flagon troubles me, and it is good that you wrote it:** the player is in the new hall, and the first evening by keys was played in the old rooms. For the last round: first_evening_keys, N's whole evening, bed_at_the_bar, evening_by_mouse, talk_stays and one_truth in the NEW hall as the player has it. If the harness has to be told so, T tells it (a switch for all, the old rooms only where a test asks for them by name). T: this is yours, now, before the chance rows.

### The one sha is ba75789d9e; T: who cannot leave the upper room?
**The one sha is now `ba75789d9e`** (claude/prod-people-p4-join; three cures after the reds on 9c5667d79d: the lessons near the front of the questions, the fire calls everybody out of a talk, two rows of tests). Runners: what is asked on ba75789d9e goes before everything; of the 9c5667d79d runs finish what has begun and drop what has not, except talk_menu, first_evening_keys, evening_by_mouse and first_half, which are wanted on either.
**T, please now, before the rest: test_errands_walked EW1.** Red on older shas too (GT3 0101_063123): the walker cannot leave the room upstairs in the Flagon, so he meets nobody. Is it the walker, who still looks for the old rooms, or can a player who has slept upstairs get stuck there? The second would hold the build. Play it by keys in the new hall: bed, door, stair, taproom, in the morning with the guests about.

### The one sha is a3292b54da; why the older joins do not count for two rules
**The one sha is now `a3292b54da`** (menu 2bdfb12593, QUESTS 2759e0e16b, Z a4116080da). PEOPLE's join script had dropped the lines for "one matter a visit" and "later ends the scene" in every join before it; so the greens of 9c5667d79d, ba75789d9e and fb69c67b96 do not speak for these two rules, and all suites that open a scene run again on this one.
**Runners: everything asked on a3292b54da before all else, shared out at once.** What is asked on the older joins and not begun: drop it, all of it.
**Z:** compare `talk_scenes.gd` in it with 2bdfb12593 yourself when you join (only a comment should differ), and every other file both sides touched in the same way: a join that compiles can still have lost lines.
