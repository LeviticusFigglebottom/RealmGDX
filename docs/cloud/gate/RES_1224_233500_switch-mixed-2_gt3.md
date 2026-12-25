# Result 1224_233500_switch-mixed-2_gt3 (part, 37 to come, 01:42 UTC, by GT3)
- branch: claude/pc-country-on @ 4d04747b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

- the whole list is GT3's; test_shipped_cache not run (T: the switch does not reach it)

**test_z_belorgard_fit: 8 of 9; one row, by a centimetre.** FIT1 "no two systems share one spot (< 1.0 m)": the weaver's loom (rehost:prop:weavers_loom) and the villains' board (villains:board) stand 0.99 m apart. The tree's own, not the switch's: the same two at the same 0.99 m were red before the switch in 1224_193459_cloud-n-next6 (GT5) and 1224_230524_dungeons-db-bodies6 (GT8); so not run again with REALM_REGION=0. Nothing a player would meet: both give their words, the nearer takes the key.

6 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_first_ten_minutes, test_old_deeds_live, test_road_life_journey, test_story_play_below, test_z_belorgard_fit, test_z_e_rule

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_first_ten_minutes | PASS | 534 | 5.2 | 1 |
| test_old_deeds_live | PASS | 126 | 3.8 | 2 |
| test_road_life_journey | PASS | 322 | 3.7 | 2 |
| test_story_claim | PASS | 52 | 2.5 | 2 |
| test_story_play_below | PASS | 656 | 5.3 | 2 |
| test_story_play_crown | **killed (memory?)** | 283 | 5.3 | 2 |
| test_story_play_war | **killed (memory?)** | 172 | 4.0 | 2 |
| test_z_belorgard_fit | **red** | 1281 | 3.8 | 2 |
| test_z_e_rule | PASS | 325 | 3.7 | 2 |

test_story_play_crown:
```
  STEP 3 [d1 16:00 3067 MB] (-23,-14) out by the Flagon's door => in the valley true | goal 'Rest the night at the Sunken Flagon. Marta lets her rooms from dusk.' | prompt ''
  STEP 4 [d1 16:00 3068 MB] (-17,-12) walk to Jory of Alilstead asks for you (The Crown) => the lead's map pin 'Jory of Alilstead asks for you (The Crown)'; 1.7 m short; HUD prompt '[@interact] Speak with Jory of Alilstead' | goal 'Rest the night at the Sunken Flagon. Marta lets her rooms from dusk.' | prompt '[@interact] Speak with Jory of Alilstead'
  STEP 5 [d1 16:00 3069 MB] (-17,-12) E on '[@interact] Speak with Jory of Alilstead' => Three Kings and a Pig | Jory of Alilstead is on the Flagon's bench with a paper nobody has signed but everybody has wept on. "Riders from the Republic of Caelilwick took the terrace flocks again. Third time since harvest." A dry look. "I've outlived two rulers and a pig I liked bette | goal 'Rest the night at 
  STEP 6 [d1 16:00 3068 MB] (-17,-12) click 'carry' of ["carry", "hand", "later", "no", "close"] on 'The Crown - act 1' => ok=true; the card said: Three Kings and a Pig | Jory of Alilstead is on the Flagon's bench with a paper nobody has signed but everybody has wept on. "Riders from the Republic of Caelilwick took the terrace flocks again. Thir; now: The Crown | "Hold it by the edges. Some of tho
  STEP 7 [d1 16:00 3068 MB] (-17,-12) click 'close' of ["close"] on '' => ok=true; the card said: The Crown | "Hold it by the edges. Some of those tears are mine."  Jory of Alilstead: "Look for Fulk of Ithaefell. The realm hall door." It is in your journal and marked on your map.; now:  |  | goal 'The Crown: Fulk of Ithaefell, the realm hall door. Fulk of Ithaefell wants peace with Ansel of…' | pr
  STEP 8 [d1 16:00 3082 MB] (12,-27) walk to Fulk of Ithaefell (The Crown) => the goal line names Fulk of Ithaefell; the map pin 'Fulk of Ithaefell (The Crown)'; 2.0 m short; HUD prompt '[@interact] Speak with Fulk of Ithaefell' | goal 'The Crown: Fulk of Ithaefell, the realm hall door. Fulk of Ithaefell wants peace with Ansel of…' | prompt '[@interact] Speak with Fulk of Ithaefell'
  STEP 9 [d1 16:00 3083 MB] (12,-27) E on '[@interact] Speak with Fulk of Ithaefell' => A Kind Ruler | Fulk of Ithaefell reads the petition standing, then sits down as if the paper weighed something. "I've written to the Republic of Caelilwick. Twice. Firm letters." A pause. "There's also Ansel of Torogard, in the hills, telling people I'm too soft to rule. It' | goal 'The Crown: Fulk of Ithaefell
  STEP 10 [d1 16:00 3082 MB] (12,-27) click 'pardon' of ["pardon", "riders", "alms", "story:leave", "close"] on 'The Crown - act 1' => ok=true; the card said: A Kind Ruler | Fulk of Ithaefell reads the petition standing, then sits down as if the paper weighed something. "I've written to the Republic of Caelilwick. Twice. Firm letters." A pause. "There's als; now: The Crown | Fulk of Ithaefell pres
  STEP 11 [d1 16:00 3082 MB] (12,-27) click 'close' of ["close"] on '' => ok=true; the card said: The Crown | Fulk of Ithaefell presses the seal three times to be sure. "Tell them I meant it. I always mean it."  Fulk of Ithaefell: "Look for Ansel of Torogard. The standing stones, in 2 days." It is; now:  |  | goal 'The Crown: Ansel of Torogard, the standing stones, in 2 days. Ansel of Torogard hol
  STEP 12 [d1 16:00 3109 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 150 -> 150; clock +0 min; Found: The burnt farm | goal 'The Crown: Ansel of Torogard, the standing stones, in 2 days. Ansel of Torogard holds a camp at…' | prompt '[@interact] Work at the forge'
  STEP 13 [d2 07:00 3117 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (the goal line says when: 'The Crown: Ansel of Torogard, the standing stones, in 2 days. Ansel of Torogard holds a ca') => HUD said '[@interact] Rest at the tavern'; clock +900 min; You take a room for the night and sleep. You wake warm, dry and rested.
You wake to the smell of bread and a rooster wit | goal 'The Crown: Ansel of Torogard, the standing stones, tomorrow. Ansel of Torogard holds a camp at…' | prompt '[@interact] Rest at the tavern'
```

test_story_play_war:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Yrilgard" at (-120, -600): fish, strand round well_square, 7 buildings, imperial, lakeland
region settlement hamlet_2 "Itheford" at (-20, 620): grain, green round green, 24 buildings, imperial, temperate_meadow
region settlement hamlet_3 "Bramenias" at (500, 280): cloth, scatter round fold, 22 buildings, imperial, highland_moor
  STEP 1 [d1 15:00 2420 MB] (5,16) New Journey (buttons) seed 11, way 'war' => the road's ask: ; answered with key 1 | goal 'Lorunholt is at war with Torarias. Serjeant Aldo Longstride, by the training yard, signs men on.' | prompt ''
PASS PW0 New Journey by its buttons ('A Land at War') reaches the valley
```

test_z_belorgard_fit:
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
```
