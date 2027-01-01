# Result 0101_115409_interface-pm1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ afaa8731; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 12:01 UTC: test_every_script_loads, test_hero_page, test_hub_empty_states, test_m7_screens, test_msaa_told, test_screen_jargon_scrub, test_sk_points, test_sk_sheet_live, test_sk_tree_page, test_ten_screens_host.** What is not named here is free.

**test_msaa_told MS2: new, from df1b4cbf (the small picture beside each save), and by reading it no harm.** `core/save_picture.gd:98` sets `vp.msaa_3d = root.msaa_3d`: the same samples as the player's view, so the thing the test guards against (a pipeline built for other samples) does not arise there. The test only knows a list of three files. Cure: name `res://core/save_picture.gd` first in `OWN`, with that reason in its comment. MS1 and its planted half are green. Nothing here draws (headless), so that no pipeline is built at the moment of saving is read from the code, not seen.

**test_sk_sheet_live: SHL1 is green, then the test breaks off at line 117 (SCRIPT ERROR) and only waits, so my runner stopped it.** `last` is null: the last child of `RightBox` is no Label (a button row, a container or an empty page), so the cast fails. That line is new in afaa8731. **The keys had not opened the skill** (test_sk_sheet_live_gt9): the first ui_down goes from `HeroFigure` to `Skill_riding`, and 29 more stay there; `Skill_blade` never has the focus, the page is still `overview` and the right side is empty. 1fe3c3e5 mends the cast (the last child may be a row of buttons), but not this, so SHL2 is likely red there too; whether the arrow up reaches the blade from there, a probe on 1fe3c3e5 prints (RES_0101_124738).

**test_ten_screens_host, one check of 20 (SKIN, all skins): a name, not a skin** (test_ten_screens_host_gt9 prints each condition). Skin, order, keys, theme and uprightness hold everywhere; only `get_tab_button_texts()` differs from what it was at the start: there the Companions button has the text "", and from the moment the Character page has been shown once it is "Companions". `get_tab_button(&"companions")` gives the leaf button since afaa8731, and that one seems to get its words only when the leaves of its page are laid out (read from the code, not traced). So the test compares with a start at which one name was still missing. Two cures: the leaf button has its words from the building of the host, or the test opens the Character page once before it takes `base_labels`. The first also serves whoever asks the host for its names before that page was open.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | afaa8731 | pass | 142 | 3.7 | 0 |
| test_hero_page | afaa8731 | pass | 44 | 3.5 | 0 |
| test_hub_empty_states | afaa8731 | pass | 48 | 3.5 | 0 |
| test_m7_screens [--fixed-fps 30] | afaa8731 | pass | 52 | 3.7 | 0 |
| test_msaa_told | afaa8731 | **FAIL** rc=1 | 46 | 3.7 | 0 |
| test_screen_jargon_scrub | afaa8731 | pass | 46 | 3.7 | 0 |
| test_sk_points | afaa8731 | pass | 185 | 5.5 | 0 |
| test_sk_sheet_live | afaa8731 | **CUT at 542 s** | 542 | 5.3 | 1 |
| test_sk_tree_page | afaa8731 | pass | 181 | 5.5 | 0 |
| test_ten_screens_host [--fixed-fps 30] | afaa8731 | **FAIL** rc=1 | 66 | 3.7 | 0 |
| test_sk_sheet_live_gt9 (probe_what_stands_on_the_right) | afaa8731 | **FAIL** rc=1 | 165 | 4.8 | 0 |
| test_ten_screens_host_gt9 (probe_which_condition) | afaa8731 | **FAIL** rc=1 | 64 | 3.7 | 0 |

**test_msaa_told** @ afaa8731 (rc=1, 46 s)
```
FAIL MS2 of 1694 scripts these set a view's samples, and no other: ["res://core/save_picture.gd", "res://polish/graphics_quality.gd", "res://scenes/menu/creator/hero_preview.gd", "res://ui/items/thing_stage.gd"]
```

**test_sk_sheet_live** @ afaa8731 (rc=-9, 542 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```

**test_ten_screens_host [--fixed-fps 30]** @ afaa8731 (rc=1, 66 s)
```
    [SKIN FAIL] screen=character skin=neutral got=neutral
    [SKIN FAIL] screen=companions skin=neutral got=neutral
    [SKIN FAIL] screen=market skin=neutral got=neutral
    [SKIN FAIL] screen=council skin=neutral got=neutral
    [SKIN FAIL] screen=crime skin=neutral got=neutral
    [SKIN FAIL] screen=chronicle skin=neutral got=neutral
    [SKIN FAIL] screen=journal skin=dark got=dark
    [SKIN FAIL] screen=inventory skin=dark got=dark
    [SKIN FAIL] screen=map skin=dark got=dark
    [SKIN FAIL] screen=crafting skin=dark got=dark
    [SKIN FAIL] screen=character skin=dark got=dark
    [SKIN FAIL] screen=companions skin=dark got=dark
    [SKIN FAIL] screen=market skin=dark got=dark
    [SKIN FAIL] screen=council skin=dark got=dark
    [SKIN FAIL] screen=crime skin=dark got=dark
    [SKIN FAIL] screen=chronicle skin=dark got=dark
    [SKIN FAIL] screen=journal skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=inventory skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=map skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=crafting skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=character skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=companions skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=market skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=council skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=crime skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=chronicle skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=journal skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=inventory skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=map skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=crafting skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=character skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=companions skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=market skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=council skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=crime skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=chronicle skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=journal skin=imperial got=imperial
    [SKIN FAIL] screen=inventory skin=imperial got=imperial
    [SKIN FAIL] screen=map skin=imperial got=imperial
    [SKIN FAIL] screen=crafting skin=imperial got=imperial
```

**test_sk_sheet_live_gt9 (probe_what_stands_on_the_right)** @ afaa8731 (rc=1, 165 s)
```
... last lines:
GT9 focus 27 Skill_riding
GT9 focus 28 Skill_riding
GT9 focus 29 Skill_riding
GT9 reached false tab overview focus Skill_riding:<Button#4300285740483>
GT9 hand 
ERROR: Index p_index = -1 is out of bounds ((int)data.children_cache.size() - data.internal_children_front_count_cache - data.internal_children_back_count_cache = 0).
   at: get_child (scene/main/node.cpp:1879)
   GDScript backtrace (most recent call first):
       [0] _run (res://tests/sk/test_sk_sheet_live_gt9.gd:120)
       [1] frames (res://tests/sk/sk_magic_journey.gd:11)
GT9 the last one is no Label
sk_sheet_live: 1 checks, 0 failed
```

test_sk_sheet_live_gt9 (probe_what_stands_on_the_right) @ afaa8731, lines asked for:
```
GT9 focus 0 HeroFigure
GT9 focus 1 Skill_riding
GT9 focus 2 Skill_riding
GT9 focus 3 Skill_riding
GT9 focus 4 Skill_riding
GT9 focus 5 Skill_riding
GT9 focus 6 Skill_riding
GT9 focus 7 Skill_riding
GT9 focus 8 Skill_riding
GT9 focus 9 Skill_riding
GT9 focus 10 Skill_riding
GT9 focus 11 Skill_riding
GT9 focus 12 Skill_riding
GT9 focus 13 Skill_riding
GT9 focus 14 Skill_riding
GT9 focus 15 Skill_riding
GT9 focus 16 Skill_riding
GT9 focus 17 Skill_riding
GT9 focus 18 Skill_riding
GT9 focus 19 Skill_riding
GT9 focus 20 Skill_riding
GT9 focus 21 Skill_riding
GT9 focus 22 Skill_riding
GT9 focus 23 Skill_riding
GT9 focus 24 Skill_riding
GT9 focus 25 Skill_riding
GT9 focus 26 Skill_riding
GT9 focus 27 Skill_riding
GT9 focus 28 Skill_riding
GT9 focus 29 Skill_riding
GT9 reached false tab overview focus Skill_riding:<Button#4300285740483>
GT9 hand 
GT9 the last one is no Label
```

**test_ten_screens_host_gt9 (probe_which_condition)** @ afaa8731 (rc=1, 64 s)
```
    [SKIN FAIL] screen=character skin=neutral got=neutral
    [SKIN FAIL] screen=companions skin=neutral got=neutral
    [SKIN FAIL] screen=market skin=neutral got=neutral
    [SKIN FAIL] screen=council skin=neutral got=neutral
    [SKIN FAIL] screen=crime skin=neutral got=neutral
    [SKIN FAIL] screen=chronicle skin=neutral got=neutral
    [SKIN FAIL] screen=journal skin=dark got=dark
    [SKIN FAIL] screen=inventory skin=dark got=dark
    [SKIN FAIL] screen=map skin=dark got=dark
    [SKIN FAIL] screen=crafting skin=dark got=dark
    [SKIN FAIL] screen=character skin=dark got=dark
    [SKIN FAIL] screen=companions skin=dark got=dark
    [SKIN FAIL] screen=market skin=dark got=dark
    [SKIN FAIL] screen=council skin=dark got=dark
    [SKIN FAIL] screen=crime skin=dark got=dark
    [SKIN FAIL] screen=chronicle skin=dark got=dark
    [SKIN FAIL] screen=journal skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=inventory skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=map skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=crafting skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=character skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=companions skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=market skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=council skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=crime skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=chronicle skin=hearthfolk got=hearthfolk
    [SKIN FAIL] screen=journal skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=inventory skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=map skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=crafting skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=character skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=companions skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=market skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=council skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=crime skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=chronicle skin=fjordfolk got=fjordfolk
    [SKIN FAIL] screen=journal skin=imperial got=imperial
    [SKIN FAIL] screen=inventory skin=imperial got=imperial
    [SKIN FAIL] screen=map skin=imperial got=imperial
    [SKIN FAIL] screen=crafting skin=imperial got=imperial
```
