# Result 1224_011458_one-playtest3_f (final, 02:11 UTC, by GT3)
- branch: claude/pc-playtest3 @ 647215013; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The ten suites on 64721501 are green. Red are only six gates of data_tools (below), and test_enlist_serve stood still once.**

**test_enlist_serve: the first run was cut at 1500 s, the second is 23 of 23.** The first was green in every row up to "the serjeant's roll has him so" and then waited at the inn for the second drum. The last line in the log is "no time passed at the inn (d1277 07:02 (+16h02))", offered only wait_hour, wait_dusk, leave; after it nothing was printed for 20 minutes, with one core busy. That line is printed once for each reason, so the log does not show whether the clock stood still or ran on slowly. The same scene is green in test_enlist_journey (94 of 94) on this sha, and the suite took 327 s on 5ab9c11b. If no time passes, the test's own `_wait` has no way out, which would fit, but is not proved. One of two runs here; it says nothing yet about what a player would meet.

**data_tools on 64721501: 93 of 99 gates. The six red ones have four causes. All four are on 5ab9c11b too, none on the trunk 5db69a54: they came with the playtest branch before its last commits, and none of them is a fault in the running game.**

| gate | cause | mend |
|---|---|---|
| fork_drift doc check | docs/FORK_DRIFT.md is stale (2089 files scanned, 2078 in the page; one more name drifts) | `python3 tools/fork_drift/fork_drift.py --write-doc docs/FORK_DRIFT.md` |
| voice_lint check | game/ui/strings/en_ui.json:2985 "screen.map.stand": "WHERE YOU STAND" (832dc3fa, 23 Dec 10:26 ET), all capitals | sentence case, or the page's own marker for an exception |
| copy_write_lint, tests and check | **game/tests/ui/test_compass_goal.gd:347** (1d333c48): `(fog["fog"] as PackedByteArray).fill(0)` fills a copy that is thrown away. The test is not weakened by it: the lines after it put a blank fog in its place | delete the line, it does nothing |
| l10n_lint tests and key_usage | 28 keys of the map page are in use now and still on the list of unused ones | take them off the list |

The 28 keys: screen.map.btn_add_pin screen.map.btn_del_pin screen.map.btn_ferry screen.map.btn_travel screen.map.charted_year screen.map.ferry_night screen.map.ferry_open screen.map.ferry_siege screen.map.ferry_storm screen.map.hops_count screen.map.layer_political screen.map.layer_provinces screen.map.layer_terrain screen.map.mode_local screen.map.mode_world screen.map.mp_vote_wait screen.map.pin_count screen.map.route_danger screen.map.route_distance screen.map.route_eta screen.map.route_fare screen.map.rumour_confidence screen.map.sec_alerts screen.map.sec_inspector screen.map.sec_legend screen.map.tab_label screen.map.title_local screen.map.title_world 

10 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_accessibility_live_reach, test_enlist_absent, test_enlist_fell, test_enlist_journey, test_enlist_serve.run2, test_items_valley_live, test_valley_deeds_live, test_war_brought

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1055 | 2.1 | 3 |
| test_accessibility_live_reach | PASS | 131 | 3.1 | 2 |
| test_enlist_absent | PASS | 173 | 3.3 | 2 |
| test_enlist_fell | PASS | 226 | 3.3 | 2 |
| test_enlist_journey | PASS | 1363 | 3.7 | 2 |
| test_enlist_serve | **guard** | 1500 | 3.6 | 2 |
| test_enlist_serve.run2 | PASS | 391 | 3.6 | 2 |
| test_items_valley_live | PASS | 178 | 3.3 | 2 |
| test_m6_integrated | PASS | 41 | 2.1 | 3 |
| test_ui_safe_zone | PASS | 46 | 2.4 | 3 |
| test_valley_deeds_live | PASS | 108 | 3.2 | 2 |
| test_war_brought | PASS | 364 | 3.5 | 2 |

data_tools:
```
-- FAIL: fork_drift doc check (--no-git) (6 s)
-- FAIL: voice_lint check (VOICE.md 7: no new findings per file) (8 s)
=================================== FAILURES ===================================
copy_write_lint: FAIL, 1
FAILED tools/copy_write_lint/tests/test_copy_write_lint.py::test_the_game_is_clean
-- FAIL: copy_write_lint tests (3 s)
copy_write_lint: FAIL, 1
-- FAIL: copy_write_lint check (no write lost in a cast) (3 s)
=================================== FAILURES ===================================
FAILED tools/l10n_lint/tests/test_key_usage.py::test_repo_is_clean - Assertio...
-- FAIL: l10n_lint tests (9 s)
-- FAIL: l10n key_usage (B9: every en_ui key used or allow-listed) (2 s)
FAILED: fork_drift doc check (--no-git)
FAILED: voice_lint check (VOICE.md 7: no new findings per file)
FAILED: copy_write_lint tests
FAILED: copy_write_lint check (no write lost in a cast)
FAILED: l10n_lint tests
FAILED: l10n key_usage (B9: every en_ui key used or allow-listed)
```

test_enlist_serve:
```
PASS [DRUM] the card names both hosts, what is asked, and what staying away costs  (The drum beats: fall in / the Empire of Pellormar against the Kingdom of Caeliias / Leave / Your company goes to relieve the men in the siege lines. You fall in now and walk out by the road; the garrison comes out at the trenches most nights. You stand in the line until it is thrown back or you are. Leaving it whil
PASS [MARCH] he falls in: the campaign's own march with the realm's host  ({ "t": 1838520, "slot": 0, "kind": "called", "text": "You fall in with the host of the Empire of Pellormar." })
PASS [SAVE] F5/F9 on the road: marching again with the same host, from the same hour  ({ "army": 432345564227567748, "enemy": 0, "need_h": 3, "town": 216172782113783848 }; hour 1838520 -> 1838700)
PASS [BATTLE] the hours pass on the road and the battle opens around him  (campaign: [{ "t": 1838340, "slot": 0, "kind": "marched", "text": "The host of the Empire of Pellormar marches out of Ulodor by the road toward Keliawyn, 49 men under the banners." }, { "t": 1838340, "slot": 0, "kind": "battle", "text": "News of the battle: the host of the Empire of Pellormar beat the Kingdom of Caeliias. Ou
PASS [BATTLE] fought to its end (a sally at the siege lines, or a field the Chronicle takes)  ({ "seq": 2, "local": true, "why": "service_sally", "outcome": "ours", "n": [6, 6], "lost": [0, 3], "player_kills": 3, "band_kills": 0, "text": "The sally is thrown back through the gate.", "ok": true })
  after the battle: After the battle / the Empire of Pellormar / Leave / The field is ours. You stood in the line to the end. The captain counts 1 of theirs to you and your file. You are made file-leader: 15 copper a day, and 2 men take their orders from you. The serjeant pays on the drumhead: 10 copper. /  /  / Go home /  / 
PASS [LINE] a card reckons the day: a battle stood, and marks for it and for what WarTip counted  (marks 4 battles 1 kills 1; tip { "outcome": 2, "lost_theirs": 1, "cap": 1, "excess": 2, "standing": 1.05, "cap_frac": 0.105, "capped": true, "by_player": 3, "raw_outcome": 0, "raw_lost_theirs": 3 })
PASS [PAY] the serjeant pays on the drumhead what was owed, into the one purse, or says it is late  (owed before 0, purse 245 -> 255, owed now 0)
PASS [REGARD] the realm thinks better of him for it  (0 -> 81)
PASS [RISE] made file-leader for what he did in the line: a higher wage  (rank 1 after 1 battles, 4 marks)
PASS [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Tilda Crane, for the Empire of Pellormar / Leave / "File-leader in the host of the Empire of Pellormar, until day 1283," Serjeant Tilda Crane reads from the roll. At war with the Kingdom of Caeliias. Its host, 49 strong, lies before Keliawyn, 1.6 km from here; the drum calls companies to the lines. / Your rank / File-l
  .. no time passed at the inn (d1277 07:02 (+16h02)): { "ok": false, "id": "sleep" } | You wait 1 h. It is 18:16. | offered ["wait_hour", "wait_dusk", "leave"]
```
