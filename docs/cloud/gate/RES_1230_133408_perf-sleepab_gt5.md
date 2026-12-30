# Result 1230_133408_perf-sleepab_gt5 (final, 13:57 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-30 13:36 UTC
- branch: claude/prod-perf-wake @ de25f95d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sleep_frame_run1_de25f95d | **red** (exit 1) | 260 | 4.5 | 0 | 1 |
| test_sleep_frame_run2_a644a4cf | **red** (exit 1) | 264 | 4.4 | 0 | 1 |
| test_sleep_frame_run3_de25f95d | PASS | 241 | 4.5 | 0 | 1 |
| test_sleep_frame_run4_a644a4cf | PASS | 275 | 4.5 | 0 | 1 |



### test_sleep_frame_run1_de25f95d: failing lines
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }; 3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```

### test_sleep_frame_run2_a644a4cf: failing lines
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 110 ms, wait 57 ms]
```

## The answer (GT5, 14:00 UTC)
**Yes, the red row is old, and it comes by chance: de25f95dd6 red, then green; a644a4cfdd red, then green** (four runs in turn, each alone). Two more of a644a4cfdd in 1230_131428_perf-wake6, with others beside, were red.
- **SF1b, road_life, is one minute of the sky's clock and nothing lost (run 2, in words below):** he heard of the same travellers in both lives, at 2879640 and 2879641 in one, at 2879641 and 2879642 in the other. The test says itself that the sky's minute runs on with real seconds after the wake, and allows it 3 minutes in SF1; `met.*.first` and `.last` of road_life have no such allowance in SF1b.
- **SF1 is a second thing and stays open:** in run 1 the people's hash differs after the third move only (and agrees again after the fourth), and after the fourth the Chronicle's own hash does, 0xa4780baddcf317ef against 0x467ae27a7a4bd623: the same two values as in the first run of perf-wake6, and as GT4 had on 86ae5988. No text is kept of those, so nothing here says why.
- SF3 was red once (run 2): 110 ms, 100 allowed.
- On both commits test_sleep_frame keeps only a hash of each section, so 'parts at' prints two empty lines (run 1). Runs 2 to 4 are a copy of the suite with one line more, which keeps the text (`DF._texts[hash] = text`); the play is the same. That line would serve the suite itself.

### Run 1, de25f95d: SLEEP FRAME: 13/15 passed
```
    119 s, night 0: 60 frames, longest cpu 225 ms (frame 1), clock 229
    125 s, night 1: 60 frames, longest cpu 136 ms (frame 1), clock 137
    130 s, night 2: 60 frames, longest cpu 192 ms (frame 1), clock 193
    wait to dusk: 60 frames, longest cpu 81 ms (frame 1)
    190 s, night 0: 87 frames, longest cpu 132 ms (frame 59), clock 132
    196 s, night 1: 75 frames, longest cpu 84 ms (frame 20), clock 84
    201 s, night 2: 74 frames, longest cpu 60 ms (frame 50), clock 60
    wait to dusk: 66 frames, longest cpu 73 ms (frame 9)
    PLYR/0/skill_book parts at 0:
      
      
    PLYR/0/wild_encounters parts at 0:
      
      
    PLYR/0/skill_book parts at 0:
      
      
    PLYR/0/wild_encounters parts at 0:
      
      
    PLYR/0/skill_book parts at 0:
      
      
    PLYR/0/wild_encounters parts at 0:
      
      
    PLYR/0/skill_book parts at 0:
      
      
    PLYR/0/wild_encounters parts at 0:
      
      
    PLYR/0/road_life parts at 0:
      
      
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 }; 3: { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
```
### Run 2, a644a4cf: SLEEP FRAME: 13/15 passed
```
    125 s, night 0: 60 frames, longest cpu 213 ms (frame 1), clock 213
    131 s, night 1: 60 frames, longest cpu 132 ms (frame 1), clock 130
    136 s, night 2: 60 frames, longest cpu 193 ms (frame 1), clock 196
    wait to dusk: 60 frames, longest cpu 51 ms (frame 1)
    191 s, night 0: 87 frames, longest cpu 113 ms (frame 55), clock 113
    196 s, night 1: 79 frames, longest cpu 136 ms (frame 44), clock 136
    202 s, night 2: 79 frames, longest cpu 110 ms (frame 42), clock 110
    wait to dusk: 70 frames, longest cpu 57 ms (frame 13)
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.87225051544624},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9922505154462,"unpicks":0,"xp":{"athletics":1293.87225051545,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.885036617182323},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0050366171823,"unpicks":0,"xp":{"athletics":1293.88503661718,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
    PLYR/0/wild_encounters parts at 177:
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":15640,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":16050,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.87225051544624},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9922505154462,"unpicks":0,"xp":{"athletics":1293.87225051545,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.885036617182323},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0050366171823,"unpicks":0,"xp":{"athletics":1293.88503661718,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
    PLYR/0/wild_encounters parts at 178:
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":20097,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":20528,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.87225051544624},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9922505154462,"unpicks":0,"xp":{"athletics":1293.87225051545,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.885036617182323},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0050366171823,"unpicks":0,"xp":{"athletics":1293.88503661718,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
    PLYR/0/wild_encounters parts at 177:
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":24516,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":25098,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.87225051544624},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9922505154462,"unpicks":0,"xp":{"athletics":1293.87225051545,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.885036617182323},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0050366171823,"unpicks":0,"xp":{"athletics":1293.88503661718,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
    PLYR/0/wild_encounters parts at 178:
      ecks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":28874,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      ecks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":29232,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/road_life parts at 84:
      {"dangers":[],"fled":{},"met":{"c7001998:heard":{"bought":{},"did":[],"first":2879640,"from":"Evunwyn","harmed":false,"helped":false,"kind":"errand","last":2879640,"name":"Ysolde Garth","road":"road_23","times":1,"to":"Beliawyn"},"c7001999:heard":{"bought":{},"did":[],"first":2879641,"from":"Gwynilmar","harmed":false,"helped":false,"kind":"errand","last":2879641,"name":"Mabel Barley","road":"road_23","times":1,"to":"
      {"dangers":[],"fled":{},"met":{"c7001998:heard":{"bought":{},"did":[],"first":2879641,"from":"Evunwyn","harmed":false,"helped":false,"kind":"errand","last":2879641,"name":"Ysolde Garth","road":"road_23","times":1,"to":"Beliawyn"},"c7001999:heard":{"bought":{},"did":[],"first":2879642,"from":"Gwynilmar","harmed":false,"helped":false,"kind":"errand","last":2879642,"name":"Mabel Barley","road":"road_23","times":1,"to":"
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 110 ms, wait 57 ms]
```
### Run 3, de25f95d: SLEEP FRAME: 15/15 passed
```
    116 s, night 0: 60 frames, longest cpu 342 ms (frame 1), clock 345
    122 s, night 1: 60 frames, longest cpu 124 ms (frame 1), clock 126
    128 s, night 2: 60 frames, longest cpu 128 ms (frame 1), clock 156
    wait to dusk: 60 frames, longest cpu 88 ms (frame 1)
    176 s, night 0: 84 frames, longest cpu 135 ms (frame 48), clock 132
    181 s, night 1: 74 frames, longest cpu 90 ms (frame 36), clock 90
    186 s, night 2: 75 frames, longest cpu 106 ms (frame 23), clock 106
    wait to dusk: 66 frames, longest cpu 66 ms (frame 22)
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.876525389924382},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9965253899244,"unpicks":0,"xp":{"athletics":1293.87652538992,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.888048514798356},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0080485147984,"unpicks":0,"xp":{"athletics":1293.8880485148,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
    PLYR/0/wild_encounters parts at 177:
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":15621,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":16174,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.876525389924382},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9965253899244,"unpicks":0,"xp":{"athletics":1293.87652538992,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.888048514798356},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0080485147984,"unpicks":0,"xp":{"athletics":1293.8880485148,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
    PLYR/0/wild_encounters parts at 176:
      checks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":19901,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      checks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":20500,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.876525389924382},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9965253899244,"unpicks":0,"xp":{"athletics":1293.87652538992,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.888048514798356},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0080485147984,"unpicks":0,"xp":{"athletics":1293.8880485148,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
    PLYR/0/wild_encounters parts at 177:
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":24006,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":25056,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1066:
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.876525389924382},"read":[],"schema_version":1,"seeded":true,"total_xp":15.9965253899244,"unpicks":0,"xp":{"athletics":1293.87652538992,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pol
      ade":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.888048514798356},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0080485147984,"unpicks":0,"xp":{"athletics":1293.8880485148,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
    PLYR/0/wild_encounters parts at 178:
      ecks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":27909,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      ecks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":28955,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
```
### Run 4, a644a4cf: SLEEP FRAME: 15/15 passed
```
    141 s, night 0: 60 frames, longest cpu 300 ms (frame 1), clock 302
    147 s, night 1: 60 frames, longest cpu 128 ms (frame 1), clock 128
    153 s, night 2: 60 frames, longest cpu 123 ms (frame 1), clock 124
    wait to dusk: 60 frames, longest cpu 53 ms (frame 1)
    205 s, night 0: 87 frames, longest cpu 154 ms (frame 31), clock 155
    210 s, night 1: 78 frames, longest cpu 107 ms (frame 29), clock 109
    216 s, night 2: 78 frames, longest cpu 62 ms (frame 34), clock 60
    wait to dusk: 70 frames, longest cpu 35 ms (frame 23)
    PLYR/0/skill_book parts at 1067:
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.880762502662492},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0007625026625,"unpicks":0,"xp":{"athletics":1293.88076250266,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":1,"practice":{"fog_cells":15.12,"stride:walk":0.8866329856221},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0066329856221,"unpicks":0,"xp":{"athletics":1293.88663298562,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"polear
    PLYR/0/wild_encounters parts at 178:
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":16173,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":16715,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1067:
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.880762502662492},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0007625026625,"unpicks":0,"xp":{"athletics":1293.88076250266,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":2,"practice":{"fog_cells":15.12,"stride:walk":0.8866329856221},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0066329856221,"unpicks":0,"xp":{"athletics":1293.88663298562,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"polear
    PLYR/0/wild_encounters parts at 177:
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":20747,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      hecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":21163,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1067:
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.880762502662492},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0007625026625,"unpicks":0,"xp":{"athletics":1293.88076250266,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.8866329856221},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0066329856221,"unpicks":0,"xp":{"athletics":1293.88663298562,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"polear
    PLYR/0/wild_encounters parts at 178:
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":25469,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      ecks":0,"evening":{"due":true,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":25578,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
    PLYR/0/skill_book parts at 1067:
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.880762502662492},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0007625026625,"unpicks":0,"xp":{"athletics":1293.88076250266,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"pole
      de":0,"unarmed":5},"log":[{"kind":"chosen","skill":"blade","value":"blade_1a","why":"tier 1"}],"offered_rest":3,"practice":{"fog_cells":15.12,"stride:walk":0.8866329856221},"read":[],"schema_version":1,"seeded":true,"total_xp":16.0066329856221,"unpicks":0,"xp":{"athletics":1293.88663298562,"blade":1895.0,"charm":181.0,"elements":0.0,"engineering":0.0,"heavy":0.0,"leadership":0.0,"medicine":0.0,"mysteries":0.0,"polear
    PLYR/0/wild_encounters parts at 179:
      cks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":29508,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
      cks":0,"evening":{"due":false,"echo":"","from_min":2875140,"kind":"","wait":0},"last_min":2875140,"last_mm":0,"last_play_ms":0,"log":[],"memory":[],"play_ms":29616,"recent_ms":{},"schema_version":1,"seq":1,"sights":{"been":false,"day":-1,"did":"","kit":"one_crown","lost":[],"lost_n":0,"owed":{},"raids":0,"read":{},"tied":false,"times":0,"town":"216172782113783817","won":0},"walked_mm":0}
```
