# WE: the length of the day by the season (25 December). The list first, for N and everybody

The lead's word of 20:08 UTC: midsummer light from about 04:45 to 21:15, midwinter from about 08:00 to 16:15, even between, dusk and dawn longer in summer, the sun's arc with it; people keep their clocks of work, so lamps are lit at work in winter. Branch: `claude/cloud-we-daylight`.

## 30 December: the light's half is READY
`claude/cloud-we-daylight-next` 24b1c73a88ebba8fd600177bbfaa3882b624c9f0, on `cloud-we-afar` 9d59c3c9b8 (round two's tip of the noon, mud and `cloud-we-daylight` are in it). It replaces `cloud-we-daylight`. Picture: `daylight.jpg`
(midwinter 08:15 and 17:30, midsummer 04:50 and 20:45; llvmpipe, NOT GPU-verified; `tests/we/we_daylight_film.gd` takes them).
New since: the evening's and the morning's sign in the country go by the light. The people's half (list C) is N's and is not in it: until then people keep today's hours, lamps and windows burn at work in winter.

## Where it stands (25 December, 21:00 UTC): list B and the sound are built, list C is untouched
| of the clock | midsummer | first of autumn | midwinter | first of spring |
|---|---|---|---|---|
| sunrise | 04:45 | 05:14 | 08:00 | 07:31 |
| sunset | 21:15 | 20:31 | 16:15 | 16:59 |

- A New Journey opens in early autumn (old_empire: sunset near 20:00, by reckoning).
- `DayLight.today` is set by the sky from the weather's snapshot (`year01`). **With no world standing it is NAN and the sun's hours are the clock's,** so bare unit tests keep today's numbers.
- Built: the sky's eight curves, sun and shade, heat, dawn mist, lamps, lanterns, sight, stealth, goals and places by night, hungry night, wolves and lairs, encounters, herds, yard beasts, fauna, dens, wayside, birds over places, mirages, captives, digging, hiding, fishing and hunting, table candles, beacons, the opening card's words, the post's "after dark", every bird and insect call (a new number `sun` beside `hour` in `data/audio/places.json`).
- **List B, not built:** the self-contained sims (`astronomy_omens_sim`, `underworld_heist_sim`, `boss_encounter_sim`, `fauna_ecology_sim`, `maritime_shipping_sim`, `optics_sim`), plotters' dark hours (`plot_thread`, 21 to 04), `spatial_acoustics_director`'s dawn chorus, `valley_open_sky`'s two evening signs.
- **For N or for the lead, open:** the wait card's "until dusk" (18:00) and "until first light" (07:00) are the clock's yet, and in midwinter 07:00 is dark (sun at 08:00); `MAX_WAIT_MIN` of 13 hours does not span a winter night; the texts with "from dusk (18:00)"; the gaols', watch's and companions' nights; the journey that opens at 15:00 has an hour and a quarter of light in midwinter. For W: `test_w_day_enough_winter_live` DE4 (home before dark) will want another hour of leaving; not run.

## How it is built
1. **One source, `DayLight`** (`game/world/weather/day_light.gd`): sunrise and sunset by the day of the year, and `sun_hour(hour, day)`: which hour of TODAY'S sky (sunrise 05:30, sunset 19:00) this hour of that day looks like. Every curve that is about light keeps its own numbers and is only asked with `sun_hour(h)` in place of `h`. So nobody's tuning is lost, and the sky and the rules cannot drift apart.
2. **Light follows the sun (list B, and E where it says light):** the sky, lamps, lanterns, sight, wolves and the hungry night, night encounters, beasts, birds, mist, places "by night".
3. **Work stays on the clock (list C):** shops, inns, court, council, ferry, watch shifts, bells, curfews, meals, sleep. No number there is touched by WE.
4. **What is bookkeeping stays:** when a "day" turns over, the night counters.
5. **Words (list D):** banner and "after dark" follow the sun. "Until dusk" and "until first light" on the wait card aim at the sun; waking at 07:00 stays 07:00 and is called morning, not first light, where it is dark.

## For N: the people's half is yours
List C, and these on the line between: town bells and field work (already by season, but in whole hours: winter dusk bell 17, the sun goes at 16:15), companions' and road camps (18:00, 21:00: do they stop when it is dark?), candles on tables, who carries a lantern to work in the morning. `DayLight` gives you `rise_h(day)`, `set_h(day)` and `is_dark(hour, day)`: please take the light from there and keep no hour of your own. I touch none of your files but where list B names a lantern that asks `is_night()`; that goes through `ValleyClock` and changes in one place.

## The list (as it was before this branch, by reading and grep)
READERS OF FIXED DAY HOURS: the tree (HEAD e6e752ae90). Read only; nothing was run.
Paths: `W/` = game/world/, `V/` = game/scenes/valley/, `G/` = game/, `D/` = data/.
Marks: [o] = I read the code round it. [g] = I saw only the grep line. [d] = data value seen.

### 0. Findings first
1. The sky has ONE source, `G/world/weather/atmosphere_rig.gd`, but no other system has to use it. I found about 25 separate "is it dark" rules with their own numbers. Only the window glow, night flowers/fliers, NatureVoice, the road post and the banner label really follow the rig.
2. No latitude and no day-of-year reach the light. The season only shifts the sun's HEIGHT (`_season_elev_bias`), never the hours.
3. Two data files already have hours by season: town bells (`D/themes/fantasy/towns/rhythm.json:118-120`, dawn [6,5,6,7], dusk [19,20,18,17]) and village field work (`D/world/village_day.json` field from [7,6,7,9], until [17,18,18,15]). They must agree with the new curve.
4. "First light" in the UI means WAKE_HOUR 07:00. Midwinter sunrise at 08:00 makes that false. "Dusk" in the UI means 18:00, which is wrong in both extremes.
5. In midsummer at 20:30 the hungry night, the wolves and the "after dark" quests would start in daylight. In midwinter they would start more than 4 h after sunset.
6. `MAX_WAIT_MIN = 13*60` is sized for 18:00 to 07:00. Midwinter 16:15 to 08:00 is 15 h 45.
7. Shaders hold no hours. They read the globals `sky_night`, `sun_dir`, `sky_sun`, so they follow by themselves.
8. The Chronicle (C++) has hours but no idea of light (section A4).

### A. THE SOURCE

### A1. AtmosphereRig, W/weather/atmosphere_rig.gd [o]
State: `var hour_of_day: float` :48, `DEFAULT_START_HOUR := 8.5` :36, `day_index` :50, `day_length_min` (30) :51, `_season: String = "Spring"` :67. API: `get_night_factor()` :153, `get_hour()` :157, `set_hour(hour, hold=true)` :196, `get_sun_altitude_deg()` :229.

```
:44  const SUN_YAW_DAWN_DEG := 104.0      :45  const SUN_YAW_DUSK_DEG := -104.0
:233 static func sun_altitude_deg_for(hour_f: float, season: String = "Spring") -> float:
       var bias := _season_elev_bias(season)
       var h := fposmod(hour_f, 24.0)
       if h >= 5.5 and h <= 19.0:
           return sin((h - 5.5) / 13.5 * PI) * (56.0 + bias)
       return -sin(fposmod(h - 19.0, 24.0) / 10.5 * PI) * (34.0 - bias)
:313 static func _season_elev_bias(season: String) -> float:
       return 8.0 if season == "Summer" else (-10.0 if season == "Winter" else (-3.0 if season == "Autumn" else 2.0))
:335 static func night_factor_for_hour(hour_f: float) -> float:
       if hour_f < 12.0: return 1.0 - smoothstep(4.3, 5.9, hour_f)
       return smoothstep(18.9, 20.6, hour_f)
:342 static func golden_factor_for_hour(hour_f: float) -> float:
       <12: smoothstep(4.9, 6.2, h) * (1.0 - smoothstep(6.7, 8.8, h))
       else smoothstep(15.3, 17.5, h) * (1.0 - smoothstep(18.4, 19.9, h))
:349 static func fog_gold_for_hour(hour_f: float) -> float:
       smoothstep(5.0, 6.0, h) * (1.0 - smoothstep(6.8, 7.9, h)) + smoothstep(17.2, 18.2, h) * (1.0 - smoothstep(18.8, 19.6, h))
:354 static func blue_factor_for_hour(hour_f: float) -> float:
       <12: smoothstep(3.7, 4.7, h) * (1.0 - smoothstep(5.1, 6.1, h));  else smoothstep(18.6, 19.7, h) * (1.0 - smoothstep(20.0, 21.2, h))
:362 static func rose_factor_for_hour(hour_f: float) -> float:
       <12: smoothstep(4.6, 5.2, h) * (1.0 - smoothstep(5.4, 6.1, h));  else smoothstep(18.6, 19.2, h) * (1.0 - smoothstep(19.5, 20.1, h))
:370 static func sun_sink_for_hour(hour_f: float) -> float:
       <12: 1.0 - smoothstep(5.2, 6.6, h);  else smoothstep(18.2, 19.4, h)
```
In `_apply_lighting(hour_f)`:
- :558 comment "05:30 sunrise, 12:15 zenith, 19:00 sunset".
- :560 `day_arc := clampf(sin(clampf((hour_f - 5.5) / 13.5, 0, 1) * PI), 0, 1)`: height of the key light, a second copy of 5.5/13.5.
- :567 `sun_elev_deg := lerpf(clampf(5.0 + day_arc * (51.0 + season_elev_bias), 5, 66), NIGHT_MOON_ELEV_DEG, night_t)`.
- :571 `sun_yaw_deg := lerpf(DAWN, DUSK, clampf((hour_f - 6.0) / 13.0, 0, 1))`: day yaw runs 06:00 to 19:00.
- :572-574 `if hour_f > 19.0 or hour_f < 6.0: night_h := hour_f-19 or hour_f+5; ... smoothstep(0.0, 11.0, night_h)`: the yaw eases back over an 11 h night.
- Uses of the factors: fog :701, :926, :936, :960; sun energy :863; gold, rose and blue :869-895; night darkening, exposure and stars :900-916.
- Globals out: :1029-1033 (`sun_dir`, `sky_zenith`, `sky_horizon`, `sky_sun`, `sky_night`).
- `time_of_day_label_for_hour` :177 is a word function; see D.
- `for_hour` functions are static and take only an hour. Outside callers: D/journey words, WeOpenSky, ValleyRoadTravel, ValleyHud, tests.

### A2. The other clocks and "central" dark functions
| file:line | expression | what it is |
|---|---|---|
| G/ai/valley_clock.gd:124 [o] | `func is_night() -> bool: var h := hour_f(); return h < 5.5 or h >= 20.0` | the AI clock's night. FOLLOWs the rig's hour (ai_director.gd:278 `_read_sky_clock`), with its own numbers. No season parameter |
| G/quests/orientation/orientation_line.gd:107-116 [o] | `DARK_FROM_MIN := 20*60+30`, `DARK_UNTIL_MIN := 5*60`, `static func is_dark(minute_of_day: int) -> bool` | calls itself "the valley's one idea of dark". Used by goal text and WildPlaces.in_hours |
| W/wild/night/hungry_night.gd:59 [o] | `static func is_dark(hour: float) -> bool` from D/surfacing/hungry_night.json:5 `{"from_h": 20.5, "to_h": 5.0}` | hungry night and wood night |
| W/wild/wild_world_read.gd:22-23 [o] | `NIGHT_FROM_H := 20.0`, `NIGHT_TO_H := 5.0` | encounters and road life |
| W/weather/weather_acts.gd:81 [o] | `static func dark01(minute: float) -> float`: `smoothstep(19.0, 21.0, h)` / `1 - smoothstep(4.5, 6.5, h)` | how much the dark shortens sight |
| G/audio/world/sound_facts.gd:85 [o] | `static func night_of(h: float) -> float`: `1 - smoothstep(4.5, 6.5, x)` / `smoothstep(19.0, 21.5, x)` | all world sound |
| W/wild/places/valley_places.gd:767 [o] | `static func darkness(h: float) -> float: clampf(maxf((h - 18.5) / 1.5, (6.5 - h) / 1.5), 0, 1)` | lamps of places and POI bodies |

Time bridge, no light in it: W/clock/living_clock.gd (sky to Chronicle), `ValleyOrientation.visible_minute` V/valley_orientation.gd:219, `WildEncounters.hour_of` W/wild/wild_encounters.gd:1468, `TownLife.hour_of` W/townlife/town_life.gd:1186, `FlagonDoor.valley_minute_of_day` V/flagon_door.gd:88.

### A3. Season and day-of-year at the source
- The rig gets ONLY a season name: `_season = String(snapshot.get("season","Spring"))` in `apply_snapshot` (:451). `day_i := int(snapshot.get("day", 0))` is read there too, so a day is already in the snapshot, but not the season offset.
- The rig's own `day_index` counts midnights it ran itself. It is NOT the Chronicle's day (see the comment at ai_director.gd:296).
- W/weather/weather_climate_sim.gd [o]: `season_on_day(d) -> String` :1209 (lower case), `season_shift_days() -> int` :1215, `season_fixed() -> String` :1220 ("" when seasons turn), `_season_at_block` :1229, `season_index`, `season_days` :202, `_season_offset` :212, `knob_seasons`, `current_tick`, `day`, `DAYS_PER_YEAR = 360`.
- A smooth day-of-year can be `posmod(day + season_shift_days(), 4 * season_days) / (4.0 * season_days)`, with spring starting at 0, midsummer at 0.375, midwinter at 0.875. If `season_fixed() != ""` use that season's middle. (My formula, not in the code.)
- Trap: `begin_at` :291 uses the constant DAYS_PER_SEASON, not `season_days`. `TownRhythm` (town_rhythm.gd:321-324) also shifts by `_season_offset * DAYS_PER_SEASON`. Both go wrong when `time.days_per_season` is not 90.
- Trap: with `time.days_per_season` 180 only spring and summer occur in 360 days.
- Trap: `WildWorldRead.season_of_tick` :144 counts winter as months 11, 0, 1 (a fallback only).
- `apply_snapshot` callers: V/living_valley.gd:1048, G/scenes/hamlet/hamlet_demo.gd:839, G/ui/world_hud_orchestrator.gd:3784.
- Many tests and tools pass `season: "Summer"` without a matching day, so the source should accept a bare season name too.

### A4. Chronicle (chronicle/)
It has an hour and no light.
- `minute_of_day`, `hour_of_day`, `day_of_year` in chronicle/src/sim_time.h:17-19.
- chronicle/src/m4_views.cpp:346-445 [o]: a person's daily schedule. Sleep 22:00-06:00, work_start 7*60, work_end 17*60 (with traits and jitter), worship 9-11, `hours_template = "dawn_dusk"` for farmers and herders. This is work clock (C). "dawn_dusk" is only a string, passed on at chronicle/gdx/src/chronicle_gd.cpp:693.
- chronicle/src/players.cpp:1993 `w.P.war_march_hour * TICKS_PER_HOUR`, a variable called `dawn` (hosts march about 08:00). Work clock.
- Midnight jobs in chronicle.cpp are bookkeeping. `monsters.night_bonus` exists as a knob id (knob_ids.h:132); I did not find a light reader in C++.

### A5. A second, old sky
G/rendering/atmosphere.gd:9-20 `KEYS` (h = 0, 5.2, 6.4, 8, 12, 16, 18, 19, 20.2, 24) and :215 `sin((tod - 6.0) / 12.0 * PI)`. Only G/scenes/slice/slice.gd uses it (demo), with air_fx.gd:76 and light_pool. The valley does not. Leave it.

### B. READERS THAT MEAN THE LIGHT (should follow the sun)
| file:line | expression | what it does |
|---|---|---|
| W/weather/we_open_sky.gd:70-75 [o] | `(hour - 5.5) / 13.5`, `(hour - 6.0) / 13.0`, SUN_YAW_* | `ground_shades`: a THIRD copy of the sun's arc (shade of a canyon wall) |
| W/weather/we_open_sky.gd:24 + D/world/weather_acts.json:55 [o] | `sun01`, `"sun_up": [7,10]`, `"sun_down": [16,19]` | how hot the sun is |
| W/weather/we_open_sky.gd:182-186, 195-201, 240-245, 276 [o]; we_road_ahead.gd:123 [g] | `rules("mist").hours` default `[4.0, 5.5, 8.0, 10.0]` (data row D/world/weather_acts.json:60) | dawn mist: gathers, stands, lifts |
| W/weather/we_open_sky.gd:206-219 [o] | `h >= 10`, `day*1440 + 360` | will there be mist tomorrow (06:00) |
| W/weather/weather_acts.gd:81, 98 [o] | `dark01` | sight in the dark: V/we/we_weather_life.gd:266, V/x/valley_thief_life.gd:165, W/rumours/valley_rumours.gd:539, V/we/valley_hunting_law.gd:201 |
| W/weather/weather_acts.gd:142 [o] | `18.5 if hour > 5.8 and hour < 18.5 and gloom` | lamps lit in gloom: returns the fake hour 18.5. In midsummer 18.5 is full day, so this trick must change |
| G/rendering/hung_lantern.gd:27 [o] | `smoothstep(16.9, 17.9, hour)` / `1 - smoothstep(5.8, 7.0, hour)` | Flagon lamp (V/flagon_door.gd:376) and stable lantern (V/valley_mounts.gd:1681) |
| W/grammar/voxel_overworld.gd:1897-1990, :162 [o] | rig `get_night_factor()` | window glow and light reach. Already follows the rig |
| W/nature/ground_carpet.gd:267, 502 [o] | `overworld.night_t > 0.12` | fireflies/day fliers, sun shafts. Already follows |
| G/ai/valley_residents.gd:656 [o], :1114 [g] | `clock.is_night() or gloomy` | watchmen carry a lantern |
| G/ai/road_traffic.gd:547, 944 [o/g] | `clock.is_night()` | travellers' lantern |
| G/ai/road_traffic.gd:408 [o] | `minute >= 17*60 or minute < 8*60` | more stops at a campfire (light or cold) |
| W/roadlife/road_life.gd:185 [o] | NIGHT_FROM_H / NIGHT_TO_H | parties' lantern and night pose |
| W/realm/war_messenger.gd:489 [o]; W/townlife/parts/kin_caller.gd:176 [g] | `hour < 6 or hour >= 19` | messenger and kin carry a lantern |
| V/x/valley_stealth.gd:166 [o] | `clock.is_night() or gloomy` | lamplight gives you away |
| W/wild/wild_world_read.gd:67; W/wild/wild_encounters.gd:344, 1434 [o] | 20:00 to 05:00 (`h >= 20 or h < 5` written out again at 1434) | night fact in encounter weights, night rate of encounters |
| W/wild/night/hungry_night.gd:59, 152, 165, 295 [o]; D/surfacing/hungry_night.json:5, 8 | 20.5 / 5.0, `tell_from_h` 19.5 | hungry night, wood night, warning before dark |
| G/ai/wild_monsters.gd:118 [o] | `hour >= 20.0 or hour < 5.0` | `night_only` lairs (D/monsters/spawn_rows.json) |
| W/wild/places/valley_places.gd:740, 763, 1109 [o] | `darkness(hour(lv))` | lamps at places, bodies, memory stands (scenic_stand.gd:105 night part visible at > 0.4; poi_body_stand.gd:535) |
| W/wild/places/wild_places.gd:568-576 [o] | "night"/"day" by OrientationLine.is_dark; `rules.dusk_hours` [17,21], `dawn_hours` [4,8] (D/surfacing/wild_places.json:201-208) | when places, old rites (old_rites.gd:194), place magic (G/magic/place_magic.gd:92) and "law_by_day" (W/wild/memory/valley_memory.gd:479) are open |
| W/pois/bodies/poi_body_stand.gd:619-627 [o] | `hour_in(hour, 6.0, 19.5)` | moving parts "day"/"night" (lighthouse, fairy ring, windmill). "day" means light; "work" is C |
| W/pois/backlog_pois_builder.gd:60-63, 180 [o]; poi_registry.gd:836; D/surfacing/bodies/sk.json:11 `bands` [[6,7],[18,19]] | MIRAGE_DAWN/DUSK | mirage shrine stands in the hour after dawn and the hour before dusk |
| W/pois/bodies/sk/mirage_hours.gd:4 [8.0,17.8], mirage_lake.gd:10 [9,18] [o/g] | | hot sand shimmers by day |
| W/wild/places/place_signs.gd:213 [o] | 5.5 to 20.0 (D/surfacing/place_signs.json:6) | birds circling over a place |
| W/wild/places/wild_nests.gd:103 [o]; D/surfacing/wild_nests.json:9 | `activity_by_hour` [[0,5],[5,9],[9,11],[11,15],[15,17],[17,21],[21,24]] | beasts stir at dawn and dusk (raids, stalking) |
| W/wild/beasts/beast_life.gd:22-50 [g]; D/surfacing/beast_places_life.json | rows such as [4.6 back], [6.0 feed], [18.0 howl], [20.5 leave], [22.9 leave] | who is at a den when |
| G/ai/wildlife_herds.gd:114, 284 [o]; D/ai/wildlife.json:17 `twilight_h` [[4.5,7.5],[18,21.5]] | | shy animals come near settlements |
| G/ai/yard_animals.gd:508, 538, 645, 704 [o]; D/ai/yard_animals.json:10 ["20:30","05:30"] | | yard animals sleep (also drives creature voices) |
| W/fauna/region_fauna.gd:77-85 [o]; D/themes/fantasy/lands/fauna.json:14 (5.5, 20.5, dusk [[4.5,7],[18.5,21.5]]) | `phase_at` | day, dusk and night animals of the country |
| W/wayside/wayside_model.gd:61, wayside_animals.gd:32 [o]; D/surfacing/wayside_life.json:35-41 | dawn [5,8], dusk [17,21], night [20,5] | roadside beasts and night scenes ("work", "morning", "evening" in the same table are C) |
| W/onward/valley_onward.gd:60-62 [o] | `h < 5.0 or h >= 20.0` | night version of scenes |
| W/realm/plot_thread.gd:33-34 [o]; plot_life.gd:200, 1058, 1066 [g] | DARK_FROM_H 21, DARK_TO_H 4 | conspirators meet in the dark (see G) |
| V/valley_captive.gd:122, 131 [o]; D/combat/defeat.json:80-81 (20, 5) | | slip out in the dark, "wait for the dark" to 20:30 |
| V/dg/earth_ways_siege.gd:94, earth_ways_cell.gd:63, 87, 151 [o]; D/ai/earth_ways.json:33, 55 (`night`, values not read) | | digging by night |
| V/n/valley_waking.gd:138 [o]; D/ai/night_waking.json:39 (5.0 / 21.0) | `light_after_h`, `light_before_h` | harder to hide by daylight |
| V/n/valley_land.gd:2391 [o]; D/ai/land.json:57 | `h < 5.0 or h >= 21.0` | hunting by night at half chance |
| D/ai/land.json:41 `bite_by_hour` [[5,9,1.0],[18,21,1.0]...] [d] | | fish bite at dawn and dusk |
| V/valley_road_travel.gd:605 [o] | `AtmosphereRig.sun_altitude_deg_for(at / 60.0) < 0.5` | "you would arrive after dark". Uses the default "Spring"; its comment says "the same all the year". It needs the day of ARRIVAL |
| W/townlife/table_sets.gd:35 [o]; D/themes/fantasy/towns/table.json:20-21 (17, 8) | `dark(h)` | candles on tables |
| G/magic/spell_traces.gd:281-288 [o]; D/magic/walked.json:137 (dusk 18, dawn 6) | | a beacon burns till morning |
| W/theme_sites/theme_life.gd:274 [o] | `hour >= 18 or hour < 5` | the evening's sky, remembered for the morning |
| W/wild/memory/valley_memory.gd:682 [o] | dusk [5,8) and [17,21); day [7,20) | who stands at a place of memory |
| W/wild/places/valley_places.gd:1114 [o] | `h >= 6.0 and h < 19.5` | day people at markers (light or work) |
| W/astronomy/astronomy_omens_sim.gd:567, 824-825, 1288 [o/g] | night `<=4 or >=21`, twilight 5-7 and 18-20 | light in bp for stealth (:1013 `set_ambient_light`), stargazing |
| G/people/underworld/underworld_heist_sim.gd:661, 670, 692 [o/g] | `h <= 4 or h >= 21` | heist's dark and `daylight_penalty_bp` |
| G/monsters/bosses/boss_encounter_sim.gd:292 [o] | `hour <= 4 or hour >= 21` | nocturnal bosses |
| W/fauna/fauna_ecology_sim.gd:575, 1074, 1078 [o/g] | dawn 5-7, day 8-17, dusk 18-20; hunts at 20 and 2 | herds' phases (sim) |
| G/monsters/ecology/wildlife_ecology_sim.gd:824 [g] | `22 if is_night else 13` | flag set by the caller, no clock of its own |
| W/maritime/maritime_shipping_sim.gd:1273 [o] | `>= 21 or <= 4` | smugglers seen less by night |
| G/crafting/optics/optics_sim.gd:1745 [o] | `hour < 6 or hour > 19` | burning glass needs the sun |
| V/we/valley_open_sky.gd:452, 454 [o] | `hour >= 17.0`; 5 to 10 | signs: mist tomorrow, hot morning |

### C. READERS THAT MEAN THE CLOCK OF WORK (stay on clock time)
| file:line | hours | what |
|---|---|---|
| D/ai/belorgard_residents.json (about 168 "HH:MM" lines); G/ai/resident_schedule_table.gd:180, 279 [d/g] | 05:00-23:30 bands | the named people's day. Farm rows may deserve a season |
| D/themes/prehistoric/overrides/ai/belorgard_residents.json [d] | same shape | |
| G/people/ai/npc_brain.gd:342 on [o, first roles only] | minutes 270, 330, 360, 420, 1050, 1110, 1290, 1320 | role routines |
| G/travel/region_schedules.gd:211-262, 301 [o] | guards 1200/360, others 330/1350, ferrymen 360-1200 | routines |
| W/settlement/city_day.gd:365, 586-594 [g]; D/world/city_day.json | work door 6-20, always 20-6, watch 20-6, market 8-13, show 18, common room 18-23 | towns |
| W/settlement/village_day.gd:177 [o, start]; D/world/village_day.json | field by season; beasts [6,7] and [17,18,18]; lantern round 21 to 2 | villages (already seasonal) |
| W/settlement/settlement_crowd.gd:410 [o] | asleep `>= 22 or < 6` | |
| W/settlement/settlement_doors.gd:250 [g]; D/world/settlement_rules.json:111 (6, 21) | | strangers may enter; HomeVisits.is_night W/townlife/home_visits.gd:172 (trespass), V/valley_homes.gd:353 |
| W/settlement/settlement_services.gd:154 (6-18), :182 `NIGHT := [20.0, 6.0]` [o] | | carts, stall keeper in bed |
| W/townlife/town_model.gd:389-411 [o] + D/themes/fantasy/towns/kinds/*.json open/close | | every shop, inn, temple |
| D/themes/fantasy/towns/kinds: charcoal_burner, gaol, guard_tower, hospital, lighthouse 18-6; churchyard 18-1; temple 18-2 [d] | | paid night work. The hint says "from 18:00" |
| W/townlife/parts/town_rhythm.gd:135-158 [o]; rhythm.json:110-135 | bells by season; curfew 21-6; watch day/night shift = dawn..dusk bell | the bridge between light and work |
| V/valley_night.gd:98-125 [o] (curfew), V/valley_night_life.gd:268, 319, 600, 613 [o]; D/progression/night_live.json:49-59 (22/5, 22/4), 109 (8) | | curfew, affair |
| W/realm/realm_law_life.gd:208 [o]; D/politics/realm_laws.json:36 (22, 5) | | the realm's curfew |
| W/realm/plot_thread.gd:31-32 [o] | 9-21 | callers at the door |
| V/valley_rank_verbs.gd:27-29, 308-310 [o] | 18, 2, 6 | night watch. Words say "dusk... dawn" (see G) |
| V/valley_deeds_presenter.gd:271-283 [o]; V/we/we_weather_life.gd:23-24 | 7.5-18; 22/6 | market stalls |
| V/valley_court.gd:218 [g]; D/progression/court_live.json:6-7 (7, 18) | | court |
| W/townlife/council_hall.gd:71-77 [g]; council_hall.json (17-22, open 8-22) | | council |
| V/valley_road_travel.gd:1756, G/travel/travel_sim.gd:111, 435 [g/o]; road_travel_live.json:16-17 (6, 20), 92 (420, 1260) | | ferry |
| V/valley_manor_dues.gd:123 (480-1200), valley_debt_collector.gd:56 (420-1260) [o/g]; D/surfacing/realm_collectors.json:7-8 (540, 1020) | | dues |
| V/valley_mounts.gd:1515 + D/ai/mounts.json:40-45 | 05:30-21:00 | stablemaster |
| V/n/valley_water.gd:346 + D/ai/water_craft.json:10-11 | 06:00-20:00 | boatman |
| V/n/valley_land.gd:1525, 1533 + D/ai/land.json | [6,20] | keepers |
| V/n/valley_upland_place.gd:126 [7,18]; V/n/valley_family.gd:924, 1666, 1681 (07-20, 17-23:30, 06:00) | | hired hand, wedding, stage |
| V/dg/valley_hamlet_people.gd:190 [o]; D/ai/player_hamlet.json:29 | up 6, work 7, eve 17.5, bed 21 | the player's hamlet |
| V/valley_lives_life.gd:88-102, G/people/town_lives.gd:704-711; D/ai/town_lives.json:32-34 | 11-13:30, 08-18 | burial, home |
| V/we/valley_hunting_law.gd + D/ai/hunting_law.json:12 | [[5,10],[15,20]] | forester's round |
| V/we/valley_horse_dealings.gd:876 [o]; D/ai/horse_goods.json:35 (21-5, sign from 16) | | horse thief (see G) |
| V/valley_law_life.gd:24-25, 150, 479 [o/g] | 19:00-05:00 | the fence behind the Flagon (see G) |
| V/valley_companion_life.gd:41-42, 909 [o] | 18:00-05:00 | camp with companions |
| V/valley_orientation.gd:32, 35, 197, 205-214, 755 [o] | WAKE_HOUR 7, FIRST_LIGHT_MIN 5*60, SLEEP_FROM_HOUR 18, SLEEP_UNTIL_HOUR 6 | when one may sleep and wakes. Also flagon_door.gd:185, n/valley_town_house.gd:116, valley_faction_hall.gd:379, homestead:1089, valley_waking.gd:81 |
| V/n/valley_rest.gd:16-17, 60-70 [o] | MAX_WAIT 13 h, noon 12, dusk = 18, dawn = 7 | wait card |
| V/n/valley_waking.gd:85-100; night_waking.json:13-14 (20.5, 5.5) | | when sleep is broken (light or clock) |
| V/valley_first_hour.gd:126 [o] | 05:00 next day | first morning |
| V/valley_skill_lessons.gd:34 (6), G/progression/skill_teachers.gd:74 (6), G/combat/warband/war_band.gd:642 (tick-360), W/theme_sites/theme_life.gd:90 (tick-300), W/townlife/parts/town_duty.gd:20 (5.0) | | the "day" turns at dawn: BOOKKEEPING, must stay fixed |
| `night_of` counters: town_evening.gd:47, valley_rank_verbs.gd:301, valley_waking.gd:75, realm_law_life.gd:204 (noon to noon), horse_book.gd:65 (02:00), valley_family.gd:1681 (06:00) | | bookkeeping, stay |
| V/siege_command.gd:436 (07:00), W/realm/valley_war_campaign (march), G/combat/service/war_start.gd:11 (14:00) | | war |
| W/pleas/valley_pleas.gd:63 (6, 21, 8), W/matters/valley_matters.gd:580, 660, 931 (9-17, 7-21), W/matters/valley_habits.gd:9-10 (16.5-23.5) | | people come to you |
| W/hamlets/hamlet_book.gd:109, 171-175 (7-19, 8-18); W/wild/villages/valley_villages.gd:412 [6,22]; W/roadlife/road_life.gd:491 + road_errands.json (6; 8-19) | | hamlets, elder, heralds |
| D/surfacing/road_life.json classes (0,5,7,17,19,21), camp 21-5; D/ai/road_traffic.json:40-43 (05-07, 07-17:30, 17:30-21, 21-05) | | traffic and camps. Travellers would stop at dark: consider the sun |
| W/pois/bodies/poi_body_stand.gd:565, 573 (6-19.5); D/surfacing/bodies/{w,dg,u,y,ct,sk}.json hours | | people at POIs. `ct` uses 18.5-6, 20.5-5.5 and so on for keepers |
| town parts: town_visitors (6-18; eve 16), town_fair (8-17), town_election (8,9,16,18), town_kin (17,22,8), town_horses, town_city queue (6-10), town_own, town_evening + evening.json:5 (18-24, 19, 21, guide 6-9), table.json meals [[5,10],[11,15],[17,21]], games 18, late 22 | | town life |
| G/people/data/activities.json (16-3, 21-9, 7-21...), G/people/people_sim.gd:250, 304; G/scenes/inn/inn_bubble.gd:49 EVENING_HOUR 18 | | inn's cast |
| G/magic/prison_bars.gd:39 + walked.json:156 (21, 5) | | gaoler rounds and dozes |
| V/journey_start.gd:28 START_HOUR 15 | | journey opens at 15:00. In midwinter this leaves 1 h 15 of light |

### D. WORDS AND UI
| file:line | bounds | shown |
|---|---|---|
| W/weather/atmosphere_rig.gd:177 (V/valley_hud.gd:1571-1591) [o] | 5, 8, 12, 15, 17.5, 19.25, 20.9 | banner "Early Dawn"... "Starlit Night": light words, follow the sun |
| G/ui/calendar_hud.gd:411 [g] | 5-7, 8-11, 12-16, 17-20 | Dawn/Morning/Noon/Dusk/Night on the calendar |
| G/ui/hud/calendar_season_hud.gd:398 [g] | 5-7, 8-10, 11-16, 17-20, 21-22 | the same with other bounds |
| G/quests/orientation/orientation_line.gd:225 [o] | through CalendarHud.phase_for_hour | "from Morning into Noon, 08:00 to 13:00" |
| V/valley_pause_menu.gd:524-534 [o] | 6, 9, 13, 17.5, 20, 21 | pause menu |
| V/journey_start.gd:243-254 [o] | 4.5, 6.5, 11.5, 14, 18.5, 20.5 | opening card (lamps lit or not) |
| G/dialogue/dialogue_context.gd:156-170 [o] | 4, 6, 11, 14, 17, 19, 22 | `time_word`; also opening_director.gd:711 (inn title) and greetings |
| G/text/line_memory.gd:240-248 [o] | 330, 480, 1050, 1230 | lines tagged dawn/day/dusk/night; ambient_barks.json "dusk", "night" |
| W/settlement/settlement_voice.gd:227 [o] | 4-9, 18-23 | villagers' lines |
| V/we/we_weather_life.gd:276, V/we/valley_road_ahead.gd:324, 331 [o] | 5, 10, 13, 17, 21 | "rain by evening" |
| W/wild/places/valley_places.gd:2049 | nest activity | hour word on a nest |
| D/stories/stories.json:46-55 [d] | dawn 5-8, dusk 17.5-21, night 21-5... "Kept to the sky clock's phases" | WHEN a meeting may be held AND its words. night x9, dusk x4, dawn x2 in lines |
| D/ai/valley_weave.json:79, 87, 96, 171 | "Wait until dusk / first light ({until})", "sleep until first light ({wake})" | rest card. Text built from 18:00 and 07:00 |
| G/ui/strings/en_ui.json:8631 | "Rooms are let from dusk (18:00)" | fixed text |
| D/progression/homestead_live.json:115-122, valley_homes.json:111-122, rank_privileges.json:21, 128, 130 | "from dusk (18:00)", "until dawn" | fixed text |
| D/travel/road_travel_live.json:133, 143 | "The gate shuts at dusk", "after dark" | |
| en_ui.json:205, 475, 7863-7947, 8491, 9828, 9832; D/world/journey_starts.json:8, 33 | "dusk", "first light" | start cards say dusk while the start is 15:00 |
| D/surfacing/old_rites.json:86, 125, 238; wild_places.json:237-238, 1079; scenic.json:1554 | "after dark", "at dawn, and again at dusk" | true only if in_hours follows the sun |
| V/we/valley_we_roads.gd:169 | 420 | feast notice after 07:00 |

Loose dusk/dawn prose in story lines, dialogue and barks has no hour logic; I did not list every line.

### E. SOUND
| file:line | expression | what |
|---|---|---|
| G/audio/world/sound_facts.gd:85, 130 [o] | `night_of(hour)` | `f.night`: fires (+2 dB), folk voices, music choice (score_why.gd:29, 41 `> 0.6`), places |
| G/audio/world/places_rule.gd:125 [o] + D/audio/places.json | 41 curves on `night`, 57 on raw `hour` | birds, bees, cicadas (for example lark [4..20], blackbird peaks 4.4 and 19.3, thrush 4.7, cicadas 7-20) are LIGHT. `town_day` 5-20.5, `town_market` 6.5-17, `town_evening` 17.5-23.5, `town_night` are WORK |
| tools/audio_synth/place_mix.py:51-53, 205 [g] | a Python copy of night_of and HOURS | must change together; G/audio/world/tests/places_agree.json holds both to it |
| G/audio/soundscape/spatial_acoustics_director.gd:404-425 [o] | dawn 5-7, day 8-17, dusk 18-20 | dawn chorus and crickets. Hour from ai_director.gd:236-258 |
| W/nature/nature_voice.gd:46-65 [o] | rig night factor | songbirds, wolves, moths: follows |
| G/creatures/creature_voices.gd:198-212 via ai_director.gd:472 [g] | yard `_is_night` | dogs and foxes at night |
| G/audio/world/people_voice.gd:924-930 [o]; D/audio/people.json:1031 | 21 curfew, 10 feast, 6/9/12/15/18/21 | bells: WORK clock |
| G/audio/world/score_players.gd:74, 86; score.json:46 | [18, 24] | bard: WORK |

### F. TESTS
**Season of the test world (inferred, not run):** a unit test with a bare sim at day 0 is Spring. The rig's default is "Spring". A New Journey with `time.start_season` = "random" keeps offset 0; hearthfolk's core holidays are harvest_home (0.55) and bonfire_night (0.7), so it opens about day 196 of 360, early AUTUMN. Other cultures differ (fjordfolk summer/autumn, imperial spring/winter). Nothing found pins a season for most live tests.

| test | what it fixes | risk |
|---|---|---|
| G/tests/world/test_day_clock.gd :213-231, :240-290, :334-344 [o] | ARC: sun up exactly 05:30-19:00 in "Spring"; SMOOTH: max change per minute; 12 label hours; 08:30 "Crisp Morning", sun > 20 deg | RED unless spring keeps those numbers |
| G/tests/world/test_first_look.gd :284-301 [o], :353-356 [g] | sun x at 7.0 and 17.5, gold at 18.0, blue at 19.6, lamp > 0.9 at 18:00 | RED in summer and winter |
| G/tests/z/test_z_opening_hour.gd [o] | opening_line against night factor, "dusk" 18-21, windows at 21:00 | RED or meaningless |
| G/tests/z/test_z_stations_purse.gd:422-428 (SF1) [o] | 20:16 still day, 20:43 night; WildPlaces same as OrientationLine | RED by season |
| G/tests/w_travel/test_w_day_enough_live.gd (SUMMER) [o] | `_dark` = `sun_altitude_deg_for(h) <= 0`; DE1 there < 18:00; prints "sun down 19:00" | must take the season; easier in summer |
| G/tests/w_travel/test_w_day_enough_winter_live.gd (WINTER) [o] | DE4 home before the sun is down; DE5 at 17:30; DE6 wakes 07:00 | DE4 probably RED at 16:15. DE5 becomes trivial |
| G/tests/w_travel/probe_w_day_enough.gd [o] | light(season) | recount; docs written from it |
| G/tests/world/test_living_clock.gd:143, test_living_clock_valley.gd:100 [g] | 18:00 = "Amber Dusk"; 15:00 label | first RED |
| V/n/tests/test_n_time_e2e.gd:242, 262, 313 [g] | until dusk = 18:00, wake 07:00 | RED if the wait card follows the sun |
| G/tests/ui/test_first_morning.gd:128-156 [g] | "from dusk", < 18.0, "half past seven" | same |
| G/tests/townlife/test_town_work_time.gd:97 [g] | hint "18:00" | green while the watch stays on the clock |
| G/tests/pr/test_hungry_night.gd:113-186 [g] | waits to 20:35, is_dark | RED in summer |
| G/tests/life/test_life_captive.gd:103, 168; test_life_curfew.gd [g] | is_night 20/5; curfew 21-6 | first by season, second stays |
| G/tests/config_calendar/test_config_validator_and_calendar_hud.gd:403-420 (G16) [o] | 6 Dawn, 9 Morning, 12, 18 Dusk, 21 Night, 0 | RED if phases follow the sun |
| W/region/tests/test_land_haze.gd (always "Summer") [o] | haze at listed hours, `h >= 17.0` means dusk | the "dusk" checks become daytime |
| G/ai/tests/test_wild_keep_out.gd:64-79 [g] | 6.0 and 19.5 are twilight | RED by season |
| G/ai/tests/test_yard_animals.gd:185 (23:00); test_ai_round_three.gd:217-360 (12:30, 00:30) [g] | | safe |
| V/tests/test_we_sight_journey.gd:206, 289-321 [g] | lamp_hour = 18.5; dark at 23:00; 6.2 | :206 RED if lamp_hour changes; 6.2 is dark in winter |
| V/we/tests/test_we_open_sky.gd:34-191 (default "summer") [g] | heat at 6.5; mist by 07:00 and 10:00 | probably RED |
| G/tests/we/test_we_road_ahead.gd:345-354 [g] | words at 0, 6, 11, 16, 22 | RED if when_word changes |
| V/n/tests/test_n_waking_unit.gd:149 [g] | 5.2 counts as light | RED in winter |
| W/pois/tests/test_backlog_pois_integrated.gd:399-404 [g] | shrine 6-7 and 18-19 exactly | RED |
| G/audio/world/tests/test_world_sound.gd:104 (12, 1, 24.5), test_places_voice.gd + places_agree.json (198 moments) [g] | | the first safe; the second RED if night_of or the curves change |
| W/townlife/tests/test_town_sizes.gd:345-375, test_town_election_session.gd:143 [g] | bells from the data by season | green if data and code move together |
| G/tests/stories/test_story_hours.gd (23:00 night, 18:00, 19:00) [g] | | RED if stories' spans follow the sun |
| W/fauna/tests/test_fauna_ecology_integrated.gd:279 (19:00 dusk) [g]; W/region/tests/test_hamlet_hours.gd ("winter" = season 3) [g] | | check |
| G/tests/test_live_play_fixes_b.gd:375-409 [g] | clear, fog and sun energy at given snapshots | possibly RED |

About 100 more live test files only call `set_hour`/`pass_minutes` to reach an hour, or use WAKE_HOUR. I did not open them. They break only if the scene's rule moves off that hour.

### G. UNCLEAR
| what | why |
|---|---|
| WAKE_HOUR 7 / FIRST_LIGHT 5 / SLEEP_FROM 18 (valley_orientation.gd) | clock rules that call themselves light. Either keep the hours and change the words, or let the wait card aim at the sun. MAX_WAIT_MIN then needs about 16 h |
| Night watch 18/2/6 and paid night work 18-6 | shifts are work, but the texts say dusk and dawn |
| Fence 19-05, horse thief 21-05, affair 22-04, plot 21-04, night_waking 20.5-5.5 | crime wants the dark, but also sleeping people. In midsummer 21:00 is light |
| Town bells and the watch's day shift | already seasonal but coarse (whole hours; winter dusk 17, spec 16:15) |
| Curfew 21-6 | law by the clock; its reason is the dark |
| Companion camp 18-05, road camps 21-05, traffic bands | travellers stop when they cannot see |
| WeatherClimateSim temperature curve, warmest at 15:00 and coldest at 03:00 (:1639, :1426) | not light, but a longer day would change it |
| Stories' "dusk"/"night" spans | one table is both words and meeting hours; a changing window can close a meeting that somebody agreed to |
| ct.json keepers 18.5-6, 20.5-5.5 | night keepers: light or habit |
| `everyday_cantrips` "when": "dusk" (D/magic/prevalence.json:67) | I found no reader of it |

### Not opened, or only seen in grep
- Most `D/themes/fantasy/towns/kinds/*.json` (counted, not listed one by one), `D/stories/lines/*`, dialogue files.
- `D/ai/earth_ways.json` night values; the rest of npc_brain.gd after the smith; hamlet_schedule.gd (its own 300 s day cycle, a demo).
- Capture/showcase tools (`*/tools/`), `spikes/`, `reference/`, `ours/`: old copies or cameras with set hours.
- The self-contained "integrated" sims in livelihoods, crafting and world (apart from those listed): my numeric sweep found no other hour gates there, but I did not read them.
