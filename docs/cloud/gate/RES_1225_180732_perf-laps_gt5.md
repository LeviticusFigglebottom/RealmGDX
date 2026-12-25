# Result 1225_180732_perf-laps_gt5 (final, 18:33 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 18:18 UTC, whole; the machine of the two perf-who rides, nothing beside it
- claude/prod-perf-laps @ c716768c; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| ride_7_minutes_with_laps | exit 0 | 623 | 0.0 | 0 | 0 |

### ride_7_minutes_with_laps: 130 lines
```
 game/tools/perf/long_ride.gd | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
exit 0; script errors in the log: 0
LEG to hamlet_1 (25 houses), 95 s, 2825 frames: middle 29.1, 99th 89.8, 99.9th 717.8, longest 855 ms; over 33 / 50 / 100 ms: 1040 / 245 / 21; the card middle 0.0, 99th 0.0 ms; memory 3181 MB, card 0 MB
LEG to hamlet_2 (26 houses), 215 s, 6233 frames: middle 30.7, 99th 78.7, 99.9th 143.7, longest 1788 ms; over 33 / 50 / 100 ms: 2739 / 598 / 17; the card middle 0.0, 99th 0.0 ms; memory 4047 MB, card 0 MB
LEG to (the time is out), 110 s, 3254 frames: middle 29.0, 99th 80.6, 99.9th 156.5, longest 321 ms; over 33 / 50 / 100 ms: 1388 / 272 / 14; the card middle 0.0, 99th 0.0 ms; memory 3996 MB, card 0 MB
LEG to ALL, 420 s, 12312 frames: middle 29.8, 99th 81.4, 99.9th 188.0, longest 1788 ms; over 33 / 50 / 100 ms: 5167 / 1115 / 52; the card middle 0.0, 99th 0.0 ms; memory 3996 MB, card 0 MB
LAP   5.873 ms a frame,   24624 times,  138.1 ms at most  living_valley._process | if not _in_dungeon:
LAP   5.089 ms a frame,   12312 times,  137.9 ms at most  valley_life.tick | for n: String in _order:
LAP   5.028 ms a frame,   12312 times, 1745.9 ms at most  living_valley._process | if ai_director != null and is_instance_valid(ai_director):
LAP   1.528 ms a frame,   12312 times,   91.1 ms at most  living_valley._process | ValleyWarBand.of(self).frame(dt)  # P5 war band: the band's bodies, or
LAP   1.459 ms a frame,   12312 times,   14.5 ms at most  life | wayside
LAP   1.388 ms a frame,   12312 times,   19.9 ms at most  living_valley._process | _tick_live_combat(dt)
LAP   0.932 ms a frame,   12312 times,    9.5 ms at most  living_valley._tick_live_combat | if not _in_dungeon and combat_encounters != null and is_instance_valid
LAP   0.850 ms a frame,   12312 times, 1714.2 ms at most  ai_director.tick | if settlements != null:
LAP   0.838 ms a frame,   12312 times,   20.8 ms at most  ai_director.tick | if wildlife != null:
LAP   0.620 ms a frame,   12312 times,  123.9 ms at most  life | townlife
LAP   0.607 ms a frame,   12312 times,  267.1 ms at most  ai_director.tick | if residents != null:
LAP   0.603 ms a frame,   12312 times,   86.1 ms at most  life | roadlife
LAP   0.457 ms a frame,   12312 times,    4.8 ms at most  ai_director.tick | if region_fauna != null:
LAP   0.454 ms a frame,   12312 times,    5.4 ms at most  ai_director.tick | if roadside_travellers != null:
LAP   0.431 ms a frame,   12312 times,    4.5 ms at most  ai_director.tick | if traffic != null:
LAP   0.381 ms a frame,   12312 times,   58.1 ms at most  life | places
LAP   0.363 ms a frame,   12312 times,    3.6 ms at most  ai_director.tick | if nav != null and not _nav_warm:
LAP   0.266 ms a frame,   12312 times,   19.0 ms at most  life | stories
LAP   0.259 ms a frame,   12312 times,    6.8 ms at most  ai_director.tick | if voices != null:
LAP   0.250 ms a frame,   12312 times,    4.6 ms at most  life | magic
LAP   0.216 ms a frame,   12312 times,    5.0 ms at most  living_valley._process | if player_actor != null and is_instance_valid(player_actor):
LAP   0.184 ms a frame,   12312 times,    1.2 ms at most  life | plots
LAP   0.176 ms a frame,   12312 times,    7.8 ms at most  ai_director.tick | if yard != null:
LAP   0.174 ms a frame,   12312 times,   15.6 ms at most  life | villains
LAP   0.169 ms a frame,   12312 times,    4.3 ms at most  valley_life.tick | if a != null and is_instance_valid(a):
LAP   0.147 ms a frame,   12312 times,    8.3 ms at most  living_valley._process | ValleyOrientation.of(self).tick(dt)  # prod-quest: the orientation que
LAP   0.136 ms a frame,   12312 times,    6.8 ms at most  life | companions
LAP   0.135 ms a frame,   12312 times,    4.2 ms at most  living_valley._tick_live_combat | _combat_sys_accum = CombatSysLiveBridge.feed(combat_sys, local_slot, p
LAP   0.119 ms a frame,   12312 times,    0.9 ms at most  life | wild
LAP   0.119 ms a frame,   12312 times,   28.1 ms at most  ai_director.tick | if settlement_animals != null:
LAP   0.109 ms a frame,   12312 times,    6.8 ms at most  living_valley._process | if _hud_accum >= 0.25:
LAP   0.103 ms a frame,   12312 times,    2.3 ms at most  ai_director.tick | if weather_life != null:
LAP   0.097 ms a frame,   12312 times,    3.7 ms at most  ai_director.tick | if not listener.is_empty():
LAP   0.089 ms a frame,   12312 times,    3.6 ms at most  living_valley._process | if ThemeTown.runs('siege'):
LAP   0.083 ms a frame,   12312 times,    4.0 ms at most  living_valley._process | ValleyFirstHour.of(self).tick(dt)  # cloud Z first hour: one goal on s
LAP   0.079 ms a frame,   12312 times,    6.9 ms at most  life | skill_book
LAP   0.073 ms a frame,   12312 times,    1.6 ms at most  life | property
LAP   0.069 ms a frame,   12312 times,    3.1 ms at most  life | factions
LAP   0.062 ms a frame,   12312 times,    2.9 ms at most  life | skills
LAP   0.061 ms a frame,   12312 times,    1.3 ms at most  living_valley._tick_live_combat | if weapon_trail_vfx != null and is_instance_valid(weapon_trail_vfx):
LAP   0.056 ms a frame,   12312 times,    1.6 ms at most  living_valley._tick_live_combat | if fsm != null and CombatProfiles.has_archetype(active_arch):
LAP   0.056 ms a frame,   12312 times,    0.7 ms at most  living_valley._tick_live_combat | var active_arch := _active_archetype()
LAP   0.051 ms a frame,   12312 times,    5.8 ms at most  life | open_sky
LAP   0.050 ms a frame,   12312 times,    0.4 ms at most  living_valley._process | if autosave_manager != null and enable_autosave and not is_automated_m
LAP   0.049 ms a frame,   12312 times,    2.5 ms at most  living_valley._process | _sync_district_banner(false)
LAP   0.042 ms a frame,   12312 times,    0.5 ms at most  life | law
LAP   0.040 ms a frame,   12312 times,    3.0 ms at most  living_valley._process | if not _in_dungeon and road_encounters != null and is_instance_valid(r
LAP   0.038 ms a frame,   12312 times,    6.1 ms at most  life | night
LAP   0.033 ms a frame,   12312 times,    0.3 ms at most  ai_director.tick | if poi_people != null:
LAP   0.032 ms a frame,   12312 times,   28.2 ms at most  life | earth_ways
LAP   0.030 ms a frame,   12312 times,    3.8 ms at most  ai_director.tick | clock.advance(dt)
LAP   0.028 ms a frame,   12312 times,    4.5 ms at most  life | rumours
LAP   0.026 ms a frame,   12312 times,  102.9 ms at most  life | hamlets
LAP   0.025 ms a frame,   12312 times,    3.7 ms at most  life | matters
LAP   0.025 ms a frame,   12312 times,   10.1 ms at most  ai_director.tick | if wild != null:
LAP   0.024 ms a frame,   12312 times,    5.0 ms at most  life | home_visits
LAP   0.024 ms a frame,   12312 times,    1.6 ms at most  living_valley._process | ValleyAwareness.of(self).tick(dt)  # cloud T: the awareness eye
LAP   0.020 ms a frame,   12312 times,    4.0 ms at most  life | villages
LAP   0.020 ms a frame,   12312 times,    0.1 ms at most  living_valley._tick_live_combat | var has_shield := bool(weapon_loadout.get_active_loadout().get('has_sh
LAP   0.018 ms a frame,    1540 times,    0.4 ms at most  living_valley._refresh_hud_if_dirty | var sig := _compute_hud_dirty_signature()
LAP   0.016 ms a frame,   12312 times,   47.2 ms at most  living_valley._process | _dungeon_ahead_tick(dt)
LAP   0.014 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | for a_v: Variant in actors:
LAP   0.014 ms a frame,   12312 times,    2.6 ms at most  life | council_hall
LAP   0.014 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | var listener := _listener()
LAP   0.014 ms a frame,   12312 times,    0.4 ms at most  life | realm_laws
LAP   0.013 ms a frame,   12312 times,    0.2 ms at most  life | captive
LAP   0.013 ms a frame,   12312 times,    0.3 ms at most  life | hungry_night
LAP   0.013 ms a frame,   12312 times,    3.2 ms at most  life | pleas
LAP   0.013 ms a frame,   12312 times,    0.3 ms at most  life | horses
LAP   0.012 ms a frame,   12312 times,    0.4 ms at most  life | lives
LAP   0.012 ms a frame,   12312 times,    0.3 ms at most  life | entering
LAP   0.012 ms a frame,   12312 times,    2.8 ms at most  living_valley._tick_live_combat | if active_arch == 'recurve_bow' or Throwing.model(_equipped_world_weap
LAP   0.011 ms a frame,   12312 times,    0.4 ms at most  life | ways_down
LAP   0.010 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | _perf_record(parts, tp - t0)
LAP   0.009 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | gate.tick(dt)
LAP   0.008 ms a frame,   12312 times,    0.2 ms at most  living_valley._tick_live_combat | wind_aim.tick(self, dt, _shot_in_hand(drawing, active_arch))
LAP   0.008 ms a frame,   12312 times,    0.2 ms at most  life | hunting
LAP   0.008 ms a frame,   12312 times,    6.5 ms at most  living_valley._process | if _look_t > 2.0 and not _in_dungeon and world.region != null and worl
LAP   0.008 ms a frame,   12312 times,    0.2 ms at most  life | habits
LAP   0.008 ms a frame,   12312 times,    0.5 ms at most  life | onward
LAP   0.007 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | var actors := _players()
LAP   0.007 ms a frame,   12312 times,    0.1 ms at most  life | town_sights
LAP   0.006 ms a frame,   12312 times,    0.2 ms at most  living_valley._tick_live_combat | if fsm != null and not frozen:
LAP   0.006 ms a frame,   12312 times,    0.1 ms at most  living_valley._tick_live_combat | var prof := _active_combat_profile()
LAP   0.005 ms a frame,   12312 times,    4.2 ms at most  life | named
LAP   0.005 ms a frame,   12312 times,    0.1 ms at most  life | thief
LAP   0.005 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | if nav != null and WalkRound.sync(nav):
LAP   0.005 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | tr = _part(parts, 'residents.valley', tr)
LAP   0.005 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | if combat != null and is_instance_valid(combat) and not threats.is_emp
LAP   0.005 ms a frame,   12312 times,    0.1 ms at most  life | any_sword
LAP   0.004 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | tp = _part(parts, 'wildlife', tp)
LAP   0.004 ms a frame,   12312 times,    0.1 ms at most  living_valley._tick_live_combat | if player_ctrl != null and is_instance_valid(player_ctrl):
LAP   0.004 ms a frame,   12312 times,    0.2 ms at most  living_valley._tick_live_combat | if not player_actor.anim_event.is_connected(_on_hero_beat):
LAP   0.003 ms a frame,   12312 times,    0.3 ms at most  living_valley._process | if not _ready_done or session == null or world == null:
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | tr = _part(parts, 'residents.settlements', tr)
LAP   0.003 ms a frame,   12312 times,    0.0 ms at most  life | stealth
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  living_valley._process | _sync_form_vfx(dt)
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | tr = _part(parts, 'residents.roadside', tr)
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  life | carters
LAP   0.003 ms a frame,   24624 times,    0.1 ms at most  living_valley._tick_live_combat | if player_actor.anim != null:
LAP   0.003 ms a frame,   12312 times,    0.3 ms at most  ai_director.tick | var t0 := _now_us()
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  ai_director.tick | tp = _part(parts, 'traffic', tp)
LAP   0.003 ms a frame,   12312 times,    0.1 ms at most  living_valley._tick_live_combat | if player_actor.anim != null and fsm != null:
LAP   0.003 ms a frame,   12312 times,    3.8 ms at most  living_valley._tick_live_combat | player_actor.parry_judge = _player_parry_open if combat_sys != null el
LAP   0.002 ms a frame,   12312 times,    0.1 ms at most  living_valley._process | world.pump_streamer(1, 2000)
LAP   0.002 ms a frame,   12312 times,    0.0 ms at most  ai_director.tick | tp = _part(parts, 'voices', tp)
LAP   0.002 ms a frame,   12312 times,    0.0 ms at most  ai_director.tick | tp = _part(parts, 'barks', tp)
LAP   0.002 ms a frame,   12312 times,    0.0 ms at most  ai_director.tick | _part(parts, 'residents.places', tr)
LAP   0.001 ms a frame,   12312 times,    0.0 ms at most  living_valley._tick_live_combat | player_actor.strike_host = _on_hero_strike
LAP   0.001 ms a frame,   12312 times,    0.0 ms at most  ai_director.tick | tp = _part(parts, 'residents', tp)
--- the first 12 WHO lines
WHO 12312 frames, 33.66 ms each: 33.65 ms of them told below
WHO  14.717 ms a frame,   1.00 turns a frame  living_valley.gd
WHO   3.148 ms a frame,   2.00 turns a frame  rig_actor.gd (step)
WHO   3.129 ms a frame,   1.00 turns a frame  valley_band_view.gd
WHO   1.774 ms a frame,   8.27 turns a frame  horse_body.gd (step)
WHO   1.666 ms a frame,   1.00 turns a frame  region_pager.gd
WHO   1.107 ms a frame,   1.00 turns a frame  valley_hud.gd
WHO   0.707 ms a frame,   2.00 turns a frame  between the picture and the step (the wait for the screen, input)
WHO   0.561 ms a frame,   2.00 turns a frame  player_controller.gd (step)
WHO   0.501 ms a frame,   2.00 turns a frame  valley_saddle.gd (step)
WHO   0.366 ms a frame,   1.00 turns a frame  player_controller.gd
WHO   0.365 ms a frame,   2.00 turns a frame  valley_family.gd (step)
```
