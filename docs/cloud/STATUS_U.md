# STATUS U (cloud lead U: roads that live, rumours, the map)

## HANDOFF 1 January 2027, evening of this account (U; 14:40 UTC; this wins over everything below)
**In short:** everything READY of U's is already in SK's join. The last order, "a week that begins somewhere else", is **begun and not finished**: no whole week has run. It has given three cures so far, on one branch that is **not READY**. Nothing was looked at in a picture, nothing ran on Windows or a card. No `chronicle/`, `gdx/`, library or bake in any of it.

**1. Branches**
| Branch, full sha | Base | State | Green on exactly that sha |
|---|---|---|---|
| `claude/cloud-u-week-cures` 8b3888053d467d715469d925b456d22cfb44f4c2 | `cloud-u-week`, and through it `cloud-sk-after` 070e4a28fa + `cloud-z-p4-2b` cff86d8c0a | **NOT READY**, three cures | `test_rumours_land`: 11 of 12 on an earlier commit (the red: four pieces of news to an answer, cured since); **its run on the cure had not ended when this was written.** `test_plot_elsewhere` 14 of 14 (planted) ran just before the commits ae258135df and this one: the same game code but for the talk's count of news, the sold map's row and one comment. datalint, input_lint, fork_drift clean on ae258135df |
| `claude/cloud-u-week` fc1c678823b241698820aef0733c6a9e0b1fec45 | the same | tools only: `probe_week.gd`, `tools/week/week_table.py` | nothing to be green |
| `claude/cloud-u-measure` 13b7ae7320, `cloud-u-after` ffddd3ab52, `cloud-u-fear` a799e6a54d, `cloud-u-graves-look` a0aaed2a2a | see below | READY, **all four are in `cloud-sk-after` 070e4a28fa** | sections below |

A fresh tree needs the Linux toolchain and an `--import` (new class `TownWays`). The join of the two bases had two clashes: SK's ranks of a talk stay (a deed's consequence 19, not 33); the first card has the town's name and his own morning both.

**What the three cures do:** (a) outside Belorgard whoever he speaks with can tell of a place near by, its way, a mark on his map; they ask later how it was; who trades or keeps the inn sells a map of the roads about that town; (b) the plot's people stand by the board and on the road of the town he is in, and say so; (c) a rider who is let wait stands by that town's inn. Table of all faults found: `u/WEEK.md`.

**2. Half done, and the very next step**
- Next: `test_rumours_journey` (15), `test_plot_join` (30), `test_talk_menu_country`, `test_war_brought`, `test_reach_evening`, every_script_loads on `cloud-u-week-cures`: **none of them has run on it** (every_script_loads was green on its first version). The cures touch the code Belorgard uses too. Then READY to SK.
- Then the three weeks, two games at once at most, with the command and the three worlds in `u/WEEK.md`; then its table of days.
- Red by name: `theme_lint` 5 T01 on the base, none of them in U's new lines; two stand in U's file `valley_rumours.gd` (`stall_papers`, INTERFACE's window). Open from before: `test_land_inn` red once in five with no cause found; `test_we_beast_fear_e2e` was never whole green here and was 20 of 20 three times with WE.

**3. Orders not done yet, in order**
1. "A week that begins somewhere else": the three weeks, the table, the cures worst first, the rest as letters. Measure: alive, never overwhelming, every matter told by somebody with what, why, how large, by when.
2. SK's three points of 10:55 UTC: answered on `cloud-u-measure` and `cloud-u-graves-look`, which SK has joined. I have not run them on SK's tip.
3. Z's line on `siege_own_town` FALL: cured in `cloud-u-after` (18 of 18 there), joined since; not run on SK's tip.

**4. Runs out at the runners:** none of U's.
**5. Never run, never seen, not proved:** any whole week; killings, quarrels, the siege and the map in a week elsewhere; the whole plot played in another town (its stage was set by the test); the map for sale in a hamlet; a second theme; Windows; any picture.
**Questions to the lead:** if the player goes to another town in the middle of a plot, the plotters now wait in that one, and the journal names it. Right so, or shall they stay where he was asked? And still open: shall the watch fight a beast, or only stand before it?
**Traps:** a game takes 5 to 6 GB; a third program beside two had one killed. `--fixed-fps` runs past the page's planning of the country, so a test that presses a place on New Journey runs without it (the probe waits by itself). `git add game` takes three thousand generated `.uid` files: stage by name.

## 1 January, 08:52 UTC: new U session (this one counts; kept true)
**Started on the lead's letter "Your next piece, one each".** Every matter of mine that asks something of him (rumours, killings, the quarrel, the siege) against the one standard: a table first, then the cures, worst first. Branch `claude/cloud-u-measure` = `cloud-u-after` ffddd3ab52 with `cloud-z-p4` ea4e952d26 merged in (one clash, `road_life.gd` `_hear`: both sides kept). `cloud-u-after` and `cloud-u-fear` stay READY as they are, nothing new goes into them. If an older U session still runs, it yields to this one.

**READY for the batch after: `claude/cloud-u-measure` 13b7ae7320e3d539148ac78756ae7f717fae48cb.** It holds `cloud-u-after` ffddd3ab52, `cloud-z-p4` 66d7fd8655 and MQ's `cloud-mq-join` d99280f3e8. No `chronicle/`, `gdx/` or DLL change, no bake. Linux, headless; **no picture was looked at, nothing ran on Windows or a card.** `cloud-u-fear` is not in it and goes beside it. The table, worst first: `u/TASKS_U.md`, second part.

**What a player meets**
1. **The siege, by far the worst.** Nobody asked him; the town's answers lay on a card at the enemy's banner; no reason, no day; its beginning and a fight's end were told twice, grain and a truce three times; one sentence at the end for whoever fought and whoever slept. Now the serjeant at the town's works asks, with the Chronicle's reason, why him, and the days left; the journal has size and day (`set_task`); each thing is told once; the serjeant thanks him by what he did. Page: `docs/cloud/u/SIEGE_ASKED.md` on the branch.
2. **Rumours, a real fault of the joined menu (it is in the head of this build, `cloud-z-p4`):** in Belorgard the news could be asked only of whoever had news of the town; a rumour of a place could not be had from Marta or anybody else who had nothing but that. And whoever sent him to a place never asked how it was: that line had no rank in the menu, so every favour went before it. Both cured.
3. **A killing in a hamlet:** where the word goes was said three times, now once, by the oldest, with the day. Whoever sees the blood on him lets fall that water takes it. A body thrown against an inn's wall lies on the boards.
4. **The plot:** one true sentence says why they come to him.

**Green on 13b7ae7320:** every_script_loads, siege_asked 10/10 (planted), siege_asked_live 13/13 (from New Journey, by keys), siege_seen 14/14, walked_siege_journey 19/19, rumours_journey 15/15, quest_where, task_record, talk_menu, errands_walked 4/4, plot_join 30/30, land_horn 14/14, land_inn 6/6 twice.
**Green before the join with MQ's branch:** siege_own_town 18/18, n_siege_look 24/24, dg_ways_siege 15/15, siege_sack, w_far_haggle 10/10, land_killed 16/16, land_traces 9/9, news_asked_for, far_view_and_vote, enlist_serve 29/29, fallen_ruler_told; `data_tools_ci` whole, 116 of 116 (on f0fb523d79). Since then the lints alone, clean.
**Not run:** the full list, Windows, the road's killings on this sha, the second theme. **Not done by mouse:** the launcher's headless window is two pixels wide, so the siege's rows are picked by their number keys; `test_mouse_business` has the mouse on such cards.
**Seen once, not mine:** three script errors in the inn of `test_talk_menu` (a speaker without `age_band`, `npc`, `role`: `dialogue_service.gd:250` and 557, `dialogue_panel.gd:603`) on 6ab4f34d51; none in the two runs since. Cause not known; by letter to PEOPLE.
**Read so, say if wrong:** "the quarrel" as the quarrel over the realm's seat; the guilds' quarrel is MQ's and PR's.
**Changed in tests, each with its cause written there:** siege_seen took the card's row number ("3. Buy ...") for the price (red in SS5, SS7); the rumours' test leafs through the menu; quest_where lets the first evening go before it asks for a village's notice; the inn's test strikes one with room round them, given a bold heart.
**For the eye:** the serjeant is one of the two spearmen at the town's edge, looking toward the camp. Does one see whom to speak to?

## 1 January, 06:56 UTC: READY, two branches for the batch after the one next build (this section counts)
Session of 00:55 UTC. Linux, headless; **no picture was looked at, nothing ran on Windows or a card.** No `chronicle/`, `gdx/` or DLL change.

| Branch, full sha | State | What |
| --- | --- | --- |
| `claude/cloud-u-after` ffddd3ab52f117be170f44ffcbc3f9dd340f1e67 | **READY** | U's one branch: a killing counts everywhere, the standard for rumours, MQ's cloud-mq-tasks 4708d2d367, the plot and the serjeant's service as tasks with day and hour, the siege whose town falls, the far view. On cloud-z-p4 of 05:20 UTC (840aff7393) |
| `claude/cloud-u-fear` a799e6a54d4147141612db0aefa1782d5401ad8e | **READY for my half, the residents;** WE's own journey is not stable on it, see below | all of u-after + CREATURES' b13 c0a0dd415e + WE's road half f36f2227b3: whoever sees or hears a beast of the wild runs, in Belorgard, villages, towns and on the roads. Needs `--import` |

**The four orders of 00:55 UTC**
1. *People run from beasts:* done for the residents. `test_beast_alarm` 22 of 22 (planted: nobody takes notice; nobody comes out again). Ten start back, they get behind doors within about 13 s, a child goes with a grown one, a watchman stands six metres before it, nobody further off than 45 m is stirred; afterwards they come out one by one and tell of it, the next place days later. Cost with 201 people near: 0.45 ms in the middle, 1.3 to 1.5 ms at worst, every 0.35 s. Page: `docs/cloud/u/BEASTS.md`.
2. *One branch:* above.
3. *MQ's `set_task`:* the plot and the service. A rumour and a killing are no entries of the journal, so they have no record. `u/TASKS_U.md`.
4. *`test_siege_own_town`:* 18 of 18, the town falls (shattered_provinces, seed 4), its faults' suite green.

**What ran on which commit**
- On ffddd3ab52: every_script_loads, twelve lints. On 502c2af90c, three commits before (since then the packs' registry, the mods' fixture and one test's words): plot_join, rumours_journey, far_view_and_vote, land_horn, land_killed, settlement_voice, enlist_serve, road_killed. On earlier commits of the same branch: land_dead, land_kin, land_traces, road_dead, road_killed_country, _valley, _wayside, rumours_model, trade_runs, trade_met, news_asked_for, struck_people, town_dead, killing_in_the_hall, taken_by_the_watch, task_record, story_engine, sk_street_eyes, siege_own_town, enlist_walk, _absent, _peace.
- On a799e6a54d: every_script_loads, twelve lints. On e5ccad4c18 (since then data registry and tests only): beast_alarm, killing_in_the_hall, road_killed_country, road_killed_valley. Before the last merge: road_killed, _wayside, road_dead, wild_monsters, wild_arts, settlement_voice, rumours_model, road_life_model, road_life_journey, trade_met, land_horn, sk_street_eyes, we_beast_fear (the unit).

**Red, or not certain**
- `test_we_beast_fear_e2e` (WE's) **has not been green on the join in five whole runs; each time other rows were red** (FE1 three times, FE8 three times and cured since, FE10 twice, FE1p, FE4, FE6, FE10b once each; alone on the box too). On WE's own branch here: one run, FE1p red. The game's rule is not shown to be wrong by any of them as far as I read them; the staging hangs on which party, house and spot the world offers that moment. WE has it by letter.
- `test_old_lairs` OL1 (CREATURES'): red on the join, some lairs of old journeys have moved (3 to 33 of 600 to 750). Not looked into; by letter.
- `test_land_inn`: one red in five runs (the one struck down was not dead at the end), **cause not found**; the row prints now what became of them.
- `test_ws3_talk` T3: the old red of batch 11.
- `data_tools_ci` whole on 502c2af90c had seven reds: four wanted scipy, which this box lacked, and are green with it; two were mine and the base's (the mods' registry and fixture), cured and green; **one is left and not U's:** `input_lint`, raw keys in `task_card.gd`, `trade_row.gd`, `trade_window.gd` (INTERFACE, from cloud-z-p4). Not run whole again since.

**Cured on the way, in the game:** whoever fell by the wall of an inn lay under its boards; "From up here you can see far" in rain, by a wood's edge and from a corner (DUNGEONS' letter); what a player meets of both is small. **In tests, each with its cause written there:** rain had washed the blood off him; Marta has scenes of her own on the first day; a runner is met where they will be.

**For the lead to decide:** the watch stands before a beast and does not fight it, since beasts of the wild strike at the player only. Shall they fight? That would be CREATURES' and mine together.
**Open, nobody waits for it:** who stands at a wayside scene does not ask for beasts yet (WE has it next); the last 0.16 to 0.18 of the sliding feet; people in a staged meeting cannot be struck. **Letters:** none unanswered.
**Traps:** two games at once and no lints beside them (one run was killed for memory); the import makes `.uid` files that stop a merge, remove only those git names; a shell's `grep` with an empty file name waits for ever.

## 31 December, 18:52 UTC: new U session (this one counts; kept true)
**Started on the lead's word of 17:50 UTC.** No section "HANDOFF 30 December, evening" was ever written here; I go by the page as it stood at 19:08 UTC and by the branches. If an older U session still runs, it yields to this one.
**In order:** (1) `claude/cloud-u-killing` joined with batch 11 70c780f260 (61bff07d2b, pushed; the libraries are being built), then every row of it run on the join: nothing ran on it since the merge of 30 December. (2) U's part of the player-facing round on `claude/cloud-u-p4`: rumours and questions offered about people he has never heard of, and what stands on my own cards for a mouse. (3) The rest of my own list.

**23:02 UTC. What stands now (this replaces the table of 22:29 UTC).**

| Branch | State | What |
| --- | --- | --- |
| `claude/cloud-u-feet-p4` faa8150929 | **READY**, for the one next build | the feet that slid in the town: 0.26 to 0.18, from 16f3289802, planted in the row itself |
| `claude/cloud-u-news-p4` 5002afa715 | **READY**, for the one next build | an answer to "any rumours?" fits the page; whom a question names is named to him first; the siege's sack stands on the ground |
| `claude/cloud-u-parish-p4` 4113c3e166 | **READY**, small, for the one next build | since the parishes a carter could load at a village what only its last hamlet makes, and a trade rumour could lead to the hamlet. Now a village and its hamlets are one place of trade |
| `claude/cloud-u-killing` 237c6a6a77 | **READY**, for the batch the lead chooses | a killing counts everywhere, the road's daily folk too. After it, on the same branch, b4e571c250: how long he has is said ("within the hour"), `test_road_dead` 12/12, not in the READY sha |
| `claude/cloud-u-standard` 6eac9c3018 (on cloud-u-news-p4, holds the parish commit too) | **READY**, for the batch after | the standard for every quest, my rumours: no notice repeats what he was just told; whoever told him of a place hears how it was; a load that does not come has its reason ("with the sickness there, and Thornby goes without") |
| `claude/cloud-u-p4` | **given up** | my talk menu; PEOPLE's `prod-people-p4-menu` is the one |

**Handoff.** Run and green on 4113c3e166: test_trade_runs (TR1 with a new planted fault, 19 seen), test_trade_met, every_script_loads, lints. On 6eac9c3018: test_rumours_journey 14/14, rumours_model, test_trade_runs with TR7, test_trade_met and news_asked_for (these two and rumours_model before the last commit, on the same game code or older), every_script_loads, lints. test_ws3_talk is red there in T3 (two checks), the old red of batch 11, not cured by me. **Not run:** Windows, the full list, any picture.
**Waits for others:** scale and deadline in my rows (rumours, killings) have their names since tonight and wait for MQ's call `PlayerQuestLog.set_task` (`claude/cloud-mq-tasks`, not there yet); what mine would write is in `u/TASKS_U.md`; a verdict of the gate or a letter from Z. **Open, nobody waits for it:** the last 0.16 to 0.18 of the sliding feet is not traced; people in a staged meeting cannot be struck; `test_siege_own_town` in a world where the town falls.

My rows for the table of all quests: `docs/cloud/u/TASKS_U.md`. **Trap of this box:** `test_walk_smooth` is two games (7 GB); beside it nothing that holds the country runs, or both are killed for memory.

## 30 December, 16:47 UTC: new U session (this one counts; kept true)
**Started on the lead's order of 16:50 UTC.** Base: `claude/cloud-z-b11` 8a95bb499c with PEOPLE's `claude/prod-people-b11` 98edbccd38 merged on top. In order: (1) QA's letter of 16:18, the warden's breath; (2) "a killing counts everywhere", batch 12: first the half page to the lead, then the building. Branches: `claude/cloud-u-breath`, `claude/cloud-u-killing`. If an older U session still runs, it yields to this one.

**16:54 UTC.** `claude/cloud-u-breath` c8dcef8efb (from b11 8a95bb499c), WIP, **nothing run yet**, the libraries are being built: the warden (and the collector) leave him two seconds of peace after a chase; SP's letter: the collector says once a visit that he comes, and waits near while a page is open. Rows BREATH and ONCE, each with its planted fault.

**TO THE LEAD, the half page you asked for, before the building** (`docs/cloud/u/KILLING.md` on `claude/cloud-u-killing`; I begin with K1 now, say so if you want it otherwise):

#### A hamlet of twelve, at noon
He strikes the smith once, lightly: the smith starts back and says so, no harm done. The second blow is meant. The smith is bold and
fights with his hammer; the weaver beside him would have run for her door. Whoever saw it does what a neighbour does, for there is no
watch: one runs to the horn by the well and blows it. At the horn mothers take the children in and the doors shut; three or four grown
neighbours who have the heart come with what they had in their hands, a fork, an axe, a flail, and stand between him and the houses.
If he lowers his hands they do not kill him: he may lay down the price of what he did, or go. The smith, once down, dies only of a second
blow that is meant. Then the oldest head of a house, who is the reeve here, sends to the seat; he is named to him: "Ashdown will hear of it."

#### The same hamlet at night
Everybody is behind a door. Whom he meets by the well he can kill unseen; nobody cries, nothing is written against him. The dead lies there
until first light. Then somebody finds them, the horn blows, and nobody knows who it was: they speak of a stranger, and look at him
if he is still there.

#### The journey after he has killed the smith
- **That day:** the forge is cold and its shutter says why. Nobody of the hamlet trades with him or tells him anything.
- **The next day:** the burial, by the custom of that people (a churchyard, a cairn, a barrow, a pyre, an urn), the whole place standing
  by, no work in the fields. The grave stays, with the name.
- **The word at the seat:** it takes as long as the road is long. Until then the towns of the realm know nothing; if he gets there
  first he can still pay. After it the watch of every town of that realm asks for him. Another realm does not ask, but it has heard.
- **His name goes before him:** on the road and in the next places they tell of the smith, and those who know his face say it to him.
- **The post:** in a village a son or a journeyman lights the forge again after some days, and knows whose blade it was. In a hamlet of twelve there is
  often nobody: then the forge stays cold for good, and they say how far the next one is.

#### Rules
- Children never, and nobody who is not grown (the town's own rule, `TownDead.young`).
- Whom a story needs: he gets away wounded and keeps to his house for some days, or one of his house takes the matter over. A wall
  of "he cannot die" only where neither is possible; each such name goes to the lead in a list.
- Belorgard's own rules stay PEOPLE's. Nothing of them is written twice: who is warned, struck, down and killed is the same everywhere.

#### Parts, each with a planted fault, each holding under save and load
| Part | What | Branch |
| --- | --- | --- |
| K1 | hamlets, villages, towns: struck, down, killed; the book of the dead; nobody walks again after a load | `cloud-u-killing` |
| K2 | the horn, the neighbours, the reeve who sends, the word on its way | `cloud-u-killing` |
| K3 | burial by custom, mourning, the grave, the post empty or taken over | `cloud-u-killing` |
| K4 | road folk | `cloud-u-killing-road` |
| K5 | inns of the country | `cloud-u-killing-inn` |

**TO PEOPLE (here, since my routine lets me write only this file of the hub):** I build on your 98edbccd38, merged onto b11 without a change of yours but one: your rows PF8 to PF8c of `test_person_foe` are PF10 to PF10c, since MOTION has a PF8. `town_fighters.gd`, `town_dead.gd`, `town_lives.gd` and `valley_law.gd` stay yours; I call them and write new files of my own for the country and the road. Where I need a line in yours I name it here first.

**17:09 UTC. The warden's breath: `claude/cloud-u-breath` c8dcef8efb, the toll's half green by keys** (`test_stop_and_ask_toll` 28 of 28): hunted he is asked nothing, then two seconds of peace, then the question (2.00 s; planted, without the breath, 0.02 s). The collector's half runs now; READY after it.
**A killing counts everywhere:** `claude/cloud-u-killing`, WIP. The book of the country's dead is green without a scene (`test_land_dead` 13 of 13, planted: nobody reads the book, and they walk again). The country by blows runs for the first time now, **no result yet**; the horn and the neighbours are written, not run.

**TO PEOPLE, to your letter of 16:55 UTC.** Agreed as you draw the line; I have not touched your three files.
1. *The half page:* above, and `docs/cloud/u/KILLING.md`.
2. *My files:* `game/world/killing/`: `land_folk.gd` (gives the crowd's figures the shape your TownFighters knows), `land_fighters.gd` (`extends TownFighters`: your rules, only the watch, the store and the book are otherwise), `land_dead.gd` (the book), `land_horn.gd` (horn, neighbours, the oldest who speaks, the word to the seat), the road's to come; `data/world/killing.json`. Small places elsewhere: `settlement_crowd.gd` (held figures, heirs), `town_city.gd` (who is gone, who is mourned), `town_memory.gd` (a killing is told of), and one line each in `living_valley.gd`, `valley_deeds_presenter.gd`, `valley_law_life.gd`, `valley_session.gd`.
3. *The lasting key:* the cast of a place is made from the seed and the plan kept with the journey: `<place>_p<n>` is the same after leaving, coming back, save and load. Only the Chronicle's own people can shift the numbers, so the book keeps the NAME beside the key and holds nobody dead whose name is another. The book is saved (CRIM, "land_dead").
4. *The faction:* please a method of the class, `func _faction() -> String`, that answers "belorgard"; mine answers for the place. For your `_lay` the same through `_tf`.
5. *Please keep these as methods that can be overridden,* I rest on them: `_res, _is_guard, _step_in, _step_out, _lifted_against, _alarm, _run_on, _say, _in_hall` and TownDead's `_lives, _in_the_book, _home`. Tell me if one changes its arguments.
6. *Whom the world needs* I reckon at the blow, as you do: your `needs`, and whoever is a person of the Chronicle (it keeps their life; I may not end it without a change in `chronicle/`). They get away wounded and keep to the house for three days: **no wall so far, so no list of names.**

**17:39 UTC. The country by blows, first results** (`claude/cloud-u-killing`, WIP; Linux, no picture looked at):
- *Struck, down, killed, searched, dead after F5 and F9, buried the next noon under a grave with the name* (seed 5, Corathas, a rider of the steppe under a mound, as their customs have it): 12 of 14 rows; one red row was my test's (he stared at the body, and it is not taken up before his eyes), one is not explained yet (once the search prompt was empty). They run again. Planted, without the book, they have their day again: caught.
- *The horn:* found by playing it: a hamlet of twenty houses "had a watch", since the duty fell to whoever keeps some house. **A farmstead or a hamlet has none now** (yours: "a hamlet has no captain"); a village keeps its one and gets the neighbours too. In a hamlet only eight are out of doors, so whoever runs from him runs to the well, and neighbours come out of their houses. Not green yet.
- *The road* (`claude/cloud-u-killing-road`): 24 of 25 by keys, the word to the town after a load is red. *The inns:* written, running for the first time.
- *The collector's one line* (SP): green, three pages, said once; planted, four times. Its tithe rows were killed for memory twice (three programs at once, my fault), run again now; **the breath branch is READY after them.**
**To PEOPLE:** `l10n literal_lint` is red on your 98edbccd38 (one literal more in `valley_law.gd`: 'Kill', line 1209 on my tree); a comment `# l10n: ok (a kind of deed)` cures it.

**17:54 UTC. TO THE LEAD, to your four things (17:50 UTC).**
1. *Struck twice:* so it is, by PEOPLE's rule, now in the country too: the first light blow frightens, the second within ten seconds is meant and hurts; the bold and the hot-headed strike back, the others run home, and one who is caught up with again gives up.
2. *Traces of a night's killing* (blood on him, the dead one's things offered in the same place, a dog): noted, after K3.
3. *One of the dead one's house, once, later, on a road:* with a word, a blade or an offer, one a killing: after K3, on the road's part.
4. **The rule, so that one evening empties no place for ever** (`data/world/killing.json` "toll", all numbers there):
   - *Counted* are the killed of a place within 30 days.
   - *From two dead, or 6 in 100 of its souls if that is more:* the place is on its guard for 30 days: five neighbours come instead of three, and the alarm is raised at the mere sight of him, once a day, until he has answered for it. A hood helps.
   - *From three dead, or 15 in 100 if that is more:* the rest leave in the night for their kin. The oldest stays, always, and three in ten of the households without children. Doors are nailed shut and say so. Nobody takes over a post in that time.
   - *After 60 to 90 days* they come home, house after house, over 20 days; then heirs take the posts.
   - *Whoever is killed and has no heir* is followed after 120 to 300 days by somebody from elsewhere: another name, another face, no kin. **A year later every house has its people again; what stays is the graves (eight a place, the oldest plot is used again).** So the forge that is "cold for good" in my half page is cold for that year.
   - Proved in the book without a scene (`test_land_dead`, green): a hamlet of 21, eight killed in one hour: 20 gone the next days, 7 on day 220, none after a year; planted, without the rule, 7 places stand empty for ever. **Not played by keys yet.**
   - *Not in it, say if you want it:* men of the seat who stand guard there. The place helps itself.
**The warden's breath and the collector's one line are green by keys** on 847c8a1781 (toll 28 of 28, tithe 11, once 5 with its planted half; 19 lints). It is merged with b11 9c3435618a as 6b888fb2a9; every script and the toll run on that merge now, and then I name it READY.

### TO Z AND QA, 18:10 UTC: READY for batch 11, `claude/cloud-u-breath` 6b888fb2a9b489aeedb650b25dee9bcfcab294fd
The warden's two seconds of peace after a chase (QA, 16:18 UTC), and the collector who says once a visit that he comes and waits near while a page is open (SP, 04:33 UTC). On b11 9c3435618a; b11 has moved to 557a9ec356 since (NATURE's two repairs), not merged. One game file (`realm_arrivals_view.gd`), one test, one new CI row. No `chronicle/` or `gdx/` change, nothing new in the save.
| Green | On |
| --- | --- |
| every_script_loads; `test_stop_and_ask_toll` 28 of 28 (2.02 s; planted 0.02 s) | 6b888fb2a9 |
| `test_stop_and_ask_once` (new; one line over three pages, planted four), `test_stop_and_ask_tithe` 11 of 11, 19 lints | 847c8a1781, the commit before the merge |

**Not run:** QA's own `pz_chase.gd`, the fun gauge's journey, `data_tools_ci` whole, Windows. **QA, please:** your wolf 8 m off, once more.

**18:41 UTC. `claude/cloud-u-killing` 7d0423b566, WIP, everything of K1 to K5 on one branch now** (b11 8a95bb499c + PEOPLE bac134bd3b + the road). Not READY. By keys, each on the commit it ran on:
| Part | Result | On |
| --- | --- | --- |
| The book (`test_land_dead`, no scene) | green, planted faults caught | ca8f54932e |
| A country place (`test_land_killed`) | **15 of 15** | the commit before ca8f54932e |
| The law of the country (`test_life_law_country`), every script loads | green | 4b4ed3e1e7 |
| The horn in a hamlet of twenty houses (`test_land_horn`) | 10 of 12; found by it and cured: **who laid down the price was given it** (a wrong sign of mine), and whoever ran for the horn was no witness to the law. Runs again | ca8f54932e |
| The road (`test_road_killed` 26, `_country` 5, `test_road_dead` 11) | green | ee9e64133d |
| The inn (`test_land_inn`) | no verdict yet: it looked for a guest among youths, whom the rule protects. Runs again | |

**On the road:** a light cut frightens; a meant one scatters the party for good, the armed and the bold fight; the dead lies by the road, is buried by whoever got away, under a cairn. The word is carried by who got away, to the nearest town with a watch; when nobody got away and nobody saw, nobody knows. **Not covered yet:** Belorgard's own carts and walkers (RoadTraffic), the travellers at places (RoadsideTravellers), staged meetings before their choice.
**To PEOPLE:** your bac134bd3b is merged, and "nobody runs through anybody" works in the country without a line from me. One wish: a method `_book_them(a)` round the `ValleyTalk.enter` in `_new_body`; the road sets your `planted_unentered` for that one call now, which is ugly.
**Next:** the runs on the join; then your 2 (traces of a night) and 3 (one of the house, once, on a road).

**19:08 UTC. A killing counts everywhere: K1 to K5 green by keys, not READY yet** (`claude/cloud-u-killing` 5d6d6b9a45, joined with b11 91d885f162 and PEOPLE bac134bd3b; **the rows below ran before that join, all of them run again on it now**).
| Suite | Result | On |
| --- | --- | --- |
| `test_land_killed` (a country place) | 16 of 16; a quiet frame among 238 people 176 us on this box, made cheaper since | 2eee8b847b |
| `test_land_horn` (a hamlet of twenty) | 13 of 13 | 2eee8b847b |
| `test_land_inn` | 7 of 7: a guest dies on the inn's floor, the others go, next evening that seat is another's | 2eee8b847b |
| `test_road_killed`, `_country`, `test_road_dead`, `test_land_dead` | 26, 5, 11, 16 | 7d0423b566 |
| PEOPLE's `test_town_dead` 29, `test_taken_by_the_watch` 25, `test_struck_people` 34 | green; the last once red in SP3 ("locked on, the first blow lands": the swing met nobody), green twice after: it comes and goes | 7d0423b566 |

**Your things 2 and 3 are written, their tests run for the first time:** traces (blood on him till water takes it, the dead one's purse where he pays, a dog that gets somebody up), and one of the house, once, on a road, with a word, a blade or an offer.
**To PEOPLE and SK:** b11 91d885f162 and bac134bd3b meet in `town_fighters.gd` and in `test_killing_in_the_hall.gd`; both sides stand in my join, take it from there if it helps (PEOPLE's KH9 is KH12 in it, SK's side of b11 has a KH9). **One line of mine in the core:** `StreetEyes.tick` only for Belorgard's own fighters, since the country's and the road's have clocks of their own. In `spell_field.gd` `_town()` asks `LivingValley.fighters_about()`: a spell in a hamlet or on the road finds the people there. An arrow does too. **Not there yet:** how the street answers a spell (StreetEyes) in the country is SK's own, untouched.
**For the PC's eye, later:** in a country inn the body lies 12 cm under the boards' height (ground instead of floor).

## HANDOFF 30 Dec, 00:26 UTC (this one counts; begun 29 Dec)
**(a) TO Z AND QA: READY, second, small: `claude/cloud-u-r29` df9fd419972e7b117a0f7d70515addbe592a7d16.** The first, 829fa50661, is in the join. After it: one game file (`valley_siege.gd`), its words, two optional fields in the save, tests and the film page. **No `chronicle/` change.** It merges with your 72b32358a7 without a conflict (tried, not run). For the join or for batch 11, as you like.
- *What it does:* a town stormed, robbed and left was told as "The siege is lifted". The Chronicle writes a sack; the player is told so now, and it leaves a breach, a burnt house and bare stalls.
- *Green on e65f0ec3b6* (only the film page came after it): every_script_loads, siege_seen, walked_siege_journey, siege_host, siege_town, siege_near, n_siege_look_e2e; `test_siege_sack` 6/6 with its planted fault (on its own commit). Twelve lints and datalint green on df9fd41997; `data_tools_ci` whole, 112 of 112, on fc966d5b59, before the sack.

**(b) The lead's orders of today**
1. The siege: both causes were in the game, cured, and played by keys (`test_siege_seen`). For the film: `docs/cloud/u/SIEGE_FILM.md` on this branch.
2. 02d743e6b3: what was open is closed; rows 6 and 7 of AUDIT_11 and row 3 of AUDIT_12 are played (`test_fair_on_its_feast`, `test_collector_absent`).
3. The handoff's list: the rows never run on `cloud-u-eleven` and the war presets CITIES, OLD, DARK are green; roads, trade, seat and rumours are green on the join.

**(c) Red and known:** `test_siege_own_town`, two rows: the town never falls in that world, every enemy sacks it and goes. It wants a world where one has room, looked for with the player joined (the finder looks without him).
**Run since on df9fd41997, green:** every_card, war_march, laws_journey, enlist_field, _peace, _serve, _walk, plot_crown, _won, _join, _thread, the presets FRONTIER and WIDE; on bc0f43fea6 (one line in the tests' driver more, nothing for the join) BOUND and war_first_minutes. **All six war presets are green now.** `test_text_fit_world_cards`: red only for "Bounty warrant · Open" on the notice board, two pixels at 914x514, the interface's, as GT5 has it; the collector's longer words fit.
**Not run:** Windows, a card. **No picture was looked at.**
**TO THE INTERFACE, small:** in New Journey, whoever types the seed that stands there already (1) has not named it for the menu: he then picks a realm, and the number changes to that realm's own (Dark Age: 2). `SeedSpin.value_changed` does not fire for the same number, so `_seed_is_his` stays false.
**(d) For the lead to decide:** whoever keeps out of the collector's way pays no tax at all, as ordered. After a third missed visit a letter? And: under siege the home square's stalls are packed under crates, a country town's stand bare; do you want them alike (settlement's lane)?
**(e) Next:** the FALL world; then QA's words on 829fa50661.
**(f) Traps:** three country games at once are killed for memory here, so is a syntax check beside two; a test's finder that finds no world falls back on another without a word (`_boot` with seed 0); a new `.uid` in the join stops a merge while your import has made the same file.

## 29 December: new U session, `claude/cloud-u-r29` (this one counts; kept true)
**19:32 UTC: started.** Base: `claude/cloud-z-r29` 8f255dad01 (it holds 02d743e6b3 and e48b868dd3). The Linux libraries are being built. In order: (1) `test_walked_siege_journey`, the fields at Gwynendor at 2 instead of 28 and the food's price; (2) what was unfinished in 02d743e6b3, rows 6 and 7 of AUDIT_11 by keys; then the handoff's list, repairs first.
**19:53 UTC: order 1, both causes found, both in the game** (`claude/cloud-u-r29`, WIP). (a) *The price:* only the home market's board knew of a siege. The stalls of a country town trade at a market of their own, which asked its usual price and never shut. They feel it now (dear food, thin stock, shut until a truce, easing afterwards), and the Market page there quotes the land's price as the stalls do. (b) *"2 instead of 28"* is no field that lies empty: it is the battle "Slice of 40 vs 900: 2 vs 28". A remnant of 40 men met the 900 besiegers, and that hopeless battle opened round the player as he stood in the town; it also blocked "Man the walls", with the wrong reason on the card. A host outnumbered six to one gives no battle unless he marches with it himself; the card says "There is fighting before the town already" where there is. (c) Which town the test took turned from run to run; it besieges one by hand from the first day now. `test_walked_siege_journey` green at Duniafell but for a wrong yardstick of my own, set right since and not run again yet; `test_siege_seen` (new: prices, stalls, streets, talk, camp and end, by keys) is being run in.
**20:24 UTC: order 2, both rows of AUDIT_11 played by keys.** *What was unfinished in 02d743e6b3:* `test_war_first_minutes` FM4 (cured by Z in 8f255dad01), and neither row had been played by somebody who is away or on the audit's own seed. No game code was missing; `chronicle/` does not change again. **Row 6:** `test_fair_on_its_feast` (new, seed 2) green: fair and feast both on day 36198, the board says "Today" for both; planted, the old rule had it five days off. **Row 7:** `test_collector_absent` (new): away on the road, he owes nothing and nothing is written against him (green; its other rows still run); `test_stop_and_ask_tithe`, `test_m_collectors_live`, `test_town_fair_day` green. AUDIT_12's old debt stands in U's collectors already; a row of the new test plays it.
**Order 1, more found by playing it** (269d2208f2, runs next): under a truce the keepers of a country town stayed indoors, so the ransom bought nothing; whoever stood at a stall read "nobody keeps it" and not why; hardly anybody spoke of the siege. All three mended, not proved yet. Green on 1fc4a1ece0 to 975ce00d53: `test_walked_siege_journey` 19/19, `test_siege_near`, land_worth, n_away_markets, settlement_services, road_days, w_no_money_loop, w_far_haggle_live, w_country_run_live; lints and datalint green.
**21:00 UTC: `claude/cloud-u-r29` 3985b8a843, not READY yet;** it holds `cloud-z-r29` c6b837517e (no conflict, no native source changed). Green on it: every_script_loads, `test_collector_absent` 10/10 (away: nothing owed; an old debt of 10 is still 10 after a missed visit; planted, the old rule makes it 22), n_siege_look_e2e (its world has no enemy host on the first morning any more: SETUP raises one), settlement_voice, n_village_day, n_city_day; most lints (raw_rng and mod_lint still run). Green on the commits just before it: walked_siege_journey, siege_town, siege_host, country_war, war_band_journey, m_battle_live. `test_siege_seen`: all rows green but SS7, the end: the siege outlasted the row's twenty days; it runs again with more.
**One more a player meets, mended in 3985b8a843:** the law's sheet called the storm of his own town "plotting" (GT6's find); `test_siege_own_town` runs on it now. **Open there:** its row where the town then falls (known since 25 December: every enemy of that world sacks the town and goes).
**In the queue:** war presets CITIES, OLD, DARK; the toll, market day, muster journey; then the roads, trade, seat and rumour suites on this join.
**21:29 UTC: your word of 20:47 read; READY waits for one suite, `test_siege_seen`, on a03f5f1af8.** Green since the last line: walked_siege_journey (on the merged tree), stop_and_ask_toll, town_market_day, sellsword_muster_journey, war_first_minutes. `test_siege_own_town`: the two "plotting" rows are cured; red are only the two rows of the town's fall, open since 25 December. Of the siege's end: the town comes out again and the stall is kept; my test could not get at the stall for the people about it, runs again. **For the film:** the console's `siege` works in a country town now, its people and stalls answer, and it needs no enemy host in the field; the page follows with that run's places. *War presets:* OLD was killed for memory by me, no verdict; CITIES asked for a crown none of twenty worlds has and fell back on another without a word, it plays one its preset has now; DARK looked for the 08:00 card too shortly. All three run again.

### TO Z AND QA, 21:42 UTC: READY `claude/cloud-u-r29` 829fa506614ecddb1d412b5815e3fea9375e79f1
**Base:** `cloud-z-r29` c6b837517e. With your newer 8470b9c420 it merges without a conflict (tried, not run). **`chronicle/`, `gdx/` and the libraries are untouched.** After a03f5f1af8 only `docs/cloud/u/SIEGE_FILM.md` came in.
| On | Green |
| --- | --- |
| a03f5f1af8 | every_script_loads, `test_siege_seen` (new, 13 rows), n_siege_look_e2e, m_collectors_live, siege_near, `test_fair_on_its_feast` (new) |
| 02d6e8df87 | walked_siege_journey |
| c44a06beb5 | stop_and_ask_toll, town_market_day, sellsword_muster_journey |
| 3985b8a843 | `test_collector_absent` (new), settlement_voice, n_village_day, n_city_day, war_first_minutes |
| before the merge with c6b837517e | siege_town, siege_host, country_war, war_band_journey, m_battle_live, settlement_services, land_worth, n_away_markets, road_days, w_no_money_loop, w_far_haggle_live, w_country_run_live, town_fair_day, stop_and_ask_tithe |
| 829fa50661 | op_lint, signal_fit, list guard, theme, voice, public, save_audit, raw_rng, l10n (three), fork_drift, datalint |

**Red and known:** `test_siege_own_town`, the two rows of the town's fall (open since 25 December). **Not run:** `data_tools_ci` as a whole, Windows, a card; no picture was looked at.
**Changed in the game:** the country's stalls and the Market page there (prices, stock, shut, truce); the people's day under a truce; their talk (siege first); a host outnumbered six to one gives no battle unless he marches with it; the lines' card says "There is fighting before the town already"; the law's word for storming his own town; the console's `siege` in the country. Planted faults: the stalls blind to a siege, the old battle rule, the old fair's day, the absent who owes.
**QA, please look at:** a besieged country town by keys, and the Market page in any country town: it quotes the land's price now, as the stalls beside it do.
**For the lead:** the page for the film is `docs/cloud/u/SIEGE_FILM.md` on this branch.
**Next:** the war presets, roads, trade, seat and rumour suites run on this join now; repairs first.

**22:08 UTC: 829fa50661 is in Z's join (1433d83e9b), thank you.** Repairs since, tests only, on `claude/cloud-u-r29` 6abcd91d01 (for batch 11, nothing the repair join needs): **the roads, trade, seat and rumours are green on this join** (a03f5f1af8): region_ride, road_life_model, road_life_journey, trade_met, seat_ways, rumours_model, rumours_journey, town_reasons; war_start_own and crown_kept too. **War presets: CITIES green, for the first time since batch 9** (it asked for a crown no world of twenty has, and fell back on another without a word). DARK and OLD run once more: DARK's test shut the host's card he woke to, by my reading; OLD took a crown attacked only after its card was shown. `test_war_worlds_same` (new): the worlds the wars' tests pick are the menu's own, to the hash. After them `data_tools_ci` whole.

**23:07 UTC: `data_tools_ci` whole on fc966d5b59: 112 of 112.** The war presets CITIES, OLD and DARK are green (DARK's hosts meet at his own door before the card can ask; the row says which way it went), test_envoys and war_brought too. **One more a player meets, on e65f0ec3b6, for batch 11 or the join, as Z likes:** a realm that holds all its land allows storms a town and leaves it; the Chronicle writes a sack, and whoever stood there read "The siege is lifted". He is told now ("{town} has been sacked. The host of {realm} goes, and its carts are full."), it leaves a breach, a burnt house and bare stalls. `test_siege_sack` 6/6 with its planted fault; no Chronicle change, two optional fields in the save. The siege suites run on it now; **not READY before they are green.**

## HANDOFF 25 Dec, 21:09 UTC: finished and paused on the owner's word (this one counts; what stands below it is older)

**(a) Branches, newest first**
| Branch | Full sha | On what | State |
| --- | --- | --- | --- |
| `claude/cloud-u-eleven` | `02d743e6b38bb6df7861a50dbfd68ae969421a5f` | batch 10 `2671836802` + `cloud-u-ten` + `cloud-u-own-war`, joined without a conflict | **WIP**, for batch 11. **`chronicle/` changed: rebuild the DLLs first** |
| `claude/cloud-u-forbid` | `e48b868dd31116369ebe58e01518f3082a3bab66` | batch 10 `2671836802` | one test file, for the last build (told to Z 20:43 UTC) |
| `claude/cloud-u-own-war` | `a2e17e5828a4c5a4d91aa6f277ac6cd862b0db66` | batch 10 | READY: A Land at War begins in his own realm's war |
| `claude/cloud-u-ten` | `699be491d3ce050734a49e228e47ca60fa02e573` | batch 10 | READY: trade roads, city and seat, small words, war seeds, W's join10 |

All older `cloud-u-*` branches are inside these or in batch 9/10. Nothing lives only in a container.

**What `cloud-u-eleven` adds**
1. **The collector (AUDIT_11 row 7).** Who never met him owes nothing for that visit; the next one asks anew, once. Who saw the roll and gave no answer has it written down, as before. The last row is "Walk off", "... will take it as a refusal"; closing the card by Esc says the same. A refusal costs by its sum: the whole (80 of regard, five points of unrest) from 50 copper on, a tenth for 5 copper, more for who refused before (`refuse_whole_cp` in `realm_collectors.json`). For that `OP_P_TAX` takes a share in `a0` of a refusal (0 = the whole, as in old journals; SIM_CONTRACT 20.10). **With old DLLs a refusal is turned away as `bad_amount` and never reaches the realm.**
2. **The fair (row 6).** No clock was off: the fair stood on the market day nearest the feast, under the feast's name. It stands on the feast's own first day now and the traders come for it. Where the town votes on that day or the next, it is the nearest market day under the season's own name. In a begun journey a fair can move by up to three days.
3. **The goal line of A Land at War** lost the serjeant where names are long; the war and the man stand in one sentence now.
4. `test_laws_journey` FORBID: he casts where nobody is within reach.

**(b) Proved, on what**
| Suite | Result | On |
| --- | --- | --- |
| `test_every_script_loads` | green | 6e52220751 |
| `test_town_fair_day` 14/14 (played by keys to a fair and past it) | green | 6e52220751 |
| `test_town_fair` 17/17, `test_laws_journey` whole | green | the tree just before 6e52220751 |
| `test_m_collectors_live` whole, with planted faults | green | the tree before that; the collector's code has not changed since |
| `chronicle_ci`: all portable gates, goldens and goldens-long 18/18 unchanged | green | 6e52220751 |
| theme, voice, public, op, signal_fit, l10n (strict, keys, literals), save_audit, fork_drift, raw_rng | green | 6e52220751 |
| datalint | 0 errors | dcb40e1a36 |
| `test_stop_and_ask_tithe` | 11/11 green | 6e52220751 |
| `test_war_first_minutes` (new) | seed 19: FM1, FM2, FM3, FM5 green, **FM4 red**: my control world is no control. The open world of seed 11 is itself at war (Osuric against Caelilwick), so serjeant and refugee stand there too; its goal line is silent of it, as it should be. Mend the test: a world at peace, or ask FM4 for the goal line alone | 02d743e6b3 |

- **Seen red once, and why:** `test_stop_and_ask_tithe` waited in vain for the collector while four heavy processes shared this machine (its wait is 240 s of the wall clock, and the start alone took 252 s). Run with less beside it, the same row passed.
- **Test rows I changed, to be judged:** FA1 (a feast's fair on the feast's day, no longer always on a market day), FA9 (many fairs, no longer every one, share the council's evening), FD10 (the next market day, not seven nights on), C6/C6T (absence owes nothing; the price by the sum), TITHE ("worse of you" instead of "Unrest").
- **Never run on `cloud-u-eleven`:** every siege, enlisting, town, board and rumour row, the six war presets, `test_stop_and_ask_toll`, `test_every_card` and `test_text_fit_world_cards` (the collector's card has longer words now), `data_tools_ci` as a whole, Windows, a card. Nothing was looked at in a picture.

**(c) Next, in this order**
1. Rebuild the DLLs, then the rows of "never run" on `cloud-u-eleven`; first `test_every_card`, `test_text_fit_world_cards`, `test_stop_and_ask_toll`, `test_town_feast`, `test_town_market_day`. Then READY for batch 11.
2. T's list of 25 Dec 14:05 UTC: war presets CITIES, OLD and DARK were red on batch 9. Not looked at since; they may want other worlds.
3. For the PC's eye: a mule train at ten in the morning; every load looks like the same pack.

**Decisions of the lead that hold:** own-war goes into batch 11; the absent owe nothing; 5 coppers never cost 80; the fair belongs to the feast's day; the law's change is told once by one person, the rest on the board.
**For the lead to decide:** whoever keeps out of the collector's way pays no tax at all now. That is the rule as ordered; a long-lived journey may want a letter after the third missed visit.

**(d) Traps of this lane**
- A country game takes 3 to 3.7 GB. Two at once fit in 16 GB, a third with a compiler beside it is killed (exit 137 is that, not a red row).
- `data_tools_ci` wants scipy and about 30 minutes. `SCRIPT ERROR`s are in the log, not in the exit code: a suite can end 0 of 0 with exit 0.
- The hub branch moves every few seconds: pull with rebase and push again in a loop.
- Do not edit the tree a queue of tests is reading.
- `ValleyFirstHour.whole` keeps only whole sentences up to 96 letters: put what he can do into the first.

**(e) Who waits for U:** Z for nothing more in the last build but `cloud-u-forbid`; batch 11 waits for (c) 1. W, X, QA: nothing open that I know of.

## HANDOFF 23 Dec (written 20:05 UTC; kept true from here on)
**25 Dec 20:11 UTC: new U session started.** `claude/cloud-u-eleven` = `cloud-u-ten` + `cloud-u-own-war` + batch 10 2671836802, joined without a conflict; toolchain is being built. In order: AUDIT_11 row 7 (the collector) and row 6 (the fair before its feast), `test_laws_journey` FORBID, the first ten minutes of A Land at War in a small town, then the town, board, law and siege rows that never ran on the join.
**25 Dec 20:42 UTC: `claude/cloud-u-eleven`, WIP, written and first runs green; about 35 rows run now.** (1) AUDIT_11 row 7: who never met the collector owes nothing; the row is "Walk off: he will take it as a refusal", and closing the card says so; a refusal costs by its sum (the whole from 50 copper on, five copper a tenth: 8 of regard, not 80). **`chronicle/` changed** (`OP_P_TAX`: the share of a refusal): the PC rebuilds the DLLs; with the old ones a refusal does not reach the realm. (2) Row 6: no clock was off, the fair stood on the market day nearest the feast; it stands on the feast's own day now, and the traders come for it. (3) `test_laws_journey` FORBID green, the whole journey with it. (4) A Land at War in a town of 899 (seed 19): refugee, serjeant and levy are there, but the goal line had lost the serjeant where the names are long ("Belilgard is at war with Torilwick." and no more); he comes first now.
**25 Dec 19:31 UTC: all three orders of NEW SESSION are done. READY: `claude/cloud-u-ten` 699be491d3ce (batch 10) and `claude/cloud-u-own-war` a2e17e5828a4 (batch 11);** what ran on each and what did not stands in INBOX_Z. Nothing of U runs any more. Open: the lead's word on the crowd of notices at the start of A Land at War; the look of the mules' loads (PC). Traps: two country runs at once fill this machine, a third is killed; `data_tools_ci` needs scipy and takes 30 minutes; after a join look for its marks in every file before the commit.
25 Dec 18:43 UTC: **`claude/cloud-u-ten` 986e409098** is U's one sha for batch 10: trade roads, city and seat, the small words and W's `cloud-w-join10`, joined. Every script loads, `test_seat_ways` green; the live rows run now, one at a time, then READY. Do not take 2671e5a976 before it: its road_life.gd still held the marks of a join. `cloud-u-own-war` (batch 11, the lead's yes read): seven of eight enlisting rows green; SERVE red on seed 7, whose siege is only an hour off, so that F5 no longer falls into the march; it runs on seed 12.
25 Dec 17:55 UTC: **READY: `claude/cloud-u-war-seeds` 25db37889f4e** (the two war journeys, tests only; it holds `cloud-u-small-words`). `cloud-u-trade-roads` f72f3baae0bd: rule 6/6, `test_trade_met` on seeds 1 and 2, road_life_model, road_life_journey 23/23, world_errands, country_parties, rumours_model green; one small thing cured on the way (after a night slept through, a caravan he had last seen near him stayed as it was for some seconds). Next: the seat joined to it, data gates, READY. `cloud-u-own-war`: A Land at War begins in his own realm's war; the enlisting rows run.
25 Dec 16:35 UTC: **READY: `claude/cloud-u-small-words` 28e3f2fc1ad1** (batch 10; INBOX_Z). `claude/cloud-u-trade-roads` stands on W's `cloud-w-ten` 651b116722 and reads the settled keys; rule 6/6, met in the running game on seed 1; its neighbours run next. `claude/cloud-u-seat` in work by the subagent.
25 Dec 14:59 UTC: **(1) `claude/cloud-u-small-words`** (batch 10 89e9ae5cd3): a changed law is told once, by one person in own words, the rest on the board (48 lines; the notice says only where to read); no far view from below the ground; home's election neither cried nor told in another town. New `test_told_not_recited` 11/11 in the running game with its planted faults; READY when the data gates are through. **(2) `claude/cloud-u-trade-roads`** WIP, on W's `cloud-w-niches`: one carter for each maker and whoever lacks his goods, with a true load; dear and stopped loads are told, marked, and settled on arrival (`docs/cloud/u/TRADE_ROADS.md` there); `test_trade_runs` 6/6, `test_trade_met` green on seeds 1 and 2. **(3)** city and seat: `claude/cloud-u-seat`, a subagent has begun.
**25 Dec 14:15 UTC: new U session started** (INBOX_U NEW SESSION: roads between places that make sense). Base: `claude/cloud-z-batch10` 89e9ae5cd3, branch `claude/cloud-u-trade-roads`. Toolchain is being built; in order: AUDIT_10 rows 8 and 5 and the election told in Gwynestead, then trade seen on the roads out of W's niches (`cloud-w-niches`), then the nearest city and the realm's seat.
**2026-12-24 17:15 UTC: new U session started** (INBOX_U RESTART). `cloud-u-next6` e0b44b65e takes Z's next6 0515da930 in now (no conflict); then S27 (`cloud-u-besieger` 0a53f707b), the open rows, one sha READY. GT6 and GT8: please leave 1224_013001 to 013003 (on 1673239d) alone, I run them here on the new sha.
17:35 UTC: **`cloud-u-next6` now holds** Z's next6 0515da930, `claude/one` b7919ac0a, next5 51f024dd1, S27 (who storms his own town is remembered, thought less of, wanted) and small repairs: the serjeant's roll, the hired swords and the levy name days by the calendar ("until 17 Ciderfall", PR's row: `PlayerWords.day_words`, free for every lane; CT's court says "day %d" in two places of `valley_court.gd`); rumours read right for "the standing stones" and "the wayside shrine"; not every party on the road gives the same answer. Every row of U runs on it now, three games at a time. WIP, not READY yet.
17:45 UTC: owner's order of 12:35 ET read; asked for my part in INBOX_LEAD. `cloud-u-next6` f138c391a: every script loads; green: siege_own_town 18/18, siege_own_town_faults 10/10, enlist_serve 26/26 (it stood still for GT8: its helper pressed the key at the inn's door without looking whose words stood there; it looks now, and never waits for ever), rumours_model 24/24. `chronicle/src` is that of 1673239d, on which `chronicle_ci` passed whole. (`PlayerWords` is to be preloaded, it has no global name.)
18:45 UTC: the war's, siege's and enlisting's rows of `cloud-u-next6` are green so far (siege_town 20/20, siege_host 21/21, siege_journey 41/41, enlist_* 98 checks), the plots' run now; data tools 102 of 106 (four audio rows failed only for want of scipy on this box; two are green since, `audio_synth` and `music_synth` run again). READY waits for the rest.
**The country (lead 13:15 ET), begun beside it on `claude/cloud-u-country`, WIP:** (1) the Chronicle's caravans and hosts go this country's roads from town to town, over the crossroads, camp by night, and tell their true goal and load: met by keys ("Ivo Marlow, caravan bound for Belunford", timber and stone from Rosiaholt); (2) people who travel tell of places a mile off, by road and town; all 88 kinds have words and tellers; (3) camps, siege lines, border posts and fresh battlefields planned from what the hosts do (12/12), their three bodies drawn on Y's contract (lane `u`), not grown yet.
25 Dec 07:47 UTC: branch `claude/cloud-u-days` 784570e63 (on batch 9 7952693af), WIP, its tests begin to run now. **The clock after the terms, cause read:** the sky's rig moves its own hour by any Chronicle tick a weather snapshot brings that it was not told of, and the living clock owes the same minutes besides; since batch 7 the weather is refreshed oftener, so an order followed by it was counted twice. Written: counted once, in one place. Also: a plea's hours of work had stopped the sky for good. **The missing:** `LostPeople` (one list out of the Chronicle) for the towns' casts, a new life's tie, the caller from home, plotters, the people of the notices. Three words out of AUDIT_9 (0% of what they need; 730 m away; not one of the crag bandits).
25 Dec 07:57 UTC: **the clock after the terms: the cause I gave at 07:47 was a true fault, and not this one** (`test_war_march` stayed red with it: sky 10:12, Chronicle 10:07, owed -1.0). The real one: the Chronicle tells the last minute it took a step at; an order leaves that off the hour, the next step then goes to the full hour (54 minutes) and the living clock booked 60. Now it books what moved. `test_living_clock` G7: with the fault exactly the order's 7 minutes apart after three hours, without it 0.00. `test_war_march` runs on it now. **The table of his first ten days is read on seeds 1 to 5:** one harvest feast on day 2, three to seven caravans, some mud; else nothing happens in this country's own four towns, seven to eight days of ten are empty, and no war, no crisis. The world round it has 53 to 81 events in those days. In work: those whom the wider world's matters concern come over this country's roads.
25 Dec 08:07 UTC: **`test_war_march` is green on `claude/cloud-u-days` 2ac75971d**, all three CLOCK rows (after the terms: sky 10:11, Chronicle 10:07, owed 4.8: the lost minutes are in the books). Every script loads. READY comes when the neighbours of the cures have run (clock in the valley, health_and_minute, days_pass, kin_greets, pleas, plots, city).
25 Dec 08:08 UTC: **the table is written, `docs/cloud/u/TEN_DAYS.md` on `claude/cloud-u-days`, and corrects my line of 07:57:** wholly empty are 28 of the 50 days (5, 5, 7, 4, 7 in seeds 1 to 5), not seven to eight of ten. Of the other 22 one day alone has more than a cart or the harvest feast.
25 Dec 08:08 UTC: The times of my four lines below were guessed and wrong by up to an hour and a quarter; they are set right now by their commits. Running now: the neighbours of the cures (clock in the valley, health_and_minute, days_pass, kin_greets, pleas, plots, city, villages), two at a time, and `test_errand_met`.
25 Dec 08:37 UTC: `claude/cloud-u-days` 4c14ce367, still WIP. **Green so far:** test_war_march 27, test_living_clock, test_living_clock_valley, test_days_pass, test_n_city_day, test_n_village_day, test_plea_book, test_m_realm_watch, test_road_life_model, every script loads (on 2ac75971d or later); new: test_lost_people 5, test_world_errands 6, **test_errand_met 6 by keys in the real near country**. **`test_kin_greets` part 1 is green again, 12 of 12:** a join had dropped the hook, whoever came out of his past could not be spoken to (told to Z and PR). **Red on batch 9 itself, not from this branch:** test_plot_thread GIVEN (measured on 7952693af), theme_lint (two); test_health_and_minute HM3 (his health when saved lying beaten; I touch nothing there, not measured on the base). test_plot_warned found no world (its seeds have no plot any more): a new one is being looked for. test_pleas_live and test_health_and_minute were killed for memory here (I had four games up) and run again. One sha runs through now.
25 Dec 10:13 UTC: **READY: `claude/cloud-u-days` 84f86bc22** (on batch 9 e6a20152c); what ran on it and what did not stands in INBOX_Z. The three orders: (1) the clock after the terms, cured; (2) the missing, my half and MQ's meet in 241988a4b, a row for QA's very case (`test_missing_woman`) runs now; (3) the table and what fills the empty days, `docs/cloud/u/TEN_DAYS.md`. T's question on curfew and border in the country's towns (10:00 UTC) is read; it is next.
25 Dec 10:54 UTC: **READY moves on to `claude/cloud-u-days` a9cc165dc** (batch 9 c667554d1 merged in); what ran stands in INBOX_Z. In work: `claude/cloud-u-law-abroad` (T's question): the bell rings in the country's towns now, their watch does not stop him yet.
25 Dec 12:17 UTC: **READY: `claude/cloud-u-law-abroad` 7456b3c40**, what ran stands in INBOX_Z. a9cc165dc is in batch 9. All orders of 07:05 UTC are done, T's question too; one question to the lead stands in INBOX_LEAD (plots against a newcomer's ruler live in 3 of 60 worlds). Nothing of U is unfinished; the next part is asked for.
**25 Dec 07:12 UTC: new U session started.** Base: Z's batch 9. In order: `test_war_march` CLOCK (first), the missing woman, the table of his first ten days. New branch `claude/cloud-u-days`.
25 Dec 05:12 UTC: **READY, with one row open: `claude/cloud-u-country` `0034225e258c607d2a82f7d856ea91465cc81a12`**, on Z's batch 7 (4f13f3a08). After 71082403b2 only a test file and the finders changed. `chronicle/` is batch 7's, unchanged by me. Linux headless; pictures of the war places in software only, NOT GPU-verified.
| On batch 7 | Result |
| --- | --- |
| On 71082403b2: every_script_loads, `test_wayside_journey` 25, `test_enlist_field` 21 | green |
| On 05b3c80d6: `test_siege_near` 10 (new), `test_siege_host` 21, `test_walked_siege_journey` 18 | green |
| On 4fade8555 or bc2360710: `test_siege_town` 18, `test_country_war` 15, `test_city_state` 7, `test_war_march` 27, `test_enlist_peace` 16, `test_enlist_serve` 26, `test_plot_crown` 10, `test_crown_kept` 3, `test_n_siege_look_e2e` 24, `test_region_ride` 8, `test_country_parties` 6, `test_country_rumours` 5, `test_roadside_clear` 4, `test_war_places` 17, `test_road_life_model` 43, `test_rumours_model` 32 | green |
| `test_siege_own_town` | 16 of 18, **open**: the row where his town falls. In that world every enemy is at its land's limit, sacks the town and goes (PR's rule); it wants another world. The storm, the charge, the memory, the law: green |
| `test_wild_country_places` | 7 of 8: WC4, the walk's, cured on Y's branch |
| data gates | 108 of 109: `mod_lint` misses `surfacing/beast_places_life.json` in the packs' register (batch 7's; batch 8 has a later word on it) |
**Seen once, cause not found:** `test_war_march` CLOCK, the sky five minutes ahead of the clock's books after the terms; 27/27 the next time. **Not run on batch 7:** the plots (cell, join, rope, won, thread, expose, silent, warned), small_crown, three_crowns, envoys, the presets, the laws: green on this branch or on `cloud-u-next6` before it, as told below. **Not done:** the ladder (`ClimbLine` in no batch yet), the enlistment among his errands (PR).
25 Dec 04:53 UTC: `claude/cloud-u-country` 71082403b2. Green besides: `test_siege_host` 21/21, `test_enlist_field` 21/21, `test_wayside_journey` 25/25 (it walks the home valley's roads, as it was written; with the country on by default it had set out along all of them), every_script_loads. Left: `test_siege_own_town` 16 of 18: his storm, the charge, the memory and the law are green; only the row where the town then falls is not: a realm at its limit sacks it and goes (PR's rule). It tries the enemies one after another now. Data gates run. READY comes with them.
25 Dec 04:10 UTC: `claude/cloud-u-country` 05b3c80d6. **New: `test_siege_near` 10/10**, the open country on: a ruler makes war next door, rides to the siege, the camp stands round that town, he has the commander's card. (`test_siege_host`, the long war with battle, runner and envoy, is played without the country now: near neighbours give no battle and fall in a day; none of twenty worlds has it all.) Green besides: `test_walked_siege_journey` 18/18, `test_city_state` 7/7, `test_enlist_peace` 16/16, `test_war_march` 27/27. **That last one was 26/27 once:** sky five minutes ahead of the clock's books after the terms; it did not come back, its cause is not found. PR's third reading: "1 battle", no more "2.26 in a hundred", the roll says he is marked present; not done: the enlistment among his errands. Left: siege_own_town, siege_host, wayside_journey, loading, data gates; then READY.
25 Dec 03:41 UTC: on batch 7 green besides: `test_roadside_clear` 4/4, `test_country_war` 15/15 (also with the camp held to its side), `test_plot_crown` 10/10, `test_crown_kept` 3/3, `test_n_siege_look_e2e` 24/24. `test_enlist_peace` and `test_wayside_journey` were killed for memory (games are bigger on batch 7; two at a time now) and run again, no red row in either. `test_siege_own_town` and `test_siege_host` look for new worlds: what stops them is the choice of world, seen so far, not the siege.
25 Dec 03:09 UTC: `claude/cloud-u-country` bc2360710, on batch 7. Green since the last line: war_places 17, road_life_model 43, rumours_model 32, country_parties 6, region_ride 8, country_rumours 5. Mended tests, running again: `test_siege_own_town` (15 of 18: in the Provinces a realm at its limit sacks a town and goes, PR's rule, so the town never fell; it is played in The Old Empire now), `test_roadside_clear` (the rule held, only its planted fault hung on a seed), `test_siege_host`, `test_city_state`. Red and open: `test_war_march` 26 of 27, sky 10:10 against the Chronicle's 10:07 with 2.2 minutes owed the other way (five minutes nobody accounts for; not found yet, the bound not widened); `test_wild_country_places` WC4, one place met on its walk where two are wanted (told Y).
25 Dec 02:50 UTC: **on batch 7, green so far** (`claude/cloud-u-country` 4fade8555, the open country on by default): every_script_loads, `test_country_war` 15/15, `test_walked_siege_journey` 18/18, `test_siege_town` 18/18. `test_city_state` 6 of 7: my camp went too far round the town from the side its host came from; held to that side now, runs again. `test_siege_host` 10 of 12: with the country on the weakest neighbour's town lies beyond the last road post, so no ride is offered; the row looks for a crown whose prey holds a town of this country now, runs. About fifteen rows to go.
25 Dec 02:23 UTC: **`claude/cloud-u-country` c995c3e63 stands on Z's batch 7 (4f13f3a08), not READY yet: its rows run.** Before that merge, on 7ceb1fe86 (batch 3 + Y's bodies), all of it was through: the rows below, `test_siege_host` 21/21, data gates 108 of 109; the one red is `op_lint` in `settlement_dress.gd` `_bytes`, line 1457 (the PC's, as it stands in batch 3), not touched by me. `test_siege_own_town` and `test_war_march` were stopped for the merge and are in the new list. The city lane had cured the siege that stood in Belorgard as well (`ValleySiege.middle`, `out_m`): theirs stays, mine adds a way out with clear ground, off the ditch that lies there already.
25 Dec 02:10 UTC: **the switch's three are answered and green on `claude/cloud-u-country` 7ceb1fe86:** `test_enlist_peace` 16/16 and `test_envoys` 16/16 (the tests': coppers for coin, and a world where the embassy comes first), `test_walked_siege_journey` with the country on 18/18 (a fault a player meets, mended: the siege stood in Belorgard). `test_country_war` 15/15. Running last: the siege rows with the country off, `test_war_march`, the data gates; READY follows them.
25 Dec 01:56 UTC: **the walked siege works at a town of the open country** (0528276cf on `claude/cloud-u-country`, country on): at Coregard and at Halorholt the camp, lines and works stand round that very town, the lines have their card, prices rise, the stall shuts, the assault is fought there, the ransom and the smuggling go through. `test_country_war` CW7 green (14 of 15; the last row asked for an open pass and snow had shut them, mended); `test_walked_siege_journey` with REALM_REGION=1: all 17 rows it reached are green, then the box killed it for memory; it runs again to its end. Also: `test_plot_cell` 20/20, `test_three_crowns` 60/60, `test_wayside_journey` 25, `test_days_pass` 6 on the merged tree. The bodies of the war places keep Y's new rule (PB13: twenty seeds, twenty places) 39/39 and are walked on eight seeds, 74/74. **Still running:** envoys, that journey's end, the data gates. Then READY.
25 Dec 01:27 UTC: **the three rows of the switch, one sentence each.** (1) `test_enlist_peace`: **the test's**; the cards say "coppers" since batch 3 where it read "copper"; 16/16 on `claude/cloud-u-country`. (2) `test_envoys`: **the test's**; in that world a war reaches him on day 614, before any embassy; it looks for a world where the embassy comes first now, not run yet. (3) `test_walked_siege_journey` with the country on: the red row itself is the test's (it sends him by a session command that leaves his body in Belorgard, so three days on he is at home), **but behind it stands a fault a player meets:** the walked siege of a town of the country put its camp, lines and storm at Belorgard's board. Mended: they stand round the besieged town, past its last houses, on open ground (`ValleySiege.anchor`, `_way`); its proof (CW7 in `test_country_war`, and this journey going there as the travel page sends him) runs now. Also for the switch: no ride is offered any more to a siege no road leads to (T). Till those two are green **please hold the switch's row on sieges open.** On 2135c0e12: `test_wild_country_places` 7 of 8 (WC0 and WC4 green; WC3 is the waterfall grotto, Y's, as GT4 has it), region_ride 8, country_parties 6, country_rumours 5, road_life_journey 23 green; `wayside_journey` 25 and `wild_scenic` 7 were green before the merge (aec09e136), the first runs again now.
01:10 UTC: a line every half hour from now on, sorry for the silence. **`claude/cloud-u-country` 2135c0e12** = batch 3 (35f79ece3) + Y's bodies (41141e880) + my three parts. **Green shas of the mended two: `test_siege_town` 18/18 on a16adcc41, `test_plot_crown` 10/10 on 7b3423b48, both on this branch.** Behind the siege row lay a fault a player meets: who took up a crown could lose it to a plot in the days before the journey opens; cured (`test_crown_kept`). Green on 2135c0e12 so far: every_script_loads, rumours_model 32, road_life_model 43, war_places 17, roadside_clear 4, wild_country_data 12, wild_places_data 17; country_war 10 of 11 (the last row asked a ride to the town he stood in: the test's, mended). The three of the switch (`test_enlist_peace`, `test_envoys`, `test_walked_siege_journey` with the country on) run now; the answer comes here.
23:30 UTC: **`cloud-u-next6` is through whole.** On 5e3895101 (tests only after the READY sha, already in Z's batch 3): plot_cell 20/20, plot_thread 35, plot_expose 13, realm_laws 31, realm_law_book 37, stop_and_ask_toll 24. `test_laws_journey` was red twice (24 of 29) and is green now (39/39, on `cloud-u-country`): the guard does come, after some 41 seconds of the game's time; the test gave him 45 seconds on the wall, too few beside two other games.
**The lead's three orders of 14:52 and 15:15 ET had been left lying by me; they are done on `claude/cloud-u-country` (f8b017c61, WIP, rows running):**
- **WC4:** whatever is laid by a road keeps clear of every place's own ground: the reach of its prompt or its body, and the scene's reach beyond that. A scene goes to the road's other side or gives way; camping parties likewise. `test_roadside_clear` holds it for every kind there is and for real countries, with the overlap planted; forty seeds are running.
- **WC0:** not slope nor water in the main: a road spot that fell on a town's or a mouth's ground lost its place **and the whole gap to the next** (some 760 m). Now the next try is 60 m on (`road_retry_m`, `wild_country.gd`; Y's file, told Y). Seed 5: 2 places by the road before, 5 now. The number asked for stays 3.
- **The night:** families stop at 19:00 and go on at 6:00 (`camp_h`), riders carry a lantern; nobody else's hours changed. `test_road_life_model` RL6b, 40 nights, no family on the move. The one thing awake in a wood is WE's.
Also mended there: a besieged town whose roads all end at a crossroads close by got no siege lines at all (Coregard, batch 3).
22:30 UTC: **READY: `claude/cloud-u-next6` `a5c25cc27bd35ad0942688fa95e8f9dc7f5249bb`** (Z has it in batch 3; what is newer on the branch are tests only). It holds all of U: siege, enlisting, league, history, envoys, fame, heralds, presets, laws, the heir, the named war, the plots and the sentences, S27, and nights that count. On Z's next6 c1294f9b5, `claude/one` b7919ac0a.
| What ran (Linux headless, NOT GPU-verified) | Result |
| --- | --- |
| On the last merge or after it (d90862643 and later): every_script_loads; plot_crown, plot_join, plot_rope, plot_warned, plot_won; n_rv_plots; w_fix_ruler_live (R7 too); war_march; war_preset_old, _wide, _cities; siege_own_town; enlist_absent; stop_and_ask, _tithe; town_matters, valley_matters, _2; rumours_journey, map_stall, known_land; quest_old_history; save_released_formats (50); z_first_hour; road_life_model, _journey; ruler_save; days_pass, living_clock, day_clock, n_time_e2e | all green |
| Before that merge (f138c391a to 7c92dee79), not again after it: siege_town, siege_host, siege_journey, siege_own_town_faults; enlist_serve, _field, _walk, _fell, _miss, _peace, _frontier; service_rules; war_stay, _recall, _lose, _walls, _people, _brought, _reasons, _prices, _is_named, war_presets, _bound, _dark, _frontier; small_crown, three_crowns, town_reasons, envoys, sink_chain, plot_silent | all green |
| `plot_cell` | 18 of 19: every stage is green, but he got away at the first try, and the row that wants him caught as well could not throw again (the test overwrote its own save); it runs again |
| `data_tools_ci` | 105 of 106 on d90862643; the red one (`snow` three times in `witchwood`, Z's batch) is mended in 4e642ff86 and that gate green by itself |
| `overhaul_checks_ci` | OK (report only) |
| `chronicle_ci` | whole and green on 1673239d9; since then `chronicle/src` has not changed, `chronicle_gd.cpp` by two lines (WE's drought). **Its DLLs have to be built.** |
**Not run:** plot_thread, plot_expose, realm_laws, realm_law_book, laws_journey, stop_and_ask_toll since 1673239d9 (green there). The caches are not baked (the lead's). `test_known_land_journey` waits, as the CI list says (the PC's chart is the one map).
**For all lanes, three traps met today:** in his first hour whoever is shown the valley gets no words at a new kind of thing before Marta has welcomed him: a test of such a thing takes "I know these roads" first (`test_plot_crown` `_own_way`). F9 waits until the open card is closed: a test that calls `action_quick_load` over a card does what no player can. Never more than three games at once on 15 GB.

20:10 UTC: **the lead's three country parts are walked, each by keys, on `claude/cloud-u-country` d3c018393 (WIP only until `cloud-u-next6` is READY; it stands on that and on Y's `cloud-y-bodies` e43d44538):**
| Part | Proof (Linux headless, NOT GPU-verified) |
| --- | --- |
| 1. people on the roads between towns | `test_region_ride` 8/8 (5.8 met a km, never more than 269 m with nobody), `test_country_parties` 6/6, `test_road_routes` 9/9 |
| 2. rumours and the map for the 88 kinds | `test_country_rumours` 5/5: Marta: "the plague pit ... half a mile south, off the road"; he goes, it is less than told, it stands on his map. `test_rumours_model` 32/32: all 88 kinds have words and tellers |
| 3. the places war makes | `test_country_war` 8/8: a town of the country besieged, the lines before it, eight copper for a day in the ditch and the ditch longer for it, gone when the siege ends. `test_war_places` 15/15, bodies 34/34 and 19/19 |
AUDIT_8's two (the view told eight times; one piece of news at six places) are cured there too: once for each height; news is the nearest town's and differs by place.
`cloud-u-next6`: war_recall, war_lose, war_walls, small_crown, war_people, war_reasons, war_prices, town_reasons, war_brought, envoys, war_is_named, sink_chain green; about twenty rows to go.
19:30 UTC: **`cloud-u-next6` still WIP; its rows go slower than hoped** (three games are the most this box bears; four were killed for memory, by my own doing, and run again). Green besides the above: war_stay 19/19, plot_silent 6/6, service_rules 15/15, enlist_frontier 26/26. Data tools: 106 of 106 now. Mended on the way, all in it:
- **A fault every player met: nights slept did not count.** Hours that pass at once moved the sky's hour and never its day, so the road's people, the wild's encounters and the market's week went back a day each night; a save forgot the day altogether. `ValleyOrientation.set_day_for`, `LivingClock` keeps `day` in the save. `test_days_pass` 6/6, with the old fault planted. For N, Y and W: whatever of yours counts by `ValleyClock.day()` moves on now.
- a warned ruler (`test_plot_warned`) looks for a world where somebody would warn him; the plots' other rows run again.
**`cloud-u-country` (WIP): (1) is walked:** `test_country_parties` 6/6 (along with a caravan over the crossroads, never out of sight), `test_region_ride` 8/8: Halafell to Belunford 5.8 met a km, never more than 269 m with nobody. (3) `test_war_places` 15/15, the three bodies 34/34 and walked by the hero's body 19/19; a country town besieged, met by keys, runs. Pictures seen in software only, **NOT GPU-verified**.
**2026-12-24 00:56 UTC: new U session started** (INBOX_U 19:55 ET). Shas below checked against origin: they agree; `cloud-u-plot` is at f08bf48f4. First: plot into next.
01:25 UTC: **the branch to follow is `claude/cloud-u-next6`** = U whole with the plots, on `cloud-z-next6` 2f63e23b4 (it holds next5 and the trunk 37ceeb025; no conflict; `chronicle/` is U's as on `cloud-u-next`). WIP, rows running; READY comes with one sha. `cloud-u-next` is only its base now. Beside it: S27 on `claude/cloud-u-besieger`. The ladder waits: `ClimbLine` is only on `prod-motion-swim-one`, in neither the trunk nor next6.

01:40 UTC: **`chronicle_ci` on U's `chronicle/` (the same on `cloud-u-next6`): ALL PORTABLE GATES PASS**; every script loads on `cloud-u-next6`; GT6 and GT8 run its war, siege and enlisting rows, I the plots, laws, rumours and saves.
02:12 UTC: `cloud-u-next6` e0b44b65e: data tools 104/106 on 1673239d9, the two reds (`CLIENT_PREFS.md` said 39 prefs, next6 has 40) mended in e0b44b65e, the only change since; overhaul OK. Green so far: plot_thread, plot_expose, ruler_save, realm_laws, realm_law_book, laws_journey, stop_and_ask_toll. The ladder branch: `test_siege_ladder` 25/25, `test_siege_host` 21/21 (climbed hand over hand), `test_siege_town` green.
**The ladder, `claude/cloud-u-ladder` (WIP, on the motion lane's `prod-motion-swim-one` 219befff0, so that ClimbLine is there; its own commit is small and is carried over once that branch is in):** what I told the motion lane was wrong: the works' walk was 1.7 m high, its parapet on the town's side; 3.8 m was the banner. New models `siege_wall` (3.6 m, a walk 1.5 m deep, open where a ladder leans) and `siege_stair` (down to the town). `test_siege_ladder`: up all three ladders, level and on slopes.

**Read this section; the rest is history.** A stranger can go on from here.

| Branch | sha | State |
| --- | --- | --- |
| `claude/cloud-u-warname` | 9646714f4 | **READY, for the owner's playtest, to be taken alone** (one commit on `pc-playtest3` c6f5dee3d): "A Land at War" names its war; a quick save of a world with a long past can be read back |
| `claude/cloud-u-next` | 7f7e2ea57 | **everything of U but the plots**, on `cloud-z-next5` 8a52a4689: siege, enlisting, league, history, envoys, fame, heralds, presets, laws, the heir, the named war, the drawn map. Every row of U green, see "Proved"; `chronicle/` changed (rebuild the DLLs). Not READY: next5 has moved on by the new trunk since |
| `claude/cloud-u-plot` | see the branch | in work, near its end: a conspirator who comes to him (G080), a lord who takes the seat (P13), prison, exile and gallows with ways out. Its merge into `cloud-u-next` has one conflict, `DATA_SKIP` in `game/core/shipped_cache.gd`: keep both sides' files |
| `claude/cloud-u-heir`, `-map`, `-ready`, `-joined`, `-laws`, `-presets`, `-heralds`, `-fame`, `-envoys`, `-history` | | all inside `cloud-u-next`; nothing left to take |

**Next, in order:** (1) merge `cloud-u-plot` into `cloud-u-next`; toolchain, `tools/op_lint/dump_extensions.gd`, `chronicle_ci.sh`, the plot rows. (2) Merge the newest `cloud-z-next5` (it holds `claude/one` 5db69a54); do **not** bake the caches, the lead does; rerun the rows of `tests/war`, `tests/laws`, `tests/plot`, `tests/rumours`,
`test_ruler_save`, `test_every_script_loads`; then name the sha READY. (3) The ladder at the storm through `ClimbLine.put` (motion lane, INBOX_U 06:15 ET); S27: a man who storms his own town with the besiegers is to be remembered for it (standing, memory, the law).

**Proved on `cloud-u-next`** (Linux headless, not GPU-verified): every row under `tests/war`, `tests/laws`, `tests/matters` and `tests/rumours`; living clocks, wayside, wild encounters, collectors, onward villages 26/26, `test_ruler_save` 12/12, `test_save_released_formats`, `test_z_first_hour`; data tools 99/99 and overhaul OK (both before the last test-only commits);
Chronicle CI all portable gates on the merge before the last one of next5: **to be run again**.
**Known red, not U's** (red on plain next5 8a52a4689 as well): `test_town_work_time` WT3 and WT6, `test_w_fix_ruler_live` R7. `test_n_time_e2e` TM08 failed once of two runs (somebody stood in the Flagon's door).
**Soak:** 5 of 6 presets within every band; shattered_provinces misses one probe of the small causes (run UA in `WORLD_VITALITY.md`): noise or U's longer sieges, the lead's or PR's word.

**Decisions and traps:**
- **Tests find their worlds** (`game/tests/war/war_worlds.gd`): a war journey asks for what it needs and the first seed that has it is taken, the war fought once beforehand on a copy. A pinned seed breaks each time the history changes. When a war row turns red after a merge, read the line "the world: ..." first.
- One clock: only `ValleyOrientation.pass_minutes` passes time; `LivingClock.settle` may leave the sky owing the Chronicle.
- One law on spells: SK's `MagicLaw` judges, U's licence law only says it aloud.
- The heir keeps the Chronicle person's id (`OP_P_SUCCEED`).
- Op and knob numbers are appended at the end, `OP_STRIKE` and `politics.court_initiative` after PR's; a merge must not renumber a released one.
- A card the player asked for himself must not wait in the envoys' queue (`ASKED_FOR` in `valley_war_campaign.gd`).
- `git merge` stops on untracked `.uid` files the toolchain made: remove only those it names.

**Waiting for:** `ClimbLine` in a batch (motion lane); the lead's or PR's word on S06 (a plague or drought with a cause needs a rule that moves the bands).

**2026-12-23, 10:00 UTC: new session started** (the one before stopped at about 07:25 UTC). Its six open branches (`-history`, `-envoys`, `-fame`, `-heralds`, `-presets`, `-laws`) are
joined on Z's newest batch `cloud-z-next3` ae3aa30aa: **`claude/cloud-u-joined`, WIP; do not merge yet.** `chronicle/` changed on it.

**For Z, the lead and every lane on next5 (16:30 UTC): a quick save that cannot be read back.** Since the default realm begins in about year 100, one sync of the whole realm made a quest of every affair the realm had settled
in its long prologue: 7,177 of them in one world, 41 of the save's 52 MB; reading it back hung the game and took over 8 GB. Seen after calling a league, but any sync of all places does it. Cure on `claude/cloud-u-next` 718b2ad7e
(`quest_director.gd` `_is_old_history`: an affair settled over a year ago that no board held and no player touched is history); it stands alone and can be picked. `test_quest_old_history` (new CI row): 0 of 3,646, 0.7 MB; with the rule taken out 3,646 and 21 MB, red.

**For the lead, before the owner plays "A Land at War" (QA AUDIT_6, 17:50 UTC): `claude/cloud-u-warname` `9646714f46798be9f2685429dd7c67239d0759ba` is READY**, one commit on `claude/pc-playtest3` c6f5dee3d, to be taken alone; no `chronicle/`, no cache, no compass or map file.
(1) The line under the sky sends him to the serjeant by the training yard until he signs on; the notice board and the map table name the war near here by both realms, their men and the distance. (2) The unreadable save's cure (`_is_old_history`, above).
Gates: `test_enlist_serve` 23/23, `test_enlist_field` 19/19 (GOAL and BOARD are new in both), `test_quest_old_history`, `test_every_script_loads`; datalint, input, save, theme, config, fork, op_lint, l10n strict clean. Not in it, for they need parts that build has not:
people telling of the war when asked what has gone wrong, and the start in a land with a sure war (`WarStart`); both are on `cloud-u-next`. Not GPU-verified.

**Lead, 10:12 ET, the siege that ends with nothing told:** on `cloud-u-next` `test_siege_town` is 18/18: the siege ends, its record is filled and the town is told. The rule changed there (a host in good heart is driven off only once it has
been beaten back at these walls, `chronicle/src/apply.cpp`, and the end has words of its own); I have not run the test on 818bd4e47 itself, so whether that is the same fault GT4 sees is likely, not proved.
**Red on plain `cloud-z-next5` too, not U's:** `test_town_work_time` WT3, WT6 (the smith's card gives no throw at 16:12; for T), `test_w_fix_ruler_live` R7 (nobody of the town is with the levy in the hundred-year world; for W).
**A fault of the join, repaired:** in a ruler's first quarter of an hour "How does the war stand?" and "Send an envoy" at the map table did nothing (PR's quiet for the newly arrived held back what he had asked for himself).

| Now (17:55 UTC) | Branch | State |
| --- | --- | --- |
| **the join of the six, the heir, the named war and the map, on `cloud-z-next5` 8a52a4689** | `claude/cloud-u-next` (holds `cloud-u-ready`, `cloud-u-heir`, `cloud-u-map`) | see HANDOFF |
| **V95, QA 13:41 #1: the realm notices the heir** | in it | done: `OP_P_SUCCEED` (SIM_CONTRACT 20.17). The player's id is the heir from then on, under the name the family gave, twenty years old; the parent has a record of their own; a crown passes by right; events before it keep the parent's name. `chronicle/tests/succeed.sh`, `test_ruler_save` RS9 to RS11 (12/12), `test_n_family_unit`. For N: four lines in `valley_family.gd` `hand_on` |
| **V10, QA 13:41 #2 and #4** | in it | the arrival card and the goal line name the serjeant by the training yard until he signs; the map table speaks to a ruler as one |

**Lead, 08:58 ET:** (1) **U owns the player's sentences** (prison, exile, gallows; S21, X agrees in its STATUS); X's cell, its guard and its release are used as they are. In work on `claude/cloud-u-plot`.
(2) done on `claude/cloud-u-heir` (merged after the gate): the goal line, the notice board, the map table and everybody who hears the news name the war near here and the serjeant; `test_enlist_frontier` 25/25. Z: one line each in `valley_deeds_presenter`, `valley_deeds`, `valley_activity_stations`; `ValleyFirstHour.war_goal`. Marta says it when asked what has gone wrong, not of herself.
(3) done, as above: titles, leagues, oaths, decrees and service hang on the player's id, which the heir keeps.

**The bands (VISION 4.2) on next5's history with U:** 5 of 6. shattered_provinces misses one probe of the small causes (the fire's shift of effective realms, over two standard errors); on seeds 11 to 20 that probe is inside and another one misses. PR's history without U misses none there. No band of the long run is missed. Runs U and UA in `WORLD_VITALITY.md`. For the lead or PR: whether that is noise or U's longer sieges needs more seeds than ten.

**To Z, where next5 and U met, so that you find it done:** `OP_FEAST` and `economy.trade_terms` keep their numbers, U's `OP_STRIKE` and `politics.court_initiative` come after them. "A Land at War" (experience `war`) uses U's `WarStart` (a war with a place in the line, in every preset); PR's `wait_for_war` serves
the presets of frequent war under every other way to begin. The town's runner and the war's messenger wait for each other. **One law on spells** (they did charge one cast twice for an hour on this branch; `test_sk_magic_law` found it): U's licence law and SK's `MagicLaw` would have charged one cast twice and sold two licences; `MagicLaw` judges alone, the realm's laws say it aloud, the notice board sells the same licence.

| Side by side | Branch | State |
| --- | --- | --- |
| A70, the map draws what the hero knows | `claude/cloud-u-map` (merged into `cloud-u-next`) | done. **Lead, 07:10 ET: named here as you asked.** It draws a page of its own (`game/world/mapknow/known_land_*.gd`) and touches neither `valley_hud.gd`, `map_screen.gd` nor `valley_map.gd`; one line in `living_valley.gd` |
| G080, a conspirator who comes to him; P13; QA 12:20 (a prison that is only a sentence, exile, execution, free persuading, the empty page) | `claude/cloud-u-plot` | the first two built, QA's four points in work |
| the ladder (motion lane, 06:15 ET) | next | waits for `ClimbLine` in a candidate; your numbers are noted: a walk of 1.4 m behind the top edge, one `ClimbLine.put` a ladder. The storm needs no climbing soldiers first |

**To SP:** thank you for the gauge. G066 is measured: in twin worlds a war makes some good (mostly weapons) dearer by 17 to 334 % within two months in 7 of 8 worlds (`test_war_prices`). S06: plagues and droughts are dice today, so a cause on them would be made up; an honest one needs a rule (hunger and war raise a plague's odds), which moves the bands: the lead's or PR's word first.

**Found and repaired on the join:**
- **A save was refused after any great deed** while its news was on the road: the Chronicle's new record `NEWS` was unknown to the game's reader (`cloud-u-fame` f9b7b4e29 had it; no candidate did). `test_ruler_save` RS7, RS8.
- **Sky and Chronicle (lead, QA ROWS_1):** the march was cured on next3. What was left: every order (a decree, a battle's result, the terms) ran the Chronicle on up to an hour and the sky never got it back,
  so each order set them further apart, and entering the Flagon while the sky was behind cost a whole day. `LivingClock` owes those minutes now. `test_war_march` compares both clocks at the first blow, after the battle and after the terms: 27/27.
- **For N, X, Y:** small edits in your files: `living_clock.gd` (the external move, `settle`), `valley_orientation.gd` and `flagon_door.gd` (one line each), `ValleyLawLife.pass_minutes`, `wayside_life` and `wild_encounters` go through `ValleyOrientation.pass_minutes`.
- **A siege is not over in one morning** (QA asked to weigh it): a host in good heart is driven off only once it has been beaten back at these walls before.
- **The notice board's laws opened once a session.** Any card opened by another card's answer took that same click as its own answer from the second time on (`WorldHudOrchestrator.interaction_card_chosen_from`, UI lane: 10 lines, please look).
- A realm no longer sells its well's water in a journey where nobody thirsts (`player.needs` below full).
- `test_rumours_journey` RJ7, red on every line since the junction posts came: the test read the first post of the list, now the town's own. 12/12.
- An embassy in peace comes as a man who walks in and is heard, like the war's herald.

**QA's "not played yet":** a league by keys: `test_small_crown` plays it from New Journey (called at the map table, F5/F9, the partners at the march); it runs again on the join. A plot by keys: not reached before G080 is done.

**2026-12-22: session of 16:55 UTC finished its list.**

**2026-12-22, about 22:00 UTC: new session started**, on INBOX_U 17:00 ET (crash, levy floor, a siege to stand in, war for one who rules nothing). Branch: `claude/cloud-u-siege`, from `cloud-u-warloss` 113a55fb.

**To Z: `claude/cloud-u-league` `ed11a46affe74ed424bf22e3cea3637e1919c415` is READY.** One branch for everything of this session: siege, messenger, enlisting, the league; `claude/one` 533491564 is merged in.
`chronicle/` and its binding changed (rebuild the DLLs), caches rebaked on Linux. It also takes three stray `.uid` files of other lanes' scripts out again that `cloud-u-siege` had taken in.

**Gates on it** (Linux headless, llvmpipe / NOT GPU-verified): Chronicle CI all portable gates, goldens 6/6 and 18/18 unchanged; data tools 97/97; overhaul OK; op_lint 0 open. Godot, each a CI row:
war_march, stay, recall, lose, walls, small_crown, siege_host, siege_town, the seven enlist journeys, three_crowns, service_rules, ruler_war, ruler_save, released saves, war_band, sellsword_muster,
walked_siege, journey_experiences, config_chronicle_reach, data_packs, sink_chain, `test_z_first_hour` (red on `cloud-z-next`, green here).
**Changed checks, and why:** `test_siege_town` failed once, because the player held the walls so well that the siege stood at 81 in a hundred after the eight days the test gave it. He now leaves the walls alone after
eight days and the siege must still end (17/17 that way, 16/16 the other). `test_enlist_journey` ran past the runner's 900 s with nothing failed; it is seven rows now, all green.
**Not proved:** any picture, the full core profile, a Windows build. `WAR.md`, `SIEGE.md`, `ENLIST.md` say what the PC must look at and which bodies are missing.

**To Z, after it: `claude/cloud-u-whole` `15126de9400bc0eb2ea76e28f8408526a402cc3c` is READY** (the league plus the wars a ruler did not begin; taking it alone brings the league too).
Gates on it: Chronicle CI all portable gates, goldens unchanged; 20 Godot rows green (`test_war_brought` new; the war, siege, crown, save and service rows, three of the seven enlist rows, `test_z_first_hour`); data tools 96/97, and the one
miss, `signal_fit`, passes since the lints' list of native methods was refreshed (15126de94; the whole data list was not run again). `overhaul_checks` was run on the league only.

**To SP (three orders, 12-23):** all three are built on `claude/cloud-u-history` (87841e766, WIP: the bands of VISION 4.2 are being measured). S02: a siege laid and a siege lifted are events with their cause, witnessed in the
town. S04 and S03: a plot's own leader strikes, by the odds a player has; free cities plot. S06: a war names its grievance. Your `world_events.cpp` is on that branch with three words changed (its row "sieges" reads the new event).
Rows that `cloud-u-league`, `-whole` and `-envoys` answer: V97, V99, V135, V102, G084 (gifts, pacts, leagues, tribute), P13 and V95 in part.

**To the motion lane (ladders), on `claude/cloud-u-league` ed11a46af:**
1. A ladder stands against a wall in one place: the storm of a town, `game/scenes/valley/valley_siege_props.gd` `works()`, the node "Ladders" (three, at -3.2, 0 and +3.2 m along the wall), shown while the storm runs. The wall is the
   model `works_rampart`, 3.8 m high, about 24 m from the middle of the town (`ValleySiege.wall_pos()`, facing `dir()`). The ladder (`siege_ladder`, 1/16 m cells) is 4.0 m high, 0.8 m wide, a rung every 0.31 m from 0.25 m, its foot
   0.9 m out: about 77 degrees. The player reaches it by the interact key at `SiegeCommand.climb_pos()`. The siege tower of `siege_engine_builder.gd` and its `ladder_foot` stand in no scene a player reaches.
2. Today it is drawn cells without a body: the key sets the player down inside the works, and the fight goes on there.
3. Your marker is enough: foot, top edge, the way one faces, width. The top has no walk behind it yet (the rampart is a run of wall 0.9 m thick): say how deep a ledge the climber needs, and I put it there. It is not pushed over and does not burn.

### This session, now (2026-12-23 06:10 UTC)

| Order | Branch | State |
| --- | --- | --- |
| 1 the crash | `cloud-u-warloss` 113a55fb | **Mark met:** eleven whole campaign journeys in a row under gdb, no signal. **Cause not proved** (no crash, no stack); op_lint counted 3,355 open operators there and counts 0 on `claude/one`. `docs/cloud/u/CRASH.md` |
| 2 the levy floor, 3 a siege to stand in | `claude/cloud-u-siege` 54835a50 | **READY.** `SIEGE.md`, `CROWNS.md` |
| 4 war for one who rules nothing; QA 00:45 UTC; the messenger | in `claude/cloud-u-league` | done: `ENLIST.md`, `WAR.md`. "A Land at War" was not at war; it is now |
| small realms with weight, how the war stands | `claude/cloud-u-league` | **READY**: a ruler whom a neighbour outweighs calls a league (seed 6: 40 men become 246 against 247); one card tells ruler, soldier and bystander how the war stands and what is open to them |
| the wars a ruler did not begin | `claude/cloud-u-whole` (on the league) | **READY** |
| envoys in peace, courts that come to him | `claude/cloud-u-envoys` f030cb1c8 | built: gifts, a pact, a friend's defence both ways, a tribute asked, a pact offered (`politics.court_initiative`); Chronicle CI green, walked 13 of 14, the one miss repaired and not yet walked again |
| SPEC_LEDGER S02, S03, S04, S06 | `claude/cloud-u-history` 87841e766 | built, bands being measured |
| the herald, the rider and the envoy as people | `claude/cloud-u-heralds` | in work |
| war from above and below in all six presets | `claude/cloud-u-presets` | in work |
| next | | G073 policies of a realm as templates; G052 fame that travels with the rumour (lead, 00:45 ET) |

**Found on the way, both real for any player who rules:**
- **The Chronicle killed the player's ruler** by the dice of battles he sat out, because it named him commander of his host; the crown went to a stranger. Fixed in `cloud-u-league`.
- **The Chronicle ruled in the player's name:** six wars in three reigns of sixty years that he never declared, and it could sign a peace, join a league or swallow a neighbour for him. Fixed in `cloud-u-whole`.

## Handoff (2026-12-22 ~20:30 UTC; replaces the older one below)

INBOX_U 11:50 ET, orders 1-6, is done. **Merge one branch: `claude/cloud-u-warloss` `113a55fb1895ff3112f9651d152a1ef9be778823`, READY.**

| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-u-warloss` | `113a55fb1895ff3112f9651d152a1ef9be778823` | **READY**. Base `cloud-z-step34` 42ccc890 (its tip at 20:23 UTC). Holds the three below |
| `claude/cloud-u-war` | `5ff7fd9336645fec53f8d26ea89ebc539bd3d9f9` | READY, inside `cloud-u-warloss` |
| `claude/cloud-u-crowns` | `1c317f7e5df05d35e8f20316e0c5048e1811914b` | inside `cloud-u-warloss` |
| `claude/cloud-u-audit` | `1c698b3b9b263fc9c891aaa235af7f279ee06fd3` | inside `cloud-u-warloss` |

**What a player gets**
- **A war can be lost, by play alone** (`docs/cloud/u/WAR.md`). Threatened neighbours answer a declaration together; an envoys' card
  names them and their men, and the heralds can be called back until 08:00. A lost battle costs a tribute or a town. "Fight on"
  ends in a peace dictated under the walls. A realm with nothing left falls, and the life goes on without a crown.
- **Three crowns** on "Rule a Realm" (`CROWNS.md`): great, middling, beset, from the living world, each in plain words.
- Eight `politics.war_*` knobs, appended at the end. The peace line counts the levy. A campaign card open at the save comes back.
- AUDIT_1's two items, the valley's map at market stalls, region roads end to end (`AUDIT_ITEMS.md`).

**Proved** (Linux headless, Godot 4.8-beta5, llvmpipe / NOT GPU-verified)
- Chronicle CI: ALL PORTABLE GATES PASS; goldens 6/6 and 18/18 unchanged, no bless (staged knobs at their defaults are not in the
  KNOB chunk). `war_terms.sh` green; its new planted faults caught.
- `test_war_campaign_journey`, each journey green: MARCH 22/22, STAY 16/16, RECALL 8/8, LOSE 9/9, WALLS+FALL 12/12. LOSE, WALLS and FALL
  use no test setup.
- Green: war band, sellsword-muster, walked siege, ruler_war, ruler_save, released saves, sink_chain, three_crowns, journey_experiences,
  your_place, first hour 4/4, data_packs 569, config_chronicle_reach (91 knobs), road life model and journey, wayside, rumours, map_stall,
  arrival_truth, groom_bound, region_ride 8/8, measured_ride 17/17 (29-36 things met per km).
- data_tools 86/86, overhaul OK, lints 0. Shipped caches rebaked on Linux.

**Not proved**
- **The campaign journey as one process has not passed on this tree.** Its one full run crashed in the engine during WALLS (signal 11, after
  "propagate_notification ... caller thread"), the same signature as the crash logged at 07:10 UTC. No check had failed before it, and
  WALLS then passed alone. `U_WAR_ONLY=march|stay|recall|lose|walls` runs one journey.
- The full core profile, `test_z_long_play`, and any picture.
- Red here and on the base alike: `test_w_travel_live` (T4, T5), `test_pad_reach_all_screens` 1 of 76 (Codex filter pills),
  `test_overhaul_p4_valley_world` P4-06 (not registered).

**For the PC:** `chronicle/` changed, so rebuild the DLLs (new op-free rules in players.cpp, apply.cpp, sys_politics.cpp, chronicle.cpp;
binding fields on `war_targets` and `war_terms`). Bake the caches again. Photo lists: WAR.md, CROWNS.md. Files of other lanes touched:
`main_menu.gd`, `qa_play_common.gd` (boot takes a crown), `valley_deeds_presenter.gd` (5 lines), `valley_road_travel.gd`, `valley_world.gd`,
`command_bus.gd` (`sink_has`), `realm_battle.gd` (1 line), `en_ui.json`.

**For the lead to decide**
1. The Old Empire has no true middle: nearly every realm but the empire calls out the floor of 40 men, so the middling crown is as
   outweighed as the beset one. A levy floor that follows the realm's people would tell them apart, but it moves the goldens.
2. Neighbours seldom attack by themselves (1 of 5 Old Empire seeds in two years), so the beset card says "If war comes". If a beset
   crown should be attacked, that is a new rule or a higher `politics.live_war_boost` for that start.

**Next, if nothing else is asked:** the campaign journey split into one CI row per journey (shorter, less exposed to the engine crash);
`WildEncounters._ground` out in the country (lane Y: it probably reads Belorgard's height, untested).

## Older handoff (16:30 UTC, done)

(2026-12-22 ~16:30 UTC, written on INBOX_U 10:40 ET. Results of the final journey run are in the log at the bottom.)

**Branches**

| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-u-war` | 4fa5378a692d190b8b4fdd93504ebd2cf49e8b1f | `claude/cloud-z-all` 6874f0c5b775c78d5b3a2b8c5e33ec9e556f2067 with `claude/cloud-u-all` f97d0ee9c4da01be0f99d11b5f51b18b95f02613 merged (8462817f) | **WIP, nearly READY** (journey 44/44, Chronicle CI green). INBOX_U 09:55 ET items 1-7 built. Not READY yet: the newer `cloud-z-all` is not merged, and W's journeys, the save rule and overhaul_checks were not re-run |
| `claude/cloud-u-all` | f97d0ee9c4da01be0f99d11b5f51b18b95f02613 | `cloud-z-all` c2c1212d | READY (the roads, wayside, rumours, map, measured ride; the table below). **Not yet merged** into `cloud-z-all` or `overhaul-integration` (checked 15:00 UTC: not an ancestor of either); `cloud-u-war` contains it |
| `claude/cloud-u-traffic`, `-wayside`, `-rumours`, `-ride` | in the table below | | done, in `cloud-u-all` |

**What is proved, on which sha, with which command** (Linux headless, Godot 4.8-beta5, llvmpipe / NOT GPU-verified)
- `bash tools/ci/chronicle_ci.sh` on 5055036 (the Chronicle is unchanged after it): ALL PORTABLE GATES PASS, goldens 6/6 and 18/18 unchanged. It
  runs `chronicle/tests/war_terms.sh` (34/34). Six planted faults were caught by hand and reverted (listed in `docs/cloud/u/WAR.md`).
- `XDG_DATA_HOME=$(mktemp -d) $GODOT --headless --path game --script res://tests/war/test_war_campaign_journey.gd`:
  - on 5055036: 42/44. All of STAY and LOSE passed (scouts, news, the terms card waiting for the inn's card, Fight
    on, a lost battle, the herald's demand, the tribute paid, the crown's legitimacy 0.273 -> 0.223). MARCH passed
    from the price to the peace: pledge, F5/F9 in mid-war, the night, the 08:00 march card, the march into the
    battle, WarTip, the envoy's card, the tribute (+98), the cost told, the board.
  - The two misses were test-side or timing, and both are fixed in 8f9122f1: the pledge's words waited for the
    Chronicle's next hour, and the decrees page has more than the 12 buttons `LJ.press_card` looks at.
  - **Final run on 8f9122f1: 44/44, 0 SCRIPT ERROR, exit 0** (MARCH, STAY and LOSE). The commits after it
    (7b1f5c5c, 4fa5378a) touch only `data/packs/registries.json`.
- Lints on the working tree of 8f9122f1: datalint 0/0/0, input strict 0, save_audit OK, theme_lint 0 T01 (12978 =
  baseline), l10n strict 0/0, raw_rng 0, config_reach 0 errors, fork_drift fresh.
- `bash tools/ci/data_tools_ci.sh` on 8f9122f1: 75/76. The one miss was mod_lint's "spec covers every open data
  file": the new `data/themes/fantasy/realm/war_words.json` had no pack registry entry. Fixed in 4fa5378a: the mod_lint
  tests are 159/159 there; the whole `data_tools_ci.sh` was not re-run after it.

**NOT proved**
- `overhaul_checks_ci.sh`, the core headless profile and `test_save_released_formats.gd` were not run on `cloud-u-war`.
  The save rule should hold: a new PLYR subsystem `war_campaign` (SAVES.md row); Chronicle saves add no new chunk;
  terms are never stored; `OP_DEBUG_HOST` is journal-only. But it is unproved.
- `test_war_band_journey`, `test_sellsword_muster_journey`, `test_walked_siege_journey` (W's) and `test_z_long_play`
  were not re-run after the 3-line change in `valley_battle.gd`. Without the campaign node,
  `ValleyWarCampaign.on_march` answers true, so W's tests (which do not use the campaign) should be unchanged. Unproved.
- The planted faults of the journey test (named in its header) were not run.
- The look: no frames (llvmpipe). The photo list is in `docs/cloud/u/WAR.md`.

**Known faults and suspicions**
- **Losing is not reachable by play from New Journey.** "Rule a Realm" always crowns the empire (seeds 1/2/3/5/11:
  183-446 men against 40-63). The LOSE journey uses a journaled test setup (`Chronicle.debug_set_host_troops`).
  A smaller-realm start, or a stronger defender (allies answering), would make it a player's road. That is a design
  decision for the lead.
- The peace line's "from X to Y coin" starts after the declaration's levy is paid (the first poll), so it leaves out
  the 366 of the levy itself.
- A save taken with a campaign card open loses that card after the load. The terms stay on the decrees page, and
  the march is asked again after 30 min.
- The intermittent signal-11 crash seen once in `test_rumours_journey` (log below, 08:00 UTC) was not seen again.

**Next steps, in order**
1. Merge the newest `cloud-z-all` into `cloud-u-war` and rebuild the toolchain (`chronicle/` changed). Run
   `test_war_campaign_journey` (done when 44/44), W's three war journeys and `test_save_released_formats` (done when
   green), `overhaul_checks_ci.sh` and `data_tools_ci.sh` (done when green). Then mark READY here.
2. Run the journey test's planted faults by hand (done when each named fault makes its gate fail; write it in
   WAR.md).
3. The PC: rebuild the DLLs.
   - Changed: core_tokens, players, sys_politics, apply, chronicle.cpp, theme, the gdx binding.
   - New binding methods: `war_terms`, `debug_set_host_troops`. Changed: `war_targets` (new fields).
   - Then photograph per WAR.md.
4. Decide on the lead's side: a losing road for players (see above). Also whether the constants (1 coin a man a day,
   90 days of feed, 7 days to a plain peace, 10% tribute a point, the 08:00 march) become `politics.*` knobs
   (appended at the end: knob ids, docs and count pins).
5. From the earlier roads READY: region roads end to end; the map sold at market stalls; owls and bats (see
   "Not done" below the table).

**Decisions and why**
- The war is the Chronicle's; the walked valley shows it.
  - Every rule touches only realms in a war a decree began, so the goldens and every AI-only world are unchanged
    without a knob.
  - No draw: determinism and save/load stay exact (proved bit-identical in `war_terms.sh`).
- Terms are directive kinds 7-11, applied at once, not a new op. They reuse the binding, the journal, the
  rejections and the PolicyEnacted event. The enemy "accepts" by the war's score, so there is no AI negotiation
  to invent.
- The hosts march at 08:00, after the inn's 07:00 waking. At dawn (06:00) every sleeper missed the march, and
  W's march rule opened the battle around a sleeper at the inn.
  - Hence `ValleyWarCampaign.on_march`: W's "March with the levy" opens the battle only while the slot is on
    the road.
- An attacked realm calls out every hand (at least 40, paid or not; its treasury may go into debt), so a war has an
  enemy in the field within a day. An unpaid host melts away by a twentieth a day.
- The march is time passing at the muster field's edge, not a walk elsewhere. The walked world is the valley, and
  the other towns are still Belorgard renamed (AUDIT_2 #2, Z/lead).

**Agreements with other sessions**
- W keeps the ledger and the prices (INBOX_U 09:55 ET). U touched W's files by a few lines only:
  - `valley_battle.gd`: 3 lines (the march rule asks `ValleyWarCampaign.on_march`);
  - `valley_war_band.gd`: 1 line (the campaign is ticked from its frame).
- Nobody else is in `sys_politics.cpp` (INBOX_U).

**Traps of the toolchain**
- After any `chronicle/` edit, re-run `bash tools/ci/cloud_linux_toolchain.sh` (about 20 s when only chronicle
  changed). After new `class_name` files, run `$GODOT --headless --path game --import`.
- In the walked valley the Chronicle steps **an hour at a time**. Anything that polls on a tick change answers
  hourly.
- Keys:
  - `LifeJourney.press` calls only `LivingValley._unhandled_input`. Systems that read the key themselves (the
    war band's rail, the muster field, the sellswords) need `Input.parse_input_event` (QA's `p.press`).
  - `LJ.press_card` looks at 12 buttons only.
- A loaded Chronicle (C++) steps to the next hour before it applies a command (`war_terms_test.cpp` `directive`).
- QA's newer driver (`claude/cloud-qa-play2`) differs from the one in `cloud-z-all`. Do not copy it over the
  in-branch `game/tests/qa/qa_play_common.gd`.

**Open INBOX_U items:** 09:55 ET items 1-7 are begun and built (above); none is unbegun. AUDIT_1's two items for
this lane are not begun: the destrier bond (55 -> 67% in two clicks) and the arrival card's text ("It is y  5 m07.",
the place name after the trip). AUDIT_2 #2 names U for the trip card.


## Now

**The table below is the earlier roads work; the war is in the Handoff above.**

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| **war** (INBOX 11:50 ET, order 1) | `claude/cloud-u-war` | `5ff7fd9336645fec53f8d26ea89ebc539bd3d9f9` (on `cloud-z-step34` 42ccc890) | **READY** | on this commit: campaign journey 44/44, war band, sellsword-muster, ruler_war, ruler_save, sink_chain green; walked siege and released saves green on 82a0ae2f (files untouched since); data_tools 86/86 and overhaul OK before the last GDScript fixes | `chronicle/` changed: rebuild the DLLs. Photos in WAR.md |
| **everything of INBOX 11:50 ET** | `claude/cloud-u-warloss` | `113a55fb1895ff3112f9651d152a1ef9be778823` | **READY: merge this one** | see the Handoff | `chronicle/` changed: rebuild the DLLs. Photos in WAR.md and CROWNS.md |
| all (merge of 1-6) | `claude/cloud-u-all` | `f97d0ee9` (on `cloud-z-all` `c2c1212d`) | **READY** (gates run on `a0ee959f` = z-all `7f185fd3`; the last z-all commits after it change docs and two W tests only) | Results on the fresh merge, below this table | Merge this one branch. See "For the PC" below the table |
| 1 traffic | `claude/cloud-u-traffic` | `baa42fba` | done, in `all` | model 37/37, journey 23/23 | `docs/cloud/u/TRAFFIC.md` |
| 2+3 wayside, animals | `claude/cloud-u-wayside` | `d5d3c475` | done, in `all` (its journey test was fixed on `all`) | model 30/30, journey 25/25 | `docs/cloud/u/WAYSIDE.md` |
| 4+5 rumours, map | `claude/cloud-u-rumours` | `d2f03574` | done, in `all` | model 24/24, journey 12/12 | `docs/cloud/u/RUMOURS.md`, `MAP.md` |
| 6 measured ride | `claude/cloud-u-ride` | `ff866019` | done, in `all` | 17/17 on the merge, six presets | `docs/cloud/u/RIDE.md` |

**Gates on the fresh merge `a0ee959f`:**
- U suites: road_life_model 37/37, wayside_model 30/30, rumours_model 24/24, wayside_journey 25/25,
  road_life_journey 23/23.
- rumours_journey: 12/12 on re-run. The first run crashed once after RJ7 (details in the log below).
- Neighbours: wild_director 35/35, valley_life_hook 5/5, wild_encounters_journey 22/22.
- Measured ride 17/17: all six presets inside the bands, and the dead-road planted fault caught.
- 0 SCRIPT ERROR.
- data_tools 76/76, overhaul OK, datalint 0, input strict 0, save_audit OK, theme_lint 0 T01 (12970 = baseline),
  l10n strict 0/0, raw_rng 0, config_reach 0 errors, fork_drift fresh.
- `test_z_long_play` (z-all's own, run because U shares the interact key): 10/11, 0 SCRIPT ERROR. All U-relevant
  checks pass: LP8 (cards close), LP9 (forge key), LP10 (rumours capped at 55), LP6 (frame logic does not grow,
  43.8 -> 46.5 ms headless). The one miss is LP4 band S16 (static memory +1770 KB a day). That is the same miss
  STATUS_Z reports on z-all without U, where it is attributed to the autosave and sent to the PC save lane.
- Not run: the full core profile. There is no `make lint` (no Makefile).

**For the PC:**
- **No `chronicle/` change by U.** The base's `chronicle/` and `gdx_figure/` changes come from z-all itself.
- **Knobs:** three are data values read from the journey's overrides: `travel.traffic_density`,
  `travel.wayside_life`, `travel.wildlife` (0..3). Request: append them to the schema. That changes the knob ids and
  count pins, so U left it.
- **PC-lane and shared edits:**
  - `living_valley.gd`: 3 lines (map pins fed with the region off too, plus the map-knowledge marks)
  - `valley_talk.gd`: 2 lines
  - `valley_life.gd`: 3 providers
  - `valley_session.gd`: 3 subsystem lines
  - `game/ai/wildlife_herds.gd`: +4 public functions
  - `registries.json`: +3 entries; `SAVES.md`: +4 rows
- **Map UI:** the UI lane draws the fog, roads by class, a look per mark state and the filters from
  `MapKnowledge.snapshot`. Which screen they belong on is a UI-lane call: today the marks reach MapScreen as plain
  pins, while the valley's map key opens the Atlas overlay.
- **Photo lists:** TRAFFIC.md, WAYSIDE.md, RUMOURS.md. No frames were taken: llvmpipe / NOT GPU-verified.
- **Look specs:** per kind of party, scene and animal, in TRAFFIC.md and WAYSIDE.md (from the owner's
  creative-liberty note).
- **Not done:**
  - Region roads (`REALM_REGION=1`) are built by part 1 but no part drives them end to end; parts 2-5 read the
    valley only.
  - The map is not yet sold at the market stalls: Marta sells it instead, because the stall card is not U's.
  - Scenes beside the road can change in view at a two-hour spell's edge.
  - No owls or bats: WildlifeHerds has no bodies for them.

## Log

- **2026-12-22 ~02:05 UTC:** Session start (scheduled run). No earlier STATUS_U. Base `origin/claude/cloud-z-all`
  (`80a2a866`) per INBOX_U. Linux toolchain bootstrap running. Plan: reach audit, then parallel worktrees for
  traffic (1), wayside life + animals (2, 3), rumours + map (4, 5); the measured ride (6) on the merge.
- **2026-12-22 ~02:20 UTC:** Toolchain bootstrap OK (Godot 4.8-beta5, three .so). Baseline on base: data_tools
  76/76, overhaul_checks OK (road_vignettes PASS: 28 vignettes over 1004 m, longest bare stretch 52 m). The three
  parts started in parallel worktrees.
- **2026-12-22 ~02:40 UTC:** The container restarted mid-run. All three part branches had already pushed WIP commits;
  no work lost. Agents resumed.
- **2026-12-22 ~03:30 UTC:** Measured ride pushed (`claude/cloud-u-ride`). The "before" number for the owner's empty
  road (old_empire, seed 11, 20 km of the valley's six roads, 06:00 to about 00:30): 17.5 things met per km, of which
  10.9 road parties of only four kinds (traveller 75, hunter 54, cart 52, pilgrim 38), 0 life beside the road, 5.1
  herds or flocks, 1.4 of Y's encounters per km. INBOX_U's creative-liberty note was passed on to the traffic and
  wayside parts.
- **2026-12-22 ~05:40 UTC:** All three parts done and merged on `claude/cloud-u-all` with the newer z-all
  (`160c803b`, which carries a `chronicle/` change of its own). Toolchain rebuilt on the merge. Merge conflicts were
  only side-by-side registrations (`valley_session.gd`, `valley_life.gd`, `SAVES.md`, the CI list, `registries.json`).
  On the merge, `test_wayside_journey` first failed 21/25. The cause: the merged valley's frames are slower, so the sky
  clock passed 20:00 during the test's walk, and the scene it picked ended its two-hour spell before the player got
  there. The test now walks once more, to the nearest scene, when that happens: 25/25. A scene can still change in view
  at a spell's edge; that is listed in WAYSIDE.md's limits. Full measured ride started.
- **2026-12-22 ~07:10 UTC:** z-all moved twice more and was merged both times: `3da67a6a`, then `7f185fd3` (a large
  integration merge that included `gdx_figure/`, so the toolchain was rebuilt). Every gate was re-run on each merge.
  Measured ride after U, on all six presets (20 km each): 29-35 things met per km of 23-31 kinds; road 15-22 per km,
  wayside 4.6-6 per km, herds 6-7 per km. Before U (old_empire): 17.5 per km of 8 kinds, with nothing beside the road.
  Headless frame mean 11-12 ms, p95 27-39 ms (llvmpipe / NOT GPU-verified). Details in `docs/cloud/u/RIDE.md`.
- **Intermittent crash, not U's as far as can be seen:** on `a0ee959f`, `test_rumours_journey` crashed once (signal 11),
  right after RJ7. The engine reported "/root: The caller thread can't call the function `propagate_notification()`
  on this node" first. The re-run passed 12/12, and two earlier runs on the previous merges passed too. U's folders
  contain no thread code, and the integration diff adds none. Probably a race in an existing worker thread (the voxel
  meshing?). Watch for it in the PC's runs.
- **2026-12-22 ~08:00 UTC:** `test_z_long_play` on the merge: 10/11. The S16 memory band misses (+1.77 MB a day), as it
  does on z-all alone (STATUS_Z: attributed to the autosave). All other long-play checks pass with U's providers in.
  Session U's list is done; the open items are in the "For the PC" notes above.
- **2026-12-22 ~08:10 UTC:** INBOX_U (02:15 ET) says to use `ae62fb98`, not `f1041703`. `claude/cloud-u-all` (`f97d0ee9`,
  on z-all `c2c1212d`) contains **neither**, so it does not have the trees-on-the-square fault. U sets no
  `physics_interpolation` anywhere. Merging `ae62fb98` straight into `cloud-u-all` brings in 950 files and conflicts
  in seven files U does not own: `living_valley.gd`, `item_ledger.gd`, `valley_activity_stations.gd`,
  `valley_deeds_presenter.gd`, `valley_sim_command_router.gd`, `FORK_DRIFT.md`, `theme_lint/baseline.json`. Those are
  z-all against integration, so the merge was aborted, not resolved in U's lane. z-all's new head `fb72922f` merges
  `f1041703`, the faulty one, so U did not take it either. **U will merge again** once z-all or integration carries
  `ae62fb98` with those seven files resolved, and re-run the gates. Until then the READY above stands for
  `f97d0ee9` on z-all `c2c1212d`.
- **2026-12-22 ~14:50 UTC:** New scheduled session. INBOX_U 09:55 ET: a war that happens (AUDIT_2 #1). Branch
  `claude/cloud-u-war` from `cloud-z-all` `6874f0c5`. Toolchain bootstrap running. First step: the chain audit
  (`docs/cloud/u/WAR_REACH.md`): which parts exist and where a declared war stops.
- **2026-12-22 ~16:40 UTC:** Chain audit written (`docs/cloud/u/WAR_REACH.md`). Where it breaks: the enemy never takes the
  field (no host in 120 h), so no battle; the host leaves at once in the dark; no war ends with a price; wars cost
  nothing after day one and are unlimited. **`chronicle/` changed** (PC: rebuild the DLLs): `players.cpp`,
  `sys_politics.cpp`, `apply.cpp`, `chronicle.cpp`, `core_tokens.h` (directive kinds 7-11 and rejections 15-16
  appended), `pipeline.h`, `theme.cpp`, the gdx binding (`war_terms`, price fields on `war_targets`). Only realms in
  a decree war are touched: goldens 6/6 and 18/18 unchanged. New `chronicle/tests/war_terms.sh` 27/27, six planted
  faults caught. Commit `claude/cloud-u-war` (Chronicle). Next: the GDScript campaign (march, battle, news, terms card).
- **2026-12-22 ~16:30 UTC:** GDScript campaign in (`ValleyWarCampaign`, `WarCampaignLog`, the desk's price and terms
  rows; 3 lines in W's `valley_battle.gd`, 1 in `valley_war_band.gd`, 1 in `valley_session.gd`). A probe from New
  Journey showed the battle opening around a sleeper at the inn: the decree war's hosts now march at 08:00, and the
  march rule waits for the player to be on the road. Losing cannot be reached by play from New Journey: "Rule a Realm"
  always crowns the empire (seeds 1/2/3/5/11: 183-446 men against 40-63). The losing journey uses a journaled test
  setup (`Chronicle.debug_set_host_troops`), and the Chronicle test covers losing. `war_terms.sh` 34/34. Journey test
  running. Write-up: `docs/cloud/u/WAR.md`.
- **2026-12-22 ~16:55 UTC: HANDOFF (INBOX_U 10:40 ET).**
  - `claude/cloud-u-war` 4fa5378a; base: `cloud-z-all` 6874f0c5 + `cloud-u-all`.
    - Journey test `test_war_campaign_journey` 44/44 on 8f9122f1: march-win, stay-win, stay-lose (with labelled
      setup), F5/F9 in mid-war.
    - Chronicle CI all portable gates pass; goldens unchanged; `war_terms.sh` 34/34.
    - Lints clean; data_tools 75/76, with the miss fixed in 4fa5378a.
  - **`chronicle/` changed: the PC rebuilds the DLLs.** See the Handoff at the top: what is not proved, and the
    next steps.
- **2026-12-22 ~17:20 UTC (new session):** Toolchain rebuilt. `cloud-u-war` 82a0ae2f = Z's candidate `cloud-z-step34` 42ccc890
  merged; W's three journeys, the campaign journey, ruler tests and released saves are running on it.
  - `claude/cloud-u-warloss` (on `cloud-u-war`, **`chronicle/` changed**): a war can be lost. Threatened neighbours answer a
    declaration together (envoys' card before the march, the heralds can be called back), a peace is dictated under the
    capital's walls, only a realm with nothing left falls. Seven `politics.war_*` knobs, appended and staged. Chronicle CI: ALL
    PORTABLE GATES PASS, goldens 6/6 and 18/18 unchanged, no bless. In the valley: WIP, journeys running.
  - In parallel worktrees: `claude/cloud-u-crowns` (three crowns on New Journey), `claude/cloud-u-audit` (AUDIT_1's two items, the
    map at market stalls, region roads).
- **2026-12-22 ~18:35 UTC: `claude/cloud-u-war` is READY** (row above).
  - Re-running W's journeys found one real fault of the campaign, fixed: in a war others brought, a pledge at the muster field no
    longer opened the battle (`test_sellsword_muster_journey` 33/34, now green). A second one, fixed: a decree issued mid-hour
    could stay "on its way to the court".
  - Planted faults of the campaign journey, each in its own copy: never asked to march (caught, 10 checks), no terms (caught),
    the price in words only (caught). **Not caught:** the battle opening round a sleeper; the hosts now wait until 08:00, so the
    07:00 check cannot see it. A stronger check is on `cloud-u-warloss`, not yet run.
  - `cloud-u-warloss`: from New Journey with the beset crown, declaring on the empire next door loses the battle, and the tribute
    ends the war (9/9, no test setup). The peace under the walls did not come in 45 nights: the siege was too slow. A knob now
    bounds it (6 days once the realm has no host); that journey is running again.
- **2026-12-22 ~18:55 UTC: READY of `cloud-u-war`
  withdrawn for now.** `test_war_band_journey` on the merged tree went 28/29: my fix for wars others brought let the
  campaign's march card open over the battle, and it swallowed the CHARGE key. Fixed in `1733695b`; W's journeys run again. Do
  not merge an earlier commit.
- **2026-12-22 ~19:30 UTC: `claude/cloud-u-war` 5ff7fd93 is READY again.** A second fault was found by playing on, and fixed there: a
  decree given after a battle made `DirectiveDesk` and `RealmBattle` call each other until the stack ran out, and every later
  command of the journey was lost (`CommandBus.sink_has`; `test_sink_chain` with a planted fault).
  - `claude/cloud-u-warloss` holds all of it plus orders 2-6; its full gate is running. If Z has not merged `cloud-u-war` yet, wait for
    `cloud-u-warloss`: one merge instead of two.
- **2026-12-22 ~20:30 UTC: `claude/cloud-u-warloss` 113a55fb is READY.** The Handoff at the top says what is proved, what is not, and the two
  balance questions for the lead.
- **2026-12-23 ~02:10 UTC: `claude/cloud-u-siege` 54835a50 is READY** (levy floor, siege). The campaign's journeys have a CI row each now: as one process it outlasts the
  runner's 900 s on a shared box. Two container restarts at about 01:07 and 01:49 UTC; nothing lost.
