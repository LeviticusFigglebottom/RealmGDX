# WE: what reads the weather (2026-12-23, on `claude/one` ad69750d3)

One sim draws the weather for the walked world: `WeatherClimateSim` (`game/world/weather/weather_climate_sim.gd`), held by `ValleySession.weather_sim`
(`valley_session.gd:57`, synced to the Chronicle's minute by `sync_weather_to_world`), saved in the journey's TRVL section. It turns every six game hours.

## Reads it already
| Who | Where | What |
|---|---|---|
| sky, fog, rain, light | `living_valley.gd` `apply_live_weather_to_scene`, `atmosphere_rig.gd` | draws it |
| sound bed | `world_hud_orchestrator.gd` `sync_soundscape_from_weather` | plays it |
| calendar, HUD line | `to_calendar_extra` | names it |
| the player's warmth and wet | `n/valley_needs.gd:314-325` | temperature and rain |
| the mill ferry | `valley_road_travel.gd:1568` | shut in listed states |
| hoof dust | `valley_mounts.gd:381` | wet ground raises none |
| fauna shown | `ai/ai_director.gd:201` | which beasts are about, by state and season |
| barks, companions' talk | `ai/ambient_bark_gate.gd:231`, `valley_companion_life.gd` | a line that suits it |
| crops, season's fish, manor weeks, herbs | `n/valley_land.gd:384`, `valley_manor.gd:557`, `valley_wilderness_sites.gd` | season, yields |

## Did not read it (this lane)
| What | Where it is decided | Evidence |
|---|---|---|
| fire in the valley's buildings | `valley_matter_site.gd`, `valley_fire_crew.gd`, `matter/fire_response.gd` | no word of weather, wind or rain in them; `WeatherClimateSim.apply_to_matter_sim` had no caller in the walked world |
| arrows | `combat/ranged_arrow_projectile.gd`, `living_valley.gd` `_solve_shot` | gravity only |
| who sees a crime | `people/crime_witness.gd:43` | fixed 18 m (10 m lenient), day and night, in fog too |
| who notices the player | `valley_combat_encounters.gd:40,41` (22 m, 18 m), `monsters/monster_ai.gd:413` | fixed |
| pace of the player, his horse, carts, hosts | `horse_body.gd`, `valley_road_travel.gd` `road_pace`, `valley_session.gd` `plan_settlement_travel` | no ground wetness existed at all |
| passes | the road graph | never shut |
| caravans | `chronicle/src/sys_economy.cpp:751` | delayed by a season's dice of their own; the word for it (`valley_economy_news.gd:55`) is by season, whatever the sky does. Two sources |
| townspeople | `ai/valley_residents.gd` | same streets in a storm as in sun (`bubble_ai_director.gd` has the rule, unused here) |
| lightning | `rendering/weather/lightning_fx.gd` | a flash; nothing burns |

## The rule from here on
`WeatherActs` (`game/world/weather/weather_acts.gd`, numbers in `data/world/weather_acts.json`) is the only place a rule asks. It reads the same sim, never rolls, keeps nothing.
The sim itself now keeps the ground (wet, snow, ice, snow on the passes), stepped by its own hours and saved with it; `peek_turns` tells truly what comes next.
Knob `weather.consequences` (0 = as before, 1 = default, 2 = harsh).
