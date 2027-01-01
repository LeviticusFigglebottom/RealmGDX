# RES 1231_194527_people-stakes-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:55 UTC. claude/prod-people-p4-menu 55730f5f0. **Taken by GT7, 20:08 UTC: test_talk_stakes, test_talk_menu, test_ws3_arrest_in_talk, test_law_abroad, test_ws3_bribe_kept, test_life_silence, test_silence_rules, test_flagon_first_minute, test_first_evening_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 2 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 1 suites.

test_talk_stakes and test_ws3_arrest_in_talk ran on 55730f5f0, the rest on the branch's newer commit f7ba0d61a. **test_talk_menu was not run here:** 1231_200859_people-stakes3-p4 asks for it on that commit.

**test_flagon_first_minute and test_first_evening_hall were not run: superseded by 1231_212019_people-menu6b2a-p4** (6b2a4c5ae).

## Red
- `test_talk_stakes` rc 1, 127 s, 1 SCRIPT ERROR, peak 4529 MB, 1 beside at start
    - [FAIL] TS2 :: setup: she lets a room -- [["By daylight? I let my rooms from dusk, love. Sit by the fire till then, or come back when the lamps are lit."], [{ "id": "errand:ask", "label": "What is it?" }, { "id": "flagon:room", "label": "Have you a room for the night?" }, { "id": "menu:questions", "label": "I have some questions." }, { "id": "farewell", "label": "Goodbye." }]]
    - [FAIL] TS5 :: lost: she turns away, and will not be asked again today -- ["(Persuade) Don\'t turn away. I\'ll be quick. [unlikely: she doesn\'t like you]", -1000, ["What is it? You came by the wood, didn\'t you? There\'s a burr on you."]]
    - SCRIPT ERROR: Invalid call. Nonexistent function 'choice_ids (via call)' in base 'Node (InteractionCardPresenter)'.
    - [FAIL] TS11 :: setup: somebody asleep at two -- ["smith_hammering", "innkeeper_tending", "stall_front", "stall_front", "stall_front", "stall_front", "browsing", "road_traffic", "browsing", "browsing", "watch_patrol", "watch_patrol", "drilling", "drilling", "browsing", "tending_shrine", "browsing", "children_playing", "browsing"]
    - TALK STAKES: FAIL (14 checks, 3 failed)
    - base fab4e31a8: still to run
- `test_ws3_bribe_kept` rc 1, 54 s, 0 SCRIPT ERROR, peak 3262 MB, 2 beside at start
    - CHECK FAIL B2 and the talk panel, for one who speaks to him first Wanderer, I've more gate than guards, and there's a thing outside it that needs seeing to.
    - TEST ws3_bribe_kept FAIL (17 checks, 1 failed)
    - base fab4e31a8: green 65 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ws3_arrest_in_talk | 55730f5f0 | pass | 155 | 4.7 | 0 |
| test_silence_rules | f7ba0d61a | pass | 50 | 3.4 | 0 |
| test_law_abroad | f7ba0d61a | pass | 216 | 5.2 | 0 |
| test_life_silence | f7ba0d61a | pass | 219 | 4.8 | yes |
