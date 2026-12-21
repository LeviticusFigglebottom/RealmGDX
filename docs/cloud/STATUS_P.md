# STATUS P (cloud lead P: town voices and long-play soak)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1 Crisis barks and dialogue | `claude/cloud-p-voices` | 77109baa | GATES RUNNING (core profile) | test_town_talk 41/41, test_valley_town_voices 18/18, dialogue/people/talk/inn suites 16/17 (the 1 is test_crime_chain, pre-existing, part 4), test_m10_second_theme_gate 29/29, data_tools_ci 70/70, overhaul_checks_ci OK (report-only), raw_rng 0, theme_lint 0 T01 (13067), l10n 0/0, input 0, datalint 0, save_audit OK, fork_drift fresh | TextGrammar now also loads a theme pack's own grammar (`game/themes/<theme>/data/dialogue/*.json`); new registry `themes.dialogue.town` in data/packs/registries.json |
| 2 People act on the crisis | `claude/cloud-p-acts` | - | STARTED | - | - |
| 3 Long-play soak of the walked valley | `claude/cloud-p-soak` | - | STARTED | - | - |
| 4 test_crime_chain and TM04 | `claude/cloud-p-oldfails` | 80bd9b53 | READY (based on stage3 032c6256, unchanged) | test_crime_chain 50/50, test_first_ten_minutes 9/9, test_opening_g32_scene_gate 28/28, test_followups pass, --only crime/people/slice_ws2/inn/opening 15/16 (the 1 = test_ws5b_people_save 'BYTE-EXACT: the Crime page', fails the same on clean stage3), data_tools_ci 70/70, overhaul OK, input 0, theme_lint 0 T01, fork_drift fresh; test_grand_full_game_e2e not run | Tobble's inn seat moves back 0.3 m (x 222.5) so needs a GPU look at the first inn frame; arrival pillar 4 (dark_poi_verified) can now pass in the live game |

Base: `origin/claude/duet-stage3` (032c6256); `origin/claude/overhaul-integration` does not contain it yet.

## Log

### 2026-12-21
- 20:50 UTC: session started from the brief; no earlier STATUS_P. Branch base `origin/claude/duet-stage3`. Linux toolchain bootstrap running.
- 21:10 UTC: part 1 WIP pushed (8c74ab14): TownStory (coming/here/easing/over), TownTalk, town.json for fantasy and prehistoric; wired into the valley residents' barks, BarkDirector, greetings, a town topic, shop prices and the notice board. Parts 2, 3, 4 running as subagents in their own worktrees.
- 21:40 UTC: part 1 at 77109baa. Fixes found on the way: data/themes/prehistoric/ tripped surfacing_lint E11 (moved the prehistoric lines into the pack), mod_lint wanted a registry for town.json (added), hedge transforms on shouts read badly (barks said plainly), one resident repeated a quiet line five times (per-slot ring of the last 16 town barks), a prosperous town talked of plenty forever (plenty or want over 10 days is ordinary life again). Core profile running on the branch.
- 22:05 UTC: part 4 READY at 80bd9b53. test_crime_chain: commit f5053c07 moved Tobble's seat to 3.78 m from Harl the carter, inside CrimeWitness.HEAR_RANGE (4 m), so Harl 'heard' thefts with his back turned and only Rusk was left for the rumour; seat back to x 222.5 (4.08 m, thin margin, commented). TM04: the test and InnEvening.verify_arrival_landmarks measured the gallows sight line from spawn_at, which since 46e4ab76 is a spot inside the room 10.1 m away behind the front wall; the design (OPENING.md 4) is 'visible from the inn door'. New InnEvening.door_eye() is used by the game and by TM04 (same ray, mask and tolerance; the arrival spot is still reported as a control and stays blocked). Live-game effect: arrival pillar 4 could never pass before.
- 22:05 UTC: part 1: core profile on claude/cloud-p-voices found test_data_packs (cache.no_pack_still_hits_the_shipped_files: town.json changed the shipped-cache data key); fixed in 49c45494 (DATA_SKIP_FILES, no rebake), 569/569. test_living_clock_valley V3 fails identically on clean stage3 (pre-existing, not P's).
