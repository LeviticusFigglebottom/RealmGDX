<#
.SYNOPSIS
    Unified strictly-headless Godot + Python hygiene regression runner for RealmGDX (Windows).

.DESCRIPTION
    Runs core engine, persistence, determinism, audio, UI-skin, release-smoke, and static
    hygiene gates in one reproducible command with zero GUI windows. Useful both for local
    CI checks and for Phase 3 overhaul integration sign-off.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1
    powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1 -Profile full
    powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1 -SkipPython
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1 -Jobs 6
    Six suites at once. Each worker has its own APPDATA and TEMP (.userdata/ci/w<n>), so user:// saves, caches and temp
    files never meet. Every suite's output goes to .userdata/ci/logs/<name>.log and is printed whole when it ends.
    A suite that fails is run once more alone at the end (-NoRetry skips that): one that then passes is reported as
    LOAD (it only fails on a busy machine), any other as FAIL. The exit code is 1 when anything is FAIL.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/ci/run_godot_headless_ci.ps1 -Jobs 6 -Only test_waystone_stones,test_prop_collision
#>
[CmdletBinding()]
param(
    [ValidateSet("core", "full")]
    [string]$Profile = "core",
    [string]$GodotExe = "",
    [string]$PythonExe = "python",
    [switch]$SkipPython,
    [switch]$FailFast,
    [ValidateRange(1, 32)]
    [int]$Jobs = 1,
    # Seconds before a suite is killed and counted as failed (parallel mode).
    [int]$SuiteTimeout = 1800,
    [switch]$NoRetry,
    # Run only these suites, by name (comma separated).
    [string[]]$Only = @(),
    # A program each suite is started through (parallel mode), for a machine that shares Godot slots between worktrees.
    # It is called as: bash <SlotWrapper> -t <seconds> -- <godot> <args>
    [string]$SlotWrapper = "",
    [string]$BashExe = "bash"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Continue"

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..\..")).Path
$gameDir = Join-Path $repoRoot "game"

function Resolve-GodotConsole {
    param([string]$Requested)
    if ($Requested -and (Test-Path -LiteralPath $Requested)) {
        return (Resolve-Path -LiteralPath $Requested).Path
    }
    if ($env:GODOT_EXE -and (Test-Path -LiteralPath $env:GODOT_EXE)) {
        return (Resolve-Path -LiteralPath $env:GODOT_EXE).Path
    }
    $glob = Join-Path $env:USERPROFILE "Tools\godot-*\Godot*_win64_console.exe"
    $found = @(Get-ChildItem -Path $glob -ErrorAction SilentlyContinue | Sort-Object FullName -Descending)
    if ($found.Count -gt 0) {
        return $found[0].FullName
    }
    throw "Could not locate Godot 4.8+ console executable. Pass -GodotExe or set `$env:GODOT_EXE."
}

$godot = Resolve-GodotConsole -Requested $GodotExe

$godotSuites = @(
    # Cloud Z: every script compiles, tests included (merges broke three unseen; about 1 min).
    @{ Name = "test_every_script_loads"; Script = "res://tests/test_every_script_loads.gd" },
    @{ Name = "test_life_stealth"; Script = "res://tests/life/test_life_stealth.gd" },
    @{ Name = "test_life_lock_purse"; Script = "res://tests/life/test_life_lock_purse.gd" },
    @{ Name = "test_life_locks"; Script = "res://tests/life/test_life_locks.gd" },
    @{ Name = "test_locks_country"; Script = "res://tests/life/test_locks_country.gd" },
    @{ Name = "test_weather_acts"; Script = "res://world/weather/tests/test_weather_acts.gd" },
    @{ Name = "test_we_house_unit"; Script = "res://tests/life/test_we_house_unit.gd" },
    @{ Name = "test_we_beast_fear"; Script = "res://tests/we/test_we_beast_fear.gd" },
    # Cloud WE: the wind on arrows, the mark that shows it, its planted faults (seconds).
    @{ Name = "test_we_wind_shot"; Script = "res://scenes/valley/we/tests/test_we_wind_shot.gd" },
    @{ Name = "test_we_roads_unit"; Script = "res://tests/we/test_we_roads_unit.gd" },
    @{ Name = "test_we_water_unit"; Script = "res://tests/we/test_we_water_unit.gd" },
    # Cloud WE: what keeps the weather off, at every kind of place (a minute).
    @{ Name = "test_we_shelter"; Script = "res://tests/we/test_we_shelter.gd" },
    @{ Name = "test_we_front"; Script = "res://tests/we/test_we_front.gd" },
    @{ Name = "test_we_land_snow"; Script = "res://tests/we/test_we_land_snow.gd" },
    @{ Name = "test_we_road_ahead"; Script = "res://tests/we/test_we_road_ahead.gd" },
    # Cloud WE: a roof on every kilometre of road, asked of country number 3 and later; of an earlier one it is measured.
    @{ Name = "test_we_roof_every_km"; Script = "res://tests/we/test_we_roof_every_km.gd" },
    @{ Name = "test_snow_weather"; Script = "res://world/region/tests/test_snow_weather.gd" },
    @{ Name = "test_weather_lands"; Script = "res://world/weather/tests/test_weather_lands.gd" },
    @{ Name = "test_we_horse_unit"; Script = "res://scenes/valley/we/tests/test_we_horse_unit.gd" },
    @{ Name = "test_we_sight"; Script = "res://scenes/valley/tests/test_we_sight.gd" },
    # Cloud WE: heat, lightning on a height, dawn mist, gales, the land ahead: the rules (seconds).
    @{ Name = "test_we_open_sky"; Script = "res://scenes/valley/we/tests/test_we_open_sky.gd" },
    @{ Name = "test_foes_come"; Script = "res://scenes/valley/tests/test_foes_come.gd" },
    @{ Name = "test_barrow_pieces"; Script = "res://scenes/valley/tests/test_barrow_pieces.gd" },
    @{ Name = "test_bout_and_guard"; Script = "res://scenes/valley/tests/test_bout_and_guard.gd" },
    @{ Name = "test_door_in_a_fight"; Script = "res://scenes/valley/tests/test_door_in_a_fight.gd" },
    @{ Name = "test_aldric_sweep"; Script = "res://scenes/valley/tests/test_aldric_sweep.gd" },
    @{ Name = "test_pressed_home"; Script = "res://combat/tests/test_pressed_home.gd" },
    @{ Name = "test_yard_lessons_near"; Script = "res://scenes/valley/tests/test_yard_lessons_near.gd" },
    @{ Name = "test_sk_no_will"; Script = "res://tests/sk/test_sk_no_will.gd" },
    @{ Name = "test_every_foe_hurts"; Script = "res://scenes/valley/tests/test_every_foe_hurts.gd" },
    @{ Name = "test_bare_foes_aim"; Script = "res://scenes/valley/tests/test_bare_foes_aim.gd" },
    @{ Name = "test_shots_and_shrubs"; Script = "res://combat/tests/test_shots_and_shrubs.gd" },
    @{ Name = "test_shots_fly_through"; Script = "res://world/foliage/tests/test_shots_fly_through.gd" },
    @{ Name = "test_plant_bodies"; Script = "res://world/nature/tests/test_plant_bodies.gd" },
    @{ Name = "test_plants_in_place"; Script = "res://world/nature/tests/test_plants_in_place.gd" },
    @{ Name = "test_slip_out"; Script = "res://actors/player/tests/test_slip_out.gd" },
    @{ Name = "test_step_slopes"; Script = "res://actors/player/tests/test_step_slopes.gd" },
    @{ Name = "test_snow_rule"; Script = "res://world/nature/tests/test_snow_rule.gd" },
    @{ Name = "test_boles"; Script = "res://world/nature/tests/test_boles.gd" },
    @{ Name = "test_rock_body"; Script = "res://world/nature/tests/test_rock_body.gd" },
    @{ Name = "test_falls_rim"; Script = "res://world/nature/tests/test_falls_rim.gd" },
    @{ Name = "test_noise_seams"; Script = "res://world/grammar/tests/test_noise_seams.gd" },
    @{ Name = "test_old_ground"; Script = "res://world/grammar/tests/test_old_ground.gd" },
    @{ Name = "test_falls_footing"; Script = "res://world/nature/tests/test_falls_footing.gd" },
    @{ Name = "test_work_free"; Script = "res://actors/player/tests/test_work_free.gd" },
    @{ Name = "test_work_free_notch"; Script = "res://actors/player/tests/test_work_free_notch.gd" },
    @{ Name = "test_rock_bars"; Script = "res://world/region/tests/test_rock_bars.gd" },
    @{ Name = "test_rock_in_country"; Script = "res://world/region/tests/test_rock_in_country.gd" },
    @{ Name = "test_overhaul_p4_valley_world"; Script = "res://scenes/valley/tests/test_overhaul_p4_valley_world.gd" },
    @{ Name = "lint_player_singleton"; Script = "res://actors/player/tests/lint_player_singleton.gd" },
    @{ Name = "test_step0_core"; Script = "res://core/tests/test_step0_core.gd" },
    @{ Name = "test_water_query_wired"; Script = "res://scenes/valley/tests/test_water_query_wired.gd" },
    @{ Name = "test_data_packs"; Script = "res://core/tests/test_data_packs.gd" },
    @{ Name = "test_mod_pack_multi_layer_stress"; Script = "res://core/tests/test_mod_pack_multi_layer_stress.gd" },
    @{ Name = "test_commands"; Script = "res://core/commands/tests/test_commands.gd" },
    # c-theme (B5): theme data paths follow GameSession.theme_id, byte-identical under fantasy, fallback for partial packs.
    @{ Name = "test_theme_data"; Script = "res://themes/tests/test_theme_data.gd" },
    # c-theme: quest, rumour-contract and chronicle-tag text under fantasy is byte-identical to the producers before their
    # tables moved to data/themes/fantasy/ (digests taken on integration 11bc98df; ~1 min, boots a Chronicle).
    @{ Name = "test_theme_fantasy_digest"; Script = "res://themes/tests/test_theme_fantasy_digest.gd" },
    # cloud T theme (B5): the second theme from New Journey to the walked world by player commands: its Setting button,
    # its words, its own building types, its data-defined builder op, barter, its quest, save/load (~3-4 min, boots a valley).
    @{ Name = "test_b5_second_theme_journey"; Script = "res://themes/tests/test_b5_second_theme_journey.gd" },
    # cloud T world2 (row 14): the start town grown from the second theme's data (structures/town.json), no site of the default's.
    @{ Name = "test_theme_town_build"; Script = "res://themes/tests/test_theme_town_build.gd" },
    # The second theme's small world from the Title by key events only: two days, a choice, F5/F9, Continue, and a sweep
    # that finds the default theme's words in anything drawn (planted) (~10 min).
    @{ Name = "test_camp_e2e"; Script = "res://themes/tests/test_camp_e2e.gd" },
    # Five days there by keys: each has its cause, its choice and what comes of it; nobody says a thing twice (planted) (~25 min on a shared box: --timeout 3600).
    @{ Name = "test_camp_days_e2e"; Script = "res://themes/tests/test_camp_days_e2e.gd" },
    # The same start with the data-only pack examples/shore_traders, turned on in the Mods page by keys (~6 min).
    @{ Name = "test_camp_mod_e2e"; Script = "res://themes/tests/test_camp_mod_e2e.gd" },
    # P68: four days in that world by keys: goods pay for work, a bed, a place and a wrong; no word for coin (planted) (~8 min).
    @{ Name = "test_camp_pay_e2e"; Script = "res://themes/tests/test_camp_pay_e2e.gd" },
    # The camp's country by keys and mouse: spears lent, a deer hunted and cut up, the wolves fought, places found, F5/F9, and what
    # people say of it; nothing drawn speaks of the default theme, its law or its money (planted) (~9 min: --timeout 1500).
    @{ Name = "test_camp_wild_e2e"; Script = "res://themes/tests/test_camp_wild_e2e.gd" },
    # A blow and a killing in that camp, which has no watch: its own words, the price of a life, who follows the dead (~5 min).
    @{ Name = "test_camp_wrong_e2e"; Script = "res://themes/tests/test_camp_wrong_e2e.gd" },
    # Nobody is caught in a doorway of the camp: at everything that stands there from every side, and off again (planted) (~6 min).
    @{ Name = "test_camp_no_trap"; Script = "res://themes/tests/test_camp_no_trap.gd" },
    # V173: the example mod's seventh world preset, begun from the Title by keys; five broken ones refused with words (~6 min).
    @{ Name = "test_pack_preset_e2e"; Script = "res://tests/modkit/test_pack_preset_e2e.gd" },
    # V173: the same journey with the mod switched off: it goes on by what its save kept, and says so (~3 min).
    @{ Name = "test_pack_preset_off_e2e"; Script = "res://tests/modkit/test_pack_preset_off_e2e.gd" },
    # A pack that names what is not there is refused; the title and the Mods page say so, and where the folder lies (planted) (~1 min).
    @{ Name = "test_pack_refs"; Script = "res://tests/modkit/test_pack_refs.gd" },
    # cloud W ledger (T B5): barter goods are ItemLedger goods (src t_theme): New Journey in the second theme, E at the ring,
    # I shows them, F5/F9, trade back, an old PLYR theme_sites save migrates once, planted second copy caught (~3-4 min).
    @{ Name = "test_w_ledger_barter"; Script = "res://tests/w_ledger/test_w_ledger_barter.gd" },
    # M10: a live ValleySession under the data theme data/themes/prehistoric, barter quotes, Format-3 save/reload (~1 min).
    @{ Name = "test_m10_prehistoric_session_e2e"; Script = "res://themes/tests/test_m10_prehistoric_session_e2e.gd" },
    # cloud T theme (B5): ThemeData over_default layers, data-defined builder ops (planted bad steps), theme discovery.
    @{ Name = "test_theme_data_layers_ops"; Script = "res://themes/tests/test_theme_data_layers_ops.gd" },
    # M10 gate: zero core fork, barter on the live price vector, pluggable ops, 3 building types walkable, UiSkin WCAG.
    @{ Name = "test_m10_second_theme_gate"; Script = "res://themes/tests/test_m10_second_theme_gate.gd" },
    @{ Name = "test_zero_raw_rng_determinism"; Script = "res://tests/test_zero_raw_rng_determinism.gd" },
    @{ Name = "test_world_grammar"; Script = "res://tests/world/test_world_grammar.gd" },
    # valley-crash: the craft workers' shared caches under a forced first-touch race, a few craft jobs and one
    # valley load/free (about 2 minutes); the long version is in the full profile.
    @{ Name = "test_valley_load_stress"; Script = "res://tests/world/test_valley_load_stress.gd" },
    # ci3: a building read back from the craft volume cache and the finished-prefab cache equals the one grown fresh
    # (per key: collision, metadata, merged surfaces), with planted faults (about 15 s).
    @{ Name = "test_craft_cache_roundtrip"; Script = "res://tests/world/test_craft_cache_roundtrip.gd" },
    # The walked town's named houses, furnished for who lives there: people, pieces, a walk to each, the same outside (about 40 s); then the player's body through all four doors.
    @{ Name = "test_homes_inside"; Script = "res://world/grammar/tests/test_homes_inside.gd" },
    # Every kind of home of every people, grown for the player to own: a bed, a chest and a fire, each walked to (cloud X).
    @{ Name = "test_own_rooms"; Script = "res://world/grammar/tests/test_own_rooms.gd" },
    @{ Name = "test_homes_enter"; Script = "res://tests/townlife/test_homes_enter.gd" },
    @{ Name = "test_day_clock"; Script = "res://tests/world/test_day_clock.gd" },
    # World track round three: road grade, Belorgard density, falls, field determinism; the walkable Flagon and its door contract; dry landmarks.
    @{ Name = "test_valley_ground"; Script = "res://tests/world/test_valley_ground.gd" },
    @{ Name = "test_load_paths"; Script = "res://tests/world/test_load_paths.gd" },
    @{ Name = "test_tavern_interior"; Script = "res://tests/world/test_tavern_interior.gd" },
    @{ Name = "test_landmarks_dry"; Script = "res://tests/world/test_landmarks_dry.gd" },
    # WS4 living clock: the Chronicle follows the sky (session gates, then the real valley scene, ~90 s).
    @{ Name = "test_living_clock"; Script = "res://tests/world/test_living_clock.gd" },
    @{ Name = "test_living_clock_valley"; Script = "res://tests/world/test_living_clock_valley.gd" },
    # QA AUDIT_12: a refused debt outlives a visit he was away for; a load or a long sleep in the middle of the quests' round (30 s).
    @{ Name = "test_q13_round_and_debt"; Script = "res://tests/qa/pt13/test_q13_round_and_debt.gd" },
    @{ Name = "test_config_validator_and_calendar_hud"; Script = "res://tests/config_calendar/test_config_validator_and_calendar_hud.gd" },
    # Lane c-config (docs/slice/config/README.md): New Journey's rules govern the live world. The menu offers only rules
    # something reads (schema `reach`); each live rule's two values give two results on the valley path; each Chronicle
    # rule grows a different realm (about 2-7 min, 46 knobs x 20 years); the hamlet takes the journey's rules too.
    @{ Name = "test_config_menu_offer"; Script = "res://tests/config_live/test_config_menu_offer.gd" },
    @{ Name = "test_config_live_people"; Script = "res://tests/config_live/test_config_live_people.gd" },
    @{ Name = "test_config_live_quests"; Script = "res://tests/config_live/test_config_live_quests.gd" },
    @{ Name = "test_config_live_magic"; Script = "res://tests/config_live/test_config_live_magic.gd" },
    @{ Name = "test_config_live_combat"; Script = "res://tests/config_live/test_config_live_combat.gd" },
    @{ Name = "test_config_live_camera"; Script = "res://tests/config_live/test_config_live_camera.gd" },
    @{ Name = "test_config_live_combat_valley"; Script = "res://tests/config_live/test_config_live_combat_valley.gd" },
    @{ Name = "test_config_live_road_sims"; Script = "res://tests/config_live/test_config_live_road_sims.gd" },
    @{ Name = "test_config_live_wilds"; Script = "res://tests/config_live/test_config_live_wilds.gd" },
    @{ Name = "test_first_rules"; Script = "res://scenes/menu/tests/test_first_rules.gd" },
    @{ Name = "test_preset_rules_reach"; Script = "res://tests/config_live/test_preset_rules_reach.gd" },
    @{ Name = "test_town_world"; Script = "res://people/tests/test_town_world.gd" },
    @{ Name = "test_settings_dead_no_more"; Script = "res://tests/pr/test_settings_dead_no_more.gd" },
    @{ Name = "test_three_difficulties"; Script = "res://tests/pr/test_three_difficulties.gd" },
    @{ Name = "test_merchant_shop"; Script = "res://tests/pr/test_merchant_shop.gd" },
    @{ Name = "test_news_has_words"; Script = "res://tests/pr/test_news_has_words.gd" },
    @{ Name = "test_town_feast"; Script = "res://tests/pr/test_town_feast.gd" },
    @{ Name = "test_household_service"; Script = "res://tests/pr/test_household_service.gd" },
    @{ Name = "test_q10_yard_spell"; Script = "res://tests/qa/pt10/test_q10_yard_spell.gd" },
    @{ Name = "test_q11_law_on_the_road"; Script = "res://tests/qa/pt11/test_q11_law_on_the_road.gd" },
    @{ Name = "test_guided_road_laws"; Script = "res://tests/pr/test_guided_road_laws.gd" },
    @{ Name = "test_yard_dark_age"; Script = "res://tests/pr/test_yard_dark_age.gd" },
    @{ Name = "test_kin_greets"; Script = "res://tests/pr/test_kin_greets.gd" },
    @{ Name = "test_kin_greets_2"; Script = "res://tests/pr/test_kin_greets_2.gd" },
    @{ Name = "test_kin_greets_3"; Script = "res://tests/pr/test_kin_greets_3.gd" },
    @{ Name = "test_kin_greets_4"; Script = "res://tests/pr/test_kin_greets_4.gd" },
    @{ Name = "test_kin_greets_5"; Script = "res://tests/pr/test_kin_greets_5.gd" },
    @{ Name = "test_kin_greets_servant"; Script = "res://tests/pr/test_kin_greets_servant.gd" },
    @{ Name = "test_kin_greets_ruler"; Script = "res://tests/pr/test_kin_greets_ruler.gd" },
    @{ Name = "test_kin_greets_refused"; Script = "res://tests/pr/test_kin_greets_refused.gd" },
    @{ Name = "test_world_opening"; Script = "res://tests/pr/test_world_opening.gd" },
    @{ Name = "test_throne_words"; Script = "res://tests/pr/test_throne_words.gd" },
    @{ Name = "test_watch_and_century"; Script = "res://tests/pr/test_watch_and_century.gd" },
    @{ Name = "test_first_evening"; Script = "res://tests/pr/test_first_evening.gd" },
    @{ Name = "test_hungry_night"; Script = "res://tests/pr/test_hungry_night.gd" },
    @{ Name = "test_we_wood_night"; Script = "res://tests/we/test_we_wood_night.gd" },
    @{ Name = "test_we_has_it"; Script = "res://tests/we/test_we_has_it.gd" },
    @{ Name = "test_free_cities"; Script = "res://tests/pr/test_free_cities.gd" },
    @{ Name = "test_wide_country_down"; Script = "res://tests/pr/test_wide_country_down.gd" },
    @{ Name = "test_first_descent"; Script = "res://tests/pr/test_first_descent.gd" },
    @{ Name = "test_any_sword"; Script = "res://tests/pr/test_any_sword.gd" },
    @{ Name = "test_first_seeds"; Script = "res://tests/pr/test_first_seeds.gd" },
    @{ Name = "test_town_sights"; Script = "res://tests/pr/test_town_sights.gd" },
    @{ Name = "test_town_year"; Script = "res://tests/pr/test_town_year.gd" },
    @{ Name = "test_town_works"; Script = "res://tests/pr/test_town_works.gd" },
    @{ Name = "test_town_riot"; Script = "res://tests/pr/test_town_riot.gd" },
    @{ Name = "test_town_trial"; Script = "res://tests/pr/test_town_trial.gd" },
    @{ Name = "test_town_riot_home"; Script = "res://tests/pr/test_town_riot_home.gd" },
    @{ Name = "test_town_sights_walk"; Script = "res://tests/pr/test_town_sights_walk.gd" },
    @{ Name = "test_town_sights_walk_dark"; Script = "res://tests/pr/test_town_sights_walk_dark.gd" },
    @{ Name = "test_own_story"; Script = "res://tests/pr/test_own_story.gd" },
    @{ Name = "test_own_story_frontier"; Script = "res://tests/pr/test_own_story_frontier.gd" },
    @{ Name = "test_own_story_dark"; Script = "res://tests/pr/test_own_story_dark.gd" },
    @{ Name = "test_own_story_provinces"; Script = "res://tests/pr/test_own_story_provinces.gd" },
    @{ Name = "test_barrow_by_world"; Script = "res://tests/pr/test_barrow_by_world.gd" },
    @{ Name = "test_living_den"; Script = "res://tests/pr/test_living_den.gd" },
    @{ Name = "test_fallen_ruler_told"; Script = "res://tests/pr/test_fallen_ruler_told.gd" },
    @{ Name = "test_realm_news"; Script = "res://tests/pr/test_realm_news.gd" },
    @{ Name = "test_realm_news_e2e"; Script = "res://tests/pr/test_realm_news_e2e.gd" },
    @{ Name = "test_take_over_anyone"; Script = "res://tests/pr/test_take_over_anyone.gd" },
    @{ Name = "test_take_over_lord"; Script = "res://tests/pr/test_take_over_lord.gd" },
    @{ Name = "test_take_over_servant"; Script = "res://tests/pr/test_take_over_servant.gd" },
    @{ Name = "test_preset_rules_by_rule"; Script = "res://tests/config_live/test_preset_rules_by_rule.gd" },
    @{ Name = "test_config_live_defeat"; Script = "res://tests/config_live/test_config_live_defeat.gd" },
    @{ Name = "test_config_live_fire"; Script = "res://tests/config_live/test_config_live_fire.gd" },
    @{ Name = "test_config_live_world"; Script = "res://tests/config_live/test_config_live_world.gd" },
    @{ Name = "test_config_chronicle_reach"; Script = "res://tests/config_live/test_config_chronicle_reach.gd" },
    @{ Name = "test_config_seed_worlds"; Script = "res://tests/config_live/test_config_seed_worlds.gd" },
    @{ Name = "test_config_region_reach"; Script = "res://tests/config_live/test_config_region_reach.gd" },
    @{ Name = "test_config_live_look_knobs"; Script = "res://tests/config_live/test_config_live_look_knobs.gd" },
    @{ Name = "test_water"; Script = "res://world/water/tests/test_water.gd" },
    @{ Name = "test_config_live_phase_b_reach"; Script = "res://tests/config_live/test_config_live_phase_b_reach.gd" },
    @{ Name = "test_config_live_wave6_reach"; Script = "res://tests/config_live/test_config_live_wave6_reach.gd" },
    @{ Name = "test_config_live_wave7a_world_systems"; Script = "res://tests/config_live/test_config_live_wave7a_world_systems.gd" },
    @{ Name = "test_config_live_wave7b_gameplay_rules"; Script = "res://tests/config_live/test_config_live_wave7b_gameplay_rules.gd" },
    @{ Name = "test_config_live_wave8a_magic_history"; Script = "res://tests/config_live/test_config_live_wave8a_magic_history.gd" },
    @{ Name = "test_config_live_wave8b_world_rules"; Script = "res://tests/config_live/test_config_live_wave8b_world_rules.gd" },
    @{ Name = "test_config_live_wave9_society_factions"; Script = "res://tests/config_live/test_config_live_wave9_society_factions.gd" },
    @{ Name = "test_config_live_wave10_culture_biomes_world"; Script = "res://tests/config_live/test_config_live_wave10_culture_biomes_world.gd" },
    @{ Name = "test_config_live_wave12_rng_salts"; Script = "res://tests/config_live/test_config_live_wave12_rng_salts.gd" },
    @{ Name = "test_audio_bank"; Script = "res://audio/tests/test_audio_bank.gd" },
    @{ Name = "test_audio_buses"; Script = "res://audio/tests/test_audio_buses.gd" },
    @{ Name = "test_caption_places"; Script = "res://audio/tests/test_caption_places.gd" },
    @{ Name = "test_world_sound"; Script = "res://audio/world/tests/test_world_sound.gd" },
    @{ Name = "test_mix_desk"; Script = "res://audio/world/tests/test_mix_desk.gd" },
    @{ Name = "test_voice_choice"; Script = "res://audio/world/tests/test_voice_choice.gd" },
    @{ Name = "test_made_ahead"; Script = "res://ai/tests/test_made_ahead.gd" },
    @{ Name = "test_deed_sounds"; Script = "res://audio/tests/test_deed_sounds.gd" },
    @{ Name = "test_aim_sound"; Script = "res://audio/tests/test_aim_sound.gd" },
    @{ Name = "test_told_sounds"; Script = "res://audio/tests/test_told_sounds.gd" },
    @{ Name = "test_hall_sounds"; Script = "res://audio/tests/test_hall_sounds.gd" },
    @{ Name = "test_told_in_play"; Script = "res://audio/tests/test_told_in_play.gd" },
    @{ Name = "test_heard_gauge"; Script = "res://tools/audio/tests/test_heard_gauge.gd" },
    @{ Name = "test_places_voice"; Script = "res://audio/world/tests/test_places_voice.gd" },
    @{ Name = "test_falls_voice"; Script = "res://audio/world/tests/test_falls_voice.gd" },
    @{ Name = "test_people_voice"; Script = "res://audio/world/tests/test_people_voice.gd" },
    @{ Name = "test_mud_heard"; Script = "res://audio/world/tests/test_mud_heard.gd" },
    @{ Name = "test_land_live"; Script = "res://audio/world/tests/test_land_live.gd" },
    @{ Name = "test_folk_voices"; Script = "res://audio/world/tests/test_folk_voices.gd" },
    @{ Name = "test_score_voice"; Script = "res://audio/world/tests/test_score_voice.gd" },
    @{ Name = "test_score_in_inn"; Script = "res://audio/world/tests/test_score_in_inn.gd" },
    @{ Name = "test_score_in_vault"; Script = "res://audio/world/tests/test_score_in_vault.gd" },
    @{ Name = "test_hero_voice_place"; Script = "res://audio/world/tests/test_hero_voice_place.gd" },
    @{ Name = "test_audio_pack_146"; Script = "res://audio/tests/test_audio_pack_146.gd" },
    @{ Name = "test_world_audio_bridge"; Script = "res://audio/tests/test_world_audio_bridge.gd" },
    @{ Name = "test_ui_skin"; Script = "res://ui/tests/test_ui_skin.gd" },
    @{ Name = "test_ui_safe_zone"; Script = "res://ui/tests/test_ui_safe_zone.gd" },
    @{ Name = "test_hud_layout"; Script = "res://ui/tests/test_hud_layout.gd" },
    @{ Name = "test_hub_window_rule"; Script = "res://ui/tests/test_hub_window_rule.gd" },
    @{ Name = "test_card_numbers"; Script = "res://ui/tests/test_card_numbers.gd" },
    @{ Name = "test_hub_empty_states"; Script = "res://ui/tests/test_hub_empty_states.gd" },
    # Track 3b: headless panel models for the Wave 4 screens (M7/M8/M9/M10/M11) on a live two-slot valley.
    @{ Name = "test_panel_models"; Script = "res://ui/models/tests/test_panel_models.gd" },
    # Full production-slice headless UI panel skeleton (all 31 UiPanelModel classes + 66/66 M12 hubs + causal ripples + Format-3 extended save).
    @{ Name = "test_production_slice_models"; Script = "res://ui/models/tests/test_production_slice_models.gd" },
    @{ Name = "test_extended_panel_models"; Script = "res://ui/models/tests/test_extended_panel_models.gd" },
    @{ Name = "test_full_production_slice_skeleton_e2e"; Script = "res://ui/models/tests/test_full_production_slice_skeleton_e2e.gd" },
    @{ Name = "test_all_31_models_multi_theme_and_l10n"; Script = "res://ui/models/tests/test_all_31_models_multi_theme_and_l10n.gd" },
    # Stage 3 C1: the Realm Ledger, 22 pages bound to the panel models (CVD badges, 4.5:1, safe frame, pad reach, slot isolation).
    @{ Name = "test_realm_ledger"; Script = "res://ui/ledger/tests/test_realm_ledger.gd" },
    # Stage 3 C5: the Mod Manager (title Mods link, data packs staged per host) and the six Phase B pursuit pages.
    @{ Name = "test_ledger_pursuits_and_mods"; Script = "res://ui/ledger/tests/test_ledger_pursuits_and_mods.gd" },
    # B8 modding kit: the heathland_kit example pack turned on in the Mod Manager reaches New Journey and the valley
    # (biome, culture, building, errand quest, item, spell; all data). About 100 s headless (one region design).
    @{ Name = "test_modkit_pack_e2e"; Script = "res://tests/modkit/test_modkit_pack_e2e.gd" },
    # V177: the example mod's own short story line, asked for, played to its earned ending and heard of a week later by keys;
    # a broken line left out with words, a sleeping one while the mod is off (~5 min).
    @{ Name = "test_pack_story_play"; Script = "res://tests/modkit/test_pack_story_play.gd" },
    # V176: the example mod's own kind of dungeon, placed by the region (REALM_REGION=1, seed 1), found and entered (~3 min).
    @{ Name = "test_pack_dungeon_e2e"; Script = "res://tests/modkit/test_pack_dungeon_e2e.gd" },
    # V174: one table of culture numbers, a mod's people founded by the Chronicle (v2 and classic), saved and opened without the mod (~3 min).
    @{ Name = "test_pack_people_table"; Script = "res://tests/modkit/test_pack_people_table.gd" },
    # V174, V175 walked: the mod's town and its heath in the wide country, from the title by the buttons (sets REALM_REGION=1 itself).
    @{ Name = "test_pack_country_e2e"; Script = "res://tests/modkit/test_pack_country_e2e.gd" },
    # L-248: a mod's errands of all four kinds (bring, word, look, clear), taken, done and handed in in play.
    @{ Name = "test_pack_errands_e2e"; Script = "res://tests/modkit/test_pack_errands_e2e.gd" },
    # A mod's whole stay in one journey: its land, beast, dungeon and errands met in a new world, saved, the mod out, the save opened
    # and saved without it, put back. Four starts of the game, one after the other (~13 min on a shared box: give the bash runner --timeout 1800).
    @{ Name = "test_pack_whole_e2e"; Script = "res://tests/modkit/test_pack_whole_e2e.gd" },
    # Stage 3 C2: the 14 secondary screens print no slot handles or simulation names (CLAUDE_VISUAL_HOOKUP_MAP §2.5).
    @{ Name = "test_screen_jargon_scrub"; Script = "res://ui/tests/test_screen_jargon_scrub.gd" },
    @{ Name = "test_valley_extended_wiring_save"; Script = "res://scenes/valley/tests/test_valley_extended_wiring_save.gd" },
    @{ Name = "test_world_days_follow"; Script = "res://scenes/valley/tests/test_world_days_follow.gd" },
    @{ Name = "test_valley_router_purse_complete"; Script = "res://scenes/valley/tests/test_valley_router_purse_complete.gd" },
    @{ Name = "test_valley_causal_ripples"; Script = "res://scenes/valley/tests/test_valley_causal_ripples.gd" },
    # Lane b-pad: every slice page by gamepad and by keyboard alone in the live valley (InputEvents; ~2 min), and the
    # P5 character creator's pages.
    @{ Name = "test_pad_pages"; Script = "res://scenes/valley/tests/test_pad_pages.gd" },
    # B9 (cloud T): every Title screen, New Journey page, Settings tab, the creator, the Mod Manager and all Realm Ledger pages fully d-pad reachable; B closes.
    @{ Name = "test_pad_reach_all_screens"; Script = "res://tests/ui/test_pad_reach_all_screens.gd" },
    # B9 (cloud T): accessibility options by pad from the pause menu, each changes its system live and persists (LivingValley, ~1.5 min).
    @{ Name = "test_accessibility_live_reach"; Script = "res://tests/ui/test_accessibility_live_reach.gd" },
    # B9 (cloud T): the in-world screens (pause menu, every hub tab, Chronicle Book, Worldline) fully pad reachable (LivingValley, ~2 min).
    @{ Name = "test_pad_reach_in_world"; Script = "res://tests/ui/test_pad_reach_in_world.gd" },
    # Controls remap (cloud T): Settings > Controls on the Title by real key / pad events: capture, its three ways out,
    # clash Swap / Replace / Cancel, chords, locked rows, hold / toggle, Default and Reset All, the left-hand presets
    # (planted clash and locked-action presets refused), saved per slot (planted: an unsaved page is caught), the
    # clash probe (planted: a capture that ignores the clash). About 30 s.
    @{ Name = "test_controls_remap_page"; Script = "res://tests/ui/test_controls_remap_page.gd" },
    # Controls remap (cloud T): every world action remapped by keys on the Title, New Journey, the first hour played
    # with only the new keys (old keys dead), sprint toggled from the pause menu obeyed in the world, saved per slot
    # (LivingValley, ~2-3 min).
    @{ Name = "test_controls_remap_journey"; Script = "res://tests/ui/test_controls_remap_journey.gd" },
    # Controls (cloud T): every default key and pad route pressed in the valley does what its own action does; planted: photo mode back on the next-spell key; a saved file's keys outrank a new default (LivingValley, ~5 min).
    @{ Name = "test_world_key_receivers"; Script = "res://tests/ui/test_world_key_receivers.gd" },
    # The same sweep below ground (the barrow) and in the saddle (LivingValley, ~4 min each).
    @{ Name = "test_world_key_receivers_below"; Script = "res://tests/ui/test_world_key_receivers_below.gd" },
    @{ Name = "test_world_key_receivers_saddle"; Script = "res://tests/ui/test_world_key_receivers_saddle.gd" },
    # Controls words (cloud T): sentences name actions; the HUD prompt, a live sign, a toast and the codex read the bound key, follow a rebind and a pad press; planted hard-coded [E] caught (LivingValley, ~2 min).
    @{ Name = "test_input_prompt_words"; Script = "res://tests/ui/test_input_prompt_words.gd" },
    @{ Name = "test_toast_whole"; Script = "res://tests/ui/test_toast_whole.gd" },
    @{ Name = "test_card_to_read"; Script = "res://tests/ui/test_card_to_read.gd" },
    @{ Name = "test_roll_key"; Script = "res://tests/ui/test_roll_key.gd" },
    @{ Name = "test_hurt_and_fight"; Script = "res://tests/ui/test_hurt_and_fight.gd" },
    @{ Name = "test_one_event_one_notice"; Script = "res://tests/ui/test_one_event_one_notice.gd" },
    @{ Name = "test_told_once"; Script = "res://tests/ui/test_told_once.gd" },
    @{ Name = "test_quest_pages"; Script = "res://tests/ui/test_quest_pages.gd" },
    @{ Name = "test_book_head"; Script = "res://tests/ui/test_book_head.gd" },
    @{ Name = "test_heard_and_read"; Script = "res://tests/ui/test_heard_and_read.gd" },
    @{ Name = "test_stall_window"; Script = "res://tests/ui/test_stall_window.gd" },
    @{ Name = "test_prompt_fits"; Script = "res://tests/ui/test_prompt_fits.gd" },
    @{ Name = "test_task_card_live"; Script = "res://tests/ui/test_task_card_live.gd" },
    @{ Name = "test_trade_window"; Script = "res://items/tests/test_trade_window.gd" },
    @{ Name = "test_loot_by_hand"; Script = "res://items/tests/test_loot_by_hand.gd" },
    @{ Name = "test_a_fight_won"; Script = "res://tests/ui/test_a_fight_won.gd" },
    @{ Name = "test_talk_room"; Script = "res://tests/ui/test_talk_room.gd" },
    @{ Name = "test_troll_signs"; Script = "res://tests/ui/test_troll_signs.gd" },
    @{ Name = "test_boss_signs"; Script = "res://tests/ui/test_boss_signs.gd" },
    @{ Name = "test_room_words"; Script = "res://tests/ui/test_room_words.gd" },
    @{ Name = "test_riddle_memory"; Script = "res://tests/ui/test_riddle_memory.gd" },
    @{ Name = "test_site_readings"; Script = "res://tests/ui/test_site_readings.gd" },
    # Controls words (cloud T): at every row of the interface scale's limit table (text 1.0 and 1.75, 1280x720) every Title page, Settings tab, creator page and Ledger page shows its words whole (TextFitAudit; planted fixed-width/ellipsis/mid-word/clipped labels caught).
    @{ Name = "test_text_fit_largest"; Script = "res://tests/ui/test_text_fit_largest.gd" },
        @{ Name = "test_quality_chosen"; Script = "res://tests/ui/test_quality_chosen.gd" },
        @{ Name = "test_msaa_told"; Script = "res://tests/perf/test_msaa_told.gd" },
    # Interface scale (cloud T): limited by the canvas, told in Settings, the saved choice kept; a real Window node resized both ways, the text size moves the limit (planted: a scale without the limit, a window that does not follow its size). ~20 s.
    @{ Name = "test_ui_scale_limit"; Script = "res://tests/ui/test_ui_scale_limit.gd" },
    # Controls words (cloud T): the in-world pages (pause menu, every hub tab, Chronicle Book, Worldline) at text 1.75 on 1280x720; a ratchet on cut words per page (LivingValley, ~2 min).
    @{ Name = "test_text_fit_in_world"; Script = "res://tests/ui/test_text_fit_in_world.gd" },
    @{ Name = "test_text_fit_world_cards"; Script = "res://tests/ui/test_text_fit_world_cards.gd" },
    @{ Name = "test_text_fit_inn_talk"; Script = "res://tests/ui/test_text_fit_inn_talk.gd" },
    # Screens (cloud T, docs/cloud/t/SCREENS.md): every lane's card in the valley, then the pages of the valley, hamlet, inn and Vault: opened, no cut words, stands well at 16:9 and 21:9 and with the largest text, focus seen, d-pad reach, B; planted faults caught (4 to 9 min each).
    @{ Name = "test_every_card"; Script = "res://tests/ui/test_every_card.gd" },
    @{ Name = "test_every_place_page"; Script = "res://tests/ui/test_every_place_page.gd" },
    @{ Name = "test_every_place_page_hamlet"; Script = "res://tests/ui/test_every_place_page_hamlet.gd" },
    @{ Name = "test_every_place_page_inn"; Script = "res://tests/ui/test_every_place_page_inn.gd" },
    @{ Name = "test_every_place_page_vault"; Script = "res://tests/ui/test_every_place_page_vault.gd" },
    # By the mouse alone (cloud T, docs/cloud/t/MOUSE_ONLY.md): the Title's screens, every card and page: the pointer free, everything under it when it comes, the wheel, a click puts it away; then the business of thirteen pages by hand (planted: a deaf pointer, covered and blind buttons, a shop that chooses what is passed over, signs that step away; 2 to 11 min each).
    @{ Name = "test_mouse_title_screens"; Script = "res://tests/ui/test_mouse_title_screens.gd" },
    @{ Name = "test_mouse_every_card"; Script = "res://tests/ui/test_mouse_every_card.gd" },
    @{ Name = "test_mouse_every_page"; Script = "res://tests/ui/test_mouse_every_page.gd" },
    @{ Name = "test_mouse_every_page_hamlet"; Script = "res://tests/ui/test_mouse_every_page_hamlet.gd" },
    @{ Name = "test_mouse_every_page_inn"; Script = "res://tests/ui/test_mouse_every_page_inn.gd" },
    @{ Name = "test_mouse_every_page_vault"; Script = "res://tests/ui/test_mouse_every_page_vault.gd" },
    @{ Name = "test_mouse_business"; Script = "res://tests/ui/test_mouse_business.gd" },
    @{ Name = "test_body_and_chest_pages"; Script = "res://tests/ui/test_body_and_chest_pages.gd" },
    @{ Name = "test_title_as_seen"; Script = "res://tests/ui/test_title_as_seen.gd" },
    @{ Name = "test_pointer_rule"; Script = "res://tests/ui/test_pointer_rule.gd" },
    # Controls words (cloud T): colour is never the only sign (valley map marks, a card's shut choice, status badges; planted colour-only pair caught).
    @{ Name = "test_colour_not_alone"; Script = "res://tests/ui/test_colour_not_alone.gd" },
    # Cloud T: a crime, an attack or an end is never the first focus of a card (planted: the marks taken off).
    @{ Name = "test_card_first_focus"; Script = "res://tests/ui/test_card_first_focus.gd" },
    @{ Name = "test_pad_creator"; Script = "res://scenes/menu/tests/test_pad_creator.gd" },
    # Controls pad (cloud T): the default pad layout reaches every non-debug action (direct, LB/RB/View layer chord,
    # pad_route), chord tokens parse/conflict/persist, layers and taps live, prompts flip pad <-> keys (planted faults).
    @{ Name = "test_pad_layout_routes"; Script = "res://tests/ui/test_pad_layout_routes.gd" },
    # Controls pad (cloud T): the first hour by pad events alone: Title -> New Journey -> road choice -> walk -> talk ->
    # trade -> fight (both styles, heavy, guard, dodge) -> cast and a quick slot -> call and ride the horse -> map,
    # satchel, journal -> quick save and load (real launcher and valley, ~4 min).
    @{ Name = "test_pad_first_hour"; Script = "res://tests/ui/test_pad_first_hour.gd" },
    @{ Name = "test_windup_pose_face"; Script = "res://rig/tests/test_windup_pose_face.gd" },
    @{ Name = "test_combat_feedback_vfx"; Script = "res://combat/vfx/tests/test_combat_feedback_vfx.gd" },
    # Lane b-combat-sys: parry windows, poise/stagger, stamina rhythm, combo data, telegraphs, AI answers to block/dodge.
    @{ Name = "test_combat_sys"; Script = "res://combat/systems/tests/test_combat_sys.gd" },
    @{ Name = "test_phase_r0_ui_triage"; Script = "res://tests/test_phase_r0_ui_triage.gd" },
    @{ Name = "test_release_readiness"; Script = "res://tests/release_smoke/test_release_readiness.gd" },
    # Vertical slice WS1: New Journey -> valley -> realm travel continuity, and the release dev-tool gate.
    @{ Name = "test_journey_continuity"; Script = "res://tests/slice_ws1/test_journey_continuity.gd" },
        @{ Name = "test_w_stray_live"; Script = "res://tests/w_travel/test_w_stray_live.gd" },
        @{ Name = "test_w_stray_far_live"; Script = "res://tests/w_travel/test_w_stray_far_live.gd" },
        @{ Name = "test_w_country_run_live"; Script = "res://tests/w_travel/test_w_country_run_live.gd" },
        @{ Name = "test_w_one_time_live"; Script = "res://tests/w_travel/test_w_one_time_live.gd" },
        @{ Name = "test_w_road_days_live"; Script = "res://tests/w_travel/test_w_road_days_live.gd" },
        @{ Name = "test_w_day_enough_live"; Script = "res://tests/w_travel/test_w_day_enough_live.gd" },
        @{ Name = "test_w_day_enough_winter_live"; Script = "res://tests/w_travel/test_w_day_enough_winter_live.gd" },
        @{ Name = "test_w_saved_for_live"; Script = "res://tests/w_travel/test_w_saved_for_live.gd" },
        @{ Name = "test_w_trading_days_live"; Script = "res://tests/w_travel/test_w_trading_days_live.gd" },
        @{ Name = "test_road_ways"; Script = "res://world/region/tests/test_road_ways.gd" },
        @{ Name = "test_w_far_haggle_live"; Script = "res://tests/w_travel/test_w_far_haggle_live.gd" },
        @{ Name = "test_w_stall_row"; Script = "res://tests/w_travel/test_w_stall_row.gd" },
        @{ Name = "test_staples"; Script = "res://tests/townlife/test_staples.gd" },
        @{ Name = "test_w_coin_ends_live"; Script = "res://tests/w_travel/test_w_coin_ends_live.gd" },
        @{ Name = "test_w_road_den_live"; Script = "res://tests/w_travel/test_w_road_den_live.gd" },
        @{ Name = "test_w_word_given_live"; Script = "res://tests/w_travel/test_w_word_given_live.gd" },
        @{ Name = "test_w_one_price"; Script = "res://tests/w_travel/test_w_one_price.gd" },
        @{ Name = "test_w_road_post_pays"; Script = "res://tests/w_travel/test_w_road_post_pays.gd" },
        @{ Name = "test_w_prices_move"; Script = "res://tests/w_travel/test_w_prices_move.gd" },
        @{ Name = "test_w_duties_live"; Script = "res://tests/w_travel/test_w_duties_live.gd" },
    @{ Name = "test_w_travel_live"; Script = "res://tests/w_travel/test_w_travel_live.gd" },
    # Cloud WE: the season chosen in New Journey is the season the journey opens in.
    @{ Name = "test_we_start_season"; Script = "res://tests/we/test_we_start_season.gd" },
    @{ Name = "test_we_sickness_unit"; Script = "res://scenes/valley/we/tests/test_we_sickness_unit.gd" },
    @{ Name = "test_we_sickness_journey"; Script = "res://scenes/valley/we/tests/test_we_sickness_journey.gd" },
    @{ Name = "test_we_settlement_sky"; Script = "res://scenes/valley/we/tests/test_we_settlement_sky.gd" },
    @{ Name = "test_we_hamlet_sky"; Script = "res://tests/we/test_we_hamlet_sky.gd" },
    @{ Name = "test_we_hamlet_sky_journey"; Script = "res://tests/we/test_we_hamlet_sky_journey.gd" },
    @{ Name = "test_we_roads_e2e"; Script = "res://tests/we/test_we_roads_e2e.gd" },
    @{ Name = "test_we_beast_fear_e2e"; Script = "res://tests/we/test_we_beast_fear_e2e.gd" },
    @{ Name = "test_we_staying_fright"; Script = "res://tests/we/test_we_staying_fright.gd" },
    @{ Name = "test_we_saddle_quiet"; Script = "res://tests/we/test_we_saddle_quiet.gd" },
    @{ Name = "test_we_signs_quiet"; Script = "res://tests/we/test_we_signs_quiet.gd" },
    @{ Name = "test_we_water_e2e"; Script = "res://tests/we/test_we_water_e2e.gd" },
    @{ Name = "test_we_country_e2e"; Script = "res://tests/we/test_we_country_e2e.gd" },
    @{ Name = "test_we_snow_seen"; Script = "res://tests/we/test_we_snow_seen.gd" },
    @{ Name = "test_we_underfoot"; Script = "res://tests/we/test_we_underfoot.gd" },
    @{ Name = "test_we_way_meets_unit"; Script = "res://tests/we/test_we_way_meets_unit.gd" },
    @{ Name = "test_we_daylight"; Script = "res://tests/we/test_we_daylight.gd" },
    @{ Name = "test_we_ice_e2e"; Script = "res://tests/we/test_we_ice_e2e.gd" },
    @{ Name = "test_built_waters"; Script = "res://world/water/tests/test_built_waters.gd" },
    @{ Name = "test_built_waters_weather"; Script = "res://world/water/tests/test_built_waters_weather.gd" },
    @{ Name = "test_river_fall"; Script = "res://world/water/tests/test_river_fall.gd" },
    @{ Name = "test_old_jetty"; Script = "res://tests/world/test_old_jetty.gd" },
    @{ Name = "test_post_feet"; Script = "res://tests/world/test_post_feet.gd" },
    @{ Name = "test_own_stoop"; Script = "res://surfaces/tests/test_own_stoop.gd" },
    @{ Name = "test_we_ice_lands"; Script = "res://tests/we/test_we_ice_lands.gd" },
    @{ Name = "test_w_feared_roads"; Script = "res://tests/w_travel/test_w_feared_roads.gd" },
    @{ Name = "test_w_deeds_felt"; Script = "res://tests/w_travel/test_w_deeds_felt.gd" },
    @{ Name = "test_w_right_town"; Script = "res://tests/w_travel/test_w_right_town.gd" },
    # Cloud WE: the open country's sky by the player's keys, F5 and F9 (REALM_REGION set in the test).
    @{ Name = "test_we_open_sky_journey"; Script = "res://tests/we/test_we_open_sky_journey.gd" },
    @{ Name = "test_we_road_ahead_e2e"; Script = "res://tests/we/test_we_road_ahead_e2e.gd" },
    @{ Name = "test_we_country_sky"; Script = "res://tests/we/test_we_country_sky.gd" },
    # QA PLAY_1: a waystone trip's card says a calendar date and the HUD names the town arrived in (about 5 min).
    @{ Name = "test_arrival_truth"; Script = "res://tests/w_travel/test_arrival_truth.gd" },
    @{ Name = "test_w_lord_live"; Script = "res://tests/w_travel/test_w_lord_live.gd" },
    @{ Name = "test_town_at_peace"; Script = "res://tests/w_travel/test_town_at_peace.gd" },
    @{ Name = "test_w_court_live"; Script = "res://tests/w_travel/test_w_court_live.gd" },
    # Audit 1 item 5 (cloud W): the merchant's trade, played from New Journey by button, key and card clicks.
    @{ Name = "test_w_fix_trade_live"; Script = "res://tests/w_travel/test_w_fix_trade_live.gd" },
    @{ Name = "test_w_fix_luxury_live"; Script = "res://tests/w_travel/test_w_fix_luxury_live.gd" },
    @{ Name = "test_w_grain_run_live"; Script = "res://tests/w_travel/test_w_grain_run_live.gd" },
    @{ Name = "test_w_no_money_loop"; Script = "res://tests/w_travel/test_w_no_money_loop.gd" },
    @{ Name = "test_w_trade_felt"; Script = "res://tests/w_travel/test_w_trade_felt.gd" },
    @{ Name = "test_w_haggle_live"; Script = "res://tests/w_travel/test_w_haggle_live.gd" },
    @{ Name = "test_w_brew_pays"; Script = "res://tests/w_travel/test_w_brew_pays.gd" },
    @{ Name = "test_w_manor_dues_live"; Script = "res://tests/w_travel/test_w_manor_dues_live.gd" },
    @{ Name = "test_w_want_behind"; Script = "res://tests/w_travel/test_w_want_behind.gd" },
    @{ Name = "test_w_collector_live"; Script = "res://tests/w_travel/test_w_collector_live.gd" },
    @{ Name = "test_w_own_trade_live"; Script = "res://tests/w_travel/test_w_own_trade_live.gd" },
    @{ Name = "test_w_stall_pays"; Script = "res://tests/w_travel/test_w_stall_pays.gd" },
    @{ Name = "test_w_stall_day_live"; Script = "res://tests/w_travel/test_w_stall_day_live.gd" },
    @{ Name = "test_w_stall_mouse_live"; Script = "res://tests/w_travel/test_w_stall_mouse_live.gd" },
    @{ Name = "test_w_own_pitch_live"; Script = "res://tests/w_travel/test_w_own_pitch_live.gd" },
    @{ Name = "test_w_fix_ruler_live"; Script = "res://tests/w_ruler/test_w_fix_ruler_live.gd" },
    @{ Name = "test_release_dev_gate"; Script = "res://tests/slice_ws1/test_release_dev_gate.gd" },
    # WS11: the exported-EXE flow probe (title -> New Journey -> valley -> save -> Continue), walked headless.
    @{ Name = "test_release_flow_probe"; Script = "res://tests/release_smoke/test_release_flow_probe.gd" },
    # AI track (game/ai): the fast suites, and the round-three gate (boots the valley, ~4 min headless). Never list
    # ai_test_log.gd, it is a helper, not a test.
    @{ Name = "test_freed_arrow_regression"; Script = "res://ai/tests/test_freed_arrow_regression.gd" },
    @{ Name = "test_resident_schedules"; Script = "res://ai/tests/test_resident_schedules.gd" },
    @{ Name = "test_combat_brains"; Script = "res://ai/tests/test_combat_brains.gd" },
    @{ Name = "test_ai_round_three"; Script = "res://ai/tests/test_ai_round_three.gd" },
    # Rig, swing contact and the reference village (WS10): deterministic, about 2 min, 3 min and 1.5 min.
    @{ Name = "test_rig"; Script = "res://actors/player/tests/test_rig.gd" },
    @{ Name = "test_guard_held"; Script = "res://combat/tests/test_guard_held.gd" },
    @{ Name = "test_swing_contact"; Script = "res://rig/tests/test_swing_contact.gd" },
    @{ Name = "test_village"; Script = "res://actors/player/tests/test_village.gd" },
    # Bow draw pose and NPC / inn-patron kits (WS10).
    @{ Name = "test_bow_draw_pose"; Script = "res://rig/tests/test_bow_draw_pose.gd" },
    @{ Name = "test_shot_as_drawn"; Script = "res://scenes/valley/tests/test_shot_as_drawn.gd" },
    @{ Name = "test_bow_on_his_back"; Script = "res://scenes/valley/tests/test_bow_on_his_back.gd" },
    @{ Name = "test_near_miss"; Script = "res://scenes/valley/tests/test_near_miss.gd" },
    @{ Name = "test_aim_clear"; Script = "res://scenes/valley/tests/test_aim_clear.gd" },
    @{ Name = "test_cloak_falls"; Script = "res://rig/tests/test_cloak_falls.gd" },
    @{ Name = "test_cloak_statures"; Script = "res://rig/tests/test_cloak_statures.gd" },
    @{ Name = "test_spear_stands"; Script = "res://rig/tests/test_spear_stands.gd" },
    @{ Name = "test_turns_round"; Script = "res://rig/tests/test_turns_round.gd" },
    @{ Name = "test_turns_end_where"; Script = "res://tests/motion/test_turns_end_where.gd" },
    @{ Name = "test_fear_acts"; Script = "res://rig/tests/test_fear_acts.gd" },
    @{ Name = "test_person_acts"; Script = "res://rig/tests/test_person_acts.gd" },
    @{ Name = "test_throw_clear"; Script = "res://rig/tests/test_throw_clear.gd" },
    @{ Name = "test_npc_kits"; Script = "res://rig/tests/test_npc_kits.gd" },
    # combat-anim: the anim_event hooks P3 drives feel from, hit-stop pose freeze, reel vs knockdown (P2).
    @{ Name = "test_anim_events"; Script = "res://rig/tests/test_anim_events.gd" },
    @{ Name = "test_enemy_telegraph"; Script = "res://rig/tests/test_enemy_telegraph.gd" },
    @{ Name = "test_figures"; Script = "res://rig/tests/test_figures.gd" },
    # WS8: the Hollowbone Barrow's occupants (reachability lint, spawn, MatterSim, combat both ways, loot, determinism).
    @{ Name = "test_ws8_dungeon_occupants"; Script = "res://world/dungeons/tests/test_ws8_dungeon_occupants.gd" },
    # WS8b: arrows and spells hit the occupants (Flame burns the straw and silk); the faction in the save (Continue
    # byte-exact); the skeleton's reassembling and the spider's drop and web-spit.
    @{ Name = "test_ws8b_ranged_spells"; Script = "res://world/dungeons/tests/test_ws8b_ranged_spells.gd" },
    @{ Name = "test_ws8b_barrow_save"; Script = "res://world/dungeons/tests/test_ws8b_barrow_save.gd" },
    @{ Name = "test_ws8b_species_hooks"; Script = "res://world/dungeons/tests/test_ws8b_species_hooks.gd" },
    # WS8c: no lock-on or marker on a lurking spider (the marker on its body once it drops); the lair's fire and the
    # occupants' awareness in the save (Continue mid-fire byte-exact); a load without the barrow resets it.
    @{ Name = "test_lock_sight"; Script = "res://actors/player/tests/test_lock_sight.gd" },
    @{ Name = "test_ease_after_bout"; Script = "res://actors/player/tests/test_ease_after_bout.gd" },
    @{ Name = "test_ws8c_lurk_lock"; Script = "res://world/dungeons/tests/test_ws8c_lurk_lock.gd" },
    @{ Name = "test_ws8c_barrow_fire_save"; Script = "res://world/dungeons/tests/test_ws8c_barrow_fire_save.gd" },
    # Cloud S: room programmes and blueprints (validator rules and planted faults, furnish over 25 kinds x tiers x seeds).
    @{ Name = "test_room_blueprints"; Script = "res://world/dungeons/tests/test_room_blueprints.gd" },
    # Cloud S: secrets with fair clues (tells, torn plans, rumours, caches, shortcut marks, lore that reveals; planted faults).
    @{ Name = "test_site_secrets"; Script = "res://world/dungeons/tests/test_site_secrets.gd" },
    # Cloud S puzzles: site dungeon puzzles of every kind and tier proved solvable by the solver, replayed through act(),
    # skippable at a price, never on the main way without another way, clues before the puzzle; planted faults caught.
    @{ Name = "test_site_puzzles"; Script = "res://world/dungeons/tests/test_site_puzzles.gd" },
    @{ Name = "test_site_content"; Script = "res://world/dungeons/tests/test_site_content.gd" },
    @{ Name = "test_site_kept"; Script = "res://world/dungeons/tests/test_site_kept.gd" },
    @{ Name = "test_site_puzzles_by_hand"; Script = "res://world/dungeons/tests/test_site_puzzles_by_hand.gd" },
    @{ Name = "test_torch_at_brazier"; Script = "res://scenes/valley/tests/test_torch_at_brazier.gd" },
    @{ Name = "test_puzzle_sounds"; Script = "res://world/dungeons/tests/test_puzzle_sounds.gd" },
    @{ Name = "test_site_closed"; Script = "res://world/dungeons/tests/test_site_closed.gd" },
    @{ Name = "test_near_things"; Script = "res://world/dungeons/tests/test_near_things.gd" },
    @{ Name = "test_light_here"; Script = "res://world/light/tests/test_light_here.gd" },
    @{ Name = "test_light_temper"; Script = "res://world/dungeons/tests/test_light_temper.gd" },
    # Cloud DB kinds and sizes: the twelve new kinds (text, species, programmes, region reach), dens and size bands,
    # the mouth line; planted faults caught (docs/cloud/db/KINDS.md).
    @{ Name = "test_db_kinds"; Script = "res://world/dungeons/db/tests/test_db_kinds.gd" },
    # Cloud DB (24 December): each dungeon's mouth stands in the country as the entrance piece of what lies below, and is walked in by.
    @{ Name = "test_db_mouths"; Script = "res://world/dungeons/db/tests/test_db_mouths.gd" },
    # and walked down to its door and out again by the hero's own body.
    @{ Name = "test_db_mouths_walk"; Script = "res://world/dungeons/db/tests/test_db_mouths_walk.gd" },
    @{ Name = "test_mouths_walked"; Script = "res://world/region/tests/test_mouths_walked.gd" },
    # Nobody stands with his nose to a shut door, as he is set down or when the hero tries the lock.
    @{ Name = "test_db_by_the_door"; Script = "res://world/dungeons/db/tests/test_db_by_the_door.gd" },
    # Cloud DB: every thing of a riddle within his reach, and none of them shuts a way (every kind, every level; ~40 min whole, kinds= and seeds= narrow it).
    @{ Name = "test_db_riddle_reach"; Script = "res://world/dungeons/db/tests/test_db_riddle_reach.gd" },
    # Cloud DB: quick save and load with a riddle half done, on a sprung trap, in the lord's fight (LivingValley, ~9 min).
    @{ Name = "test_db_save_worst"; Script = "res://scenes/valley/tests/test_db_save_worst.gd" },
    @{ Name = "test_db_own"; Script = "res://world/dungeons/db/tests/test_db_own.gd" },
    @{ Name = "test_db_judge"; Script = "res://world/dungeons/db/tests/test_db_judge.gd" },
    @{ Name = "test_db_judge_live"; Script = "res://world/dungeons/db/tests/test_db_judge_live.gd" },
    @{ Name = "test_site_presets"; Script = "res://world/dungeons/tests/test_site_presets.gd" },
    # Cloud S interiors: settlement room blueprints load, pass I01-I12, agree with the Python lint, realise, pick (pure data).
    @{ Name = "test_interior_blueprints"; Script = "res://world/interiors/tests/test_interior_blueprints.gd" },
    # WS5 deeds, crime and quests in the valley (docs/slice/ws5-deeds/README.md), and the people gates they lean on.
    @{ Name = "test_m4_proof"; Script = "res://scenes/valley/tests/test_m4_proof.gd" },
    @{ Name = "test_valley_crime_chain"; Script = "res://scenes/valley/tests/test_valley_crime_chain.gd" },
    @{ Name = "test_valley_quest_board"; Script = "res://scenes/valley/tests/test_valley_quest_board.gd" },
    @{ Name = "test_valley_deeds_live"; Script = "res://scenes/valley/tests/test_valley_deeds_live.gd" },
    @{ Name = "test_bandit_captain_notice"; Script = "res://scenes/valley/tests/test_bandit_captain_notice.gd" },
    @{ Name = "test_valley_region_on"; Script = "res://scenes/valley/tests/test_valley_region_on.gd" },
    @{ Name = "test_directive_desk_live"; Script = "res://world/realm/tests/test_directive_desk_live.gd" },
    @{ Name = "test_m4_proof_live_clock"; Script = "res://scenes/valley/tests/test_m4_proof_live_clock.gd" },
    @{ Name = "test_crime_chain"; Script = "res://people/tests/test_crime_chain.gd" },
    @{ Name = "test_next_day"; Script = "res://dialogue/tests/test_next_day.gd" },
    @{ Name = "test_opening"; Script = "res://people/tests/test_opening.gd" },
    # b-classes: character creator data and effects (lifepath, discipline, purse, skills, kit, Opening tie,
    # creator chunk saved byte-exact in TRVL), per player_slot.
    @{ Name = "test_creator_rules"; Script = "res://people/creator/tests/test_creator_rules.gd" },
    @{ Name = "test_creator_journey"; Script = "res://people/creator/tests/test_creator_journey.gd" },
    # WS6 magic in the valley (scenes/valley/valley_spell_caster.gd): soak-then-shock, door burn, cast cost, caps;
    # spell fire -> deed with the player as cause; the bucket response vs a control.
    @{ Name = "test_valley_spell_matter"; Script = "res://scenes/valley/tests/test_valley_spell_matter.gd" },
    @{ Name = "test_valley_spell_deed"; Script = "res://scenes/valley/tests/test_valley_spell_deed.gd" },
    @{ Name = "test_valley_fire_crew"; Script = "res://scenes/valley/tests/test_valley_fire_crew.gd" },
    # Cloud WE: rain puts out open thatch and not a room, sparks light the next roof downwind under the first lighter's
    # blame, water saves it, two buildings at most (about 5 min); then the same from New Journey by keys (about 5 min).
    @{ Name = "test_we_fire_weather"; Script = "res://scenes/valley/we/tests/test_we_fire_weather.gd" },
    @{ Name = "test_we_fire_journey"; Script = "res://scenes/valley/we/tests/test_we_fire_journey.gd" },
    @{ Name = "test_valley_matter_perf"; Script = "res://scenes/valley/tests/test_valley_matter_perf.gd" },
    @{ Name = "test_valley_cold_site"; Script = "res://scenes/valley/tests/test_valley_cold_site.gd" },
    @{ Name = "test_play_clock"; Script = "res://scenes/valley/tests/test_play_clock.gd" },
    @{ Name = "test_valley_spell_granary"; Script = "res://scenes/valley/tests/test_valley_spell_granary.gd" },
    @{ Name = "test_valley_site_draw"; Script = "res://scenes/valley/tests/test_valley_site_draw.gd" },
    # Stage 3 C4: slice gate S10's three valley items in the live valley (touch key, deed_sink, site draw).
    @{ Name = "test_valley_s10_spell_wiring"; Script = "res://scenes/valley/tests/test_valley_s10_spell_wiring.gd" },
    # Stage 3 C7: the valley speaks in player words (toast literals and live toasts), and the pause menu opens the ledger.
    @{ Name = "test_valley_player_words"; Script = "res://scenes/valley/tests/test_valley_player_words.gd" },
    # Cloud W war: the war band from New Journey (muster card, daily wages and desertion, march with the realm's host, a battle tipped within the standing cap).
    @{ Name = "test_war_band_journey"; Script = "res://scenes/valley/tests/test_war_band_journey.gd" },
    # QA audit 1 round 2 #1: a failed F9 (a truncated or damaged quick save) leaves the war band and every save subsystem as they were.
    @{ Name = "test_failed_quick_load_keeps_band"; Script = "res://tests/saves/test_failed_quick_load_keeps_band.gd" },
    @{ Name = "test_every_store_read_back"; Script = "res://tests/saves/test_every_store_read_back.gd" },
    # Cloud W war: a Chronicle siege in the walked town from New Journey (camp, shortage, shut stall, defend/attack/sneak/bargain, save).
    @{ Name = "test_walked_siege_journey"; Script = "res://scenes/valley/tests/test_walked_siege_journey.gd" },
    # Cloud W war round 2: a sellsword company hired at its camp by the yard (contract, orders, wages, served, breaches, debt) and the muster field (banner, march, the levy's line) from New Journey.
    @{ Name = "test_sellsword_muster_journey"; Script = "res://scenes/valley/tests/test_sellsword_muster_journey.gd" },
    @{ Name = "test_world_living_politics"; Script = "res://tests/config_live/test_world_living_politics.gd" },
    @{ Name = "test_world_living_economy"; Script = "res://tests/config_live/test_world_living_economy.gd" },
    @{ Name = "test_valley_vitality"; Script = "res://tests/world/test_valley_vitality.gd" },
    @{ Name = "test_old_deeds_live"; Script = "res://tests/world/test_old_deeds_live.gd" },
    @{ Name = "test_ruler_war"; Script = "res://world/realm/tests/test_ruler_war.gd" },
    @{ Name = "test_plot_live"; Script = "res://world/realm/tests/test_plot_live.gd" },
    @{ Name = "test_ruler_save"; Script = "res://world/realm/tests/test_ruler_save.gd" },
    @{ Name = "test_valley_town_crisis"; Script = "res://scenes/valley/tests/test_valley_town_crisis.gd" },
    @{ Name = "test_town_talk"; Script = "res://dialogue/tests/test_town_talk.gd" },
    @{ Name = "test_valley_town_voices"; Script = "res://scenes/valley/tests/test_valley_town_voices.gd" },
    # The people act on the crisis (TownPressure reasons): activities.json `town` scoring and the residents' town_acts.
    @{ Name = "test_town_acts"; Script = "res://people/tests/test_town_acts.gd" },
    # Cloud P: the walked valley's soak, a quarter-year with and without a scripted player, bands S1..S13 and their
    # planted faults (docs/WORLD_VITALITY.md section P2; the year form is tests/world/valley_soak_year.gd).
    @{ Name = "test_walked_valley_soak"; Script = "res://tests/world/test_walked_valley_soak.gd" },
    @{ Name = "test_takeover_anyone"; Script = "res://tests/slice_ws1/test_takeover_anyone.gd" },
    @{ Name = "test_journey_experiences"; Script = "res://tests/slice_ws1/test_journey_experiences.gd" },
    @{ Name = "test_creator_pregens"; Script = "res://people/creator/tests/test_creator_pregens.gd" },
    @{ Name = "test_your_place"; Script = "res://tests/slice_ws1/test_your_place.gd" },
    @{ Name = "test_valley_spell_hud"; Script = "res://scenes/valley/tests/test_valley_spell_hud.gd" },
    # ws6b: MatterWatch moves a fire to where it burns now (the bucket crew throws at it).
    @{ Name = "test_matter_watch_moves"; Script = "res://matter/tests/test_matter_watch_moves.gd" },
    # ws6b: a cast costs Will with or without a matter site (a bolt in the barrow is not free).
    @{ Name = "test_valley_spell_barrow"; Script = "res://scenes/valley/tests/test_valley_spell_barrow.gd" },
    # WS7 economy: hub binding, one purse, skills/loot, caravan Parties, Q5 re-hosting, save -> Continue.
    @{ Name = "test_ws7_economy"; Script = "res://scenes/valley/tests/test_ws7_economy.gd" },
    # Props lane: the WS7 mechanics without a prop stand on grounded voxel props (one draw call each), open from
    # them, nothing floats; the raided cart is a wreck by the verge, an escorted cart flies a pennant.
    @{ Name = "test_grounded_props"; Script = "res://scenes/valley/tests/test_grounded_props.gd" },
    @{ Name = "test_frame_asks"; Script = "res://scenes/valley/tests/test_frame_asks.gd" },
    # WS5b: the burnt granary in the live town chunk (CraftCellPatch); people, board, director, Council and Crime in
    # the save; the watch walking to a wanted player; the Market's shown sell price is the price paid.
    @{ Name = "test_ws5b_granary_mesh"; Script = "res://scenes/valley/tests/test_ws5b_granary_mesh.gd" },
    @{ Name = "test_ws5b_people_save"; Script = "res://scenes/valley/tests/test_ws5b_people_save.gd" },
    @{ Name = "test_ws5b_watch_pursuit"; Script = "res://scenes/valley/tests/test_ws5b_watch_pursuit.gd" },
    @{ Name = "test_ws5b_market_price"; Script = "res://scenes/valley/tests/test_ws5b_market_price.gd" },
    # WS5c: WS5's money through the one purse (the arrest card's fine on all six readings, theft, grain); the burnt
    # granary's own lights go out with its mesh (dim when scorched), a control building's unchanged.
    @{ Name = "test_ws5c_one_purse"; Script = "res://scenes/valley/tests/test_ws5c_one_purse.gd" },
    @{ Name = "test_ws5c_granary_lights"; Script = "res://scenes/valley/tests/test_ws5c_granary_lights.gd" },
    # prod-mount: the horse's ride on made-up ground (gaits, stamina, turn rate vs speed, slopes, water, road, calling,
    # tick cost); and in the valley: Harrow's Stable, buying with the one purse or earning her, mount/ride/dismount,
    # people and deer reacting, no fighting from the saddle, the whistle, stabling, save -> Continue, perf, orphans.
    @{ Name = "test_horse_ride"; Script = "res://mounts/tests/test_horse_ride.gd" },
    @{ Name = "test_horse_asks"; Script = "res://mounts/tests/test_horse_asks.gd" },
    @{ Name = "test_horse_ground"; Script = "res://mounts/tests/test_horse_ground.gd" },
    @{ Name = "test_ride_to_barrow"; Script = "res://mounts/tests/test_ride_to_barrow.gd" },
    @{ Name = "test_horse_river"; Script = "res://mounts/tests/test_horse_river.gd" },
    @{ Name = "test_horse_river_country"; Script = "res://mounts/tests/test_horse_river_country.gd" },
    @{ Name = "test_horse_gaits"; Script = "res://mounts/tests/test_horse_gaits.gd" },
    @{ Name = "test_dismount_hillside"; Script = "res://mounts/tests/test_dismount_hillside.gd" },
    @{ Name = "test_ride_beats_running"; Script = "res://mounts/tests/test_ride_beats_running.gd" },
    @{ Name = "test_saddle_pass"; Script = "res://mounts/tests/test_saddle_pass.gd" },
    @{ Name = "test_whistle_town"; Script = "res://mounts/tests/test_whistle_town.gd" },
    @{ Name = "test_ride_pose"; Script = "res://mounts/tests/test_ride_pose.gd" },
    @{ Name = "test_getting_on"; Script = "res://mounts/tests/test_getting_on.gd" },
    @{ Name = "test_getting_down"; Script = "res://mounts/tests/test_getting_down.gd" },
    @{ Name = "test_mount_saved_e2e"; Script = "res://scenes/valley/tests/test_mount_saved_e2e.gd" },
    @{ Name = "test_valley_mounts"; Script = "res://scenes/valley/tests/test_valley_mounts.gd" },
    @{ Name = "test_valley_saddle"; Script = "res://scenes/valley/n/tests/test_valley_saddle.gd" },
    # Vertical slice WS2: the Flagon's door (valley -> inn interior -> valley), the OPENING scene half from New Journey
    # (two runs, about 6 min), and no AI furniture inside the world-furnished hall.
    # Cloud T: the interact key does what the screen says and nothing where it says nothing (valley, Flagon, Vault; planted faults).
    @{ Name = "test_key_as_told"; Script = "res://scenes/valley/tests/test_key_as_told.gd" },
    @{ Name = "test_key_as_told_country"; Script = "res://scenes/valley/tests/test_key_as_told_country.gd" },
    @{ Name = "test_inn_gone_guest"; Script = "res://scenes/inn/tests/test_inn_gone_guest.gd" },
    @{ Name = "test_inn_key_as_told"; Script = "res://scenes/inn/tests/test_inn_key_as_told.gd" },
    @{ Name = "test_hall_pages_by_keys"; Script = "res://scenes/inn/tests/test_hall_pages_by_keys.gd" },
    # Cloud T: the awareness eye (who sees him while he sneaks or does wrong), valley and Flagon.
    @{ Name = "test_awareness_eye"; Script = "res://scenes/valley/tests/test_awareness_eye.gd" },
    @{ Name = "test_inn_awareness_eye"; Script = "res://scenes/inn/tests/test_inn_awareness_eye.gd" },
    # Cloud T: the opt-in play log; the rules of the journey in the Chronicle book, after Continue too; the forecast of New Journey.
    @{ Name = "test_play_log"; Script = "res://tests/playlog/test_play_log.gd" },
    @{ Name = "test_journey_rules_page"; Script = "res://tests/ui/test_journey_rules_page.gd" },
    @{ Name = "test_journey_forecast"; Script = "res://scenes/menu/tests/test_journey_forecast.gd" },
    # Cloud T: rules that clash are told with advice, a changed realm is called custom, a size above the tried one is warned of; the web view stand-in says it is away.
    @{ Name = "test_journey_clash"; Script = "res://scenes/menu/tests/test_journey_clash.gd" },
    @{ Name = "test_web_view_stub"; Script = "res://tests/ui/test_web_view_stub.gd" },
    @{ Name = "test_vault_key_as_told"; Script = "res://scenes/dungeon/tests/test_vault_key_as_told.gd" },
    @{ Name = "test_told_spell_keys"; Script = "res://tests/ui/test_told_spell_keys.gd" },
    @{ Name = "test_whole_notices"; Script = "res://ui/tests/test_whole_notices.gd" },
    @{ Name = "test_flagon_door"; Script = "res://tests/slice_ws2/test_flagon_door.gd" },
    @{ Name = "test_esc_takes_the_top"; Script = "res://tests/ui/test_esc_takes_the_top.gd" },
    @{ Name = "test_esc_hamlet_inn"; Script = "res://tests/ui/test_esc_hamlet_inn.gd" },
    # P1 perf: the Flagon's door parks the valley and keeps the inn warm (no rebuild either way), 0 orphans.
    @{ Name = "test_door_parking"; Script = "res://tests/prod_perf/test_door_parking.gd" },
    @{ Name = "test_sound_and_parking"; Script = "res://tests/prod_perf/test_sound_and_parking.gd" },
    @{ Name = "test_journey_card"; Script = "res://tests/prod_perf/test_journey_card.gd" },
    @{ Name = "test_continue_there"; Script = "res://tests/prod_perf/test_continue_there.gd" },
    # P1 perf: the caches shipped in the package (manifest, hashes, export filter, lookups, a mod misses), and a
    # rebake in process that fails when any shipped byte is stale (about 50 s).
    @{ Name = "test_shipped_cache"; Script = "res://tests/prod_perf/test_shipped_cache.gd" },
    @{ Name = "test_shipped_cache_fresh"; Script = "res://tests/prod_perf/test_shipped_cache_fresh.gd" },
    @{ Name = "test_first_ten_minutes"; Script = "res://tests/slice_ws2/test_first_ten_minutes.gd" },
    @{ Name = "test_first_ten_minutes_stress"; Script = "res://tests/slice_ws2/test_first_ten_minutes_stress.gd" },
    @{ Name = "test_core_init_counts"; Script = "res://scenes/tests/test_core_init_counts.gd" },
    # B2 cloud X: the life systems' hook into the walked valley's interact key, from New Journey (about 1 min).
    @{ Name = "test_valley_life_hook"; Script = "res://tests/life/test_valley_life_hook.gd" },
    # B2 cloud X part 3: companions recruited in town, following, spoken approval, camp, gear, save (about 3 min).
    @{ Name = "test_life_companions"; Script = "res://tests/life/test_life_companions.gd" },
    # Cloud X LIFE_GAPS plan 1: a loyal companion is felt (Alden's guard at the crag, near and 20 m off; the others; F5/F9; faults).
    @{ Name = "test_life_bond"; Script = "res://tests/life/test_life_bond.gd" },
    # Audit 1 item 7 (cloud X): companions earned by a deed, a price or a talk; one free follower; no remark before a deed (about 4 min).
    @{ Name = "test_fix_companions"; Script = "res://tests/life/test_fix_companions.gd" },
    # Cloud X voice (docs/cloud/x/VOICE.md 5-6): pools of four or more, Maren heard through a day, travellers by where they
    # are bound, a guard and townsfolk through a day: no line twice in a day; rain vs dry; LineMemory saved (about 4 min).
    @{ Name = "test_voice_lines"; Script = "res://tests/voice/test_voice_lines.gd" },
    # B2 cloud X part 4 (property): buy a house in the walked town at its door, sleep, chest, furnish, lodger, upkeep.
    @{ Name = "test_life_property"; Script = "res://tests/life/test_life_property.gd" },
    # Cloud X A39: the bought house is gone into; furniture placed, moved and put by; bed, chest, F5/F9 inside; the will at the hearth.
    @{ Name = "test_life_house_inside"; Script = "res://tests/life/test_life_house_inside.gd" },
    @{ Name = "test_life_house_outside"; Script = "res://tests/life/test_life_house_outside.gd" },
    # B2 cloud X (LIFE_GAPS plan 2): wed, the family lives in the house bought in town; repossession and return; page P's two buttons gone.
    @{ Name = "test_bed_at_the_bar"; Script = "res://tests/life/test_bed_at_the_bar.gd" },
    @{ Name = "test_mare_by_key"; Script = "res://tests/life/test_mare_by_key.gd" },
    @{ Name = "test_life_family_home"; Script = "res://tests/life/test_life_family_home.gd" },
    # Cloud X LIFE_GAPS plan 3: a loyal companion killed at the crag leaves you their house (will, tenth, bed, F5/F9, upkeep); at 25 it is sold; faults.
    @{ Name = "test_life_inheritance"; Script = "res://tests/life/test_life_inheritance.gd" },
    # Cloud X friends (docs/cloud/x/companions.md): the rules in seconds; a neighbour asked along, wishes, the band crouching;
    # a companion wronged too often, warned of twice, who goes to the watch or off with a share of the purse; planted faults.
    @{ Name = "test_friends_rules"; Script = "res://tests/life/test_friends_rules.gd" },
    @{ Name = "test_life_friends"; Script = "res://tests/life/test_life_friends.gd" },
    @{ Name = "test_life_betrayal"; Script = "res://tests/life/test_life_betrayal.gd" },
    # Every fall of a day makes the next blade likelier to be the last; warned, on the card, mended by a night; planted fault.
    @{ Name = "test_life_companion_falls"; Script = "res://tests/life/test_life_companion_falls.gd" },
    @{ Name = "test_pack_swim_words"; Script = "res://tests/life/test_pack_swim_words.gd" },
    @{ Name = "test_opening_habits"; Script = "res://people/tests/test_opening_habits.gd" },
    # B2 cloud X part 4: the houses' arrears, repossession, recovery, catch-up cap and save section (headless session).
    @{ Name = "test_m_valley_homes_rules"; Script = "res://tests/world/test_m_valley_homes_rules.gd" },
    # Cloud W ledger (house chest): New Journey -> buy a house, goods/money/item into its ItemLedger chest (weigh nothing), sleep, F5/F9, out again; old stash migrates (about 3 min).
    @{ Name = "test_w_ledger_chest"; Script = "res://tests/w_ledger/test_w_ledger_chest.gd" },
    # Cloud W one ledger: one life by player commands: buy, steal, gather, fish, a house, all into its chest, sleep, F5/F9, out, sell (about 4 min).
    @{ Name = "test_w_one_ledger_journey"; Script = "res://tests/w_ledger/test_w_one_ledger_journey.gd" },
    # B2 cloud X skills: felt perks, skill toasts, the drill-master's paid lessons, forge smithing, save/load (about 2 min).
    @{ Name = "test_life_skills"; Script = "res://tests/life/test_life_skills.gd" },
    # cloud SK: the skill tree engine on the real data (every perk's keys, bounds, saves, npc trees; seconds).
    @{ Name = "test_sk_book"; Script = "res://tests/sk/test_sk_book.gd" },
    @{ Name = "test_sk_pace"; Script = "res://tests/sk/test_sk_pace.gd" },
    # cloud SK part 8: seven bots, one a path, thirty days on the real trees; pace, power and variety bands (seconds).
    @{ Name = "test_sk_bots"; Script = "res://tests/sk/test_sk_bots.gd" },
    # cloud SK: New Journey -> seed, learning by doing, the choice card after a rest, the drill-master unlearns, model, save/load.
    @{ Name = "test_sk_trees_live"; Script = "res://tests/sk/test_sk_trees_live.gd" },
    # cloud SK: reach as a player gets there (audit 1 rule 1): clicks from Title, keys through Input, card clicks (minutes).
    @{ Name = "test_sk_reach_player"; Script = "res://tests/sk/test_sk_reach_player.gd" },
    # Cloud SK part presence: charm, leadership and trade keys at their consumers, pure (seconds).
    @{ Name = "test_sk_presence_keys"; Script = "res://tests/sk/test_sk_presence_keys.gd" },
    # Cloud SK part presence: from New Journey, talk, the muster and the stall teach; a rest's card; perks felt; save (minutes).
    @{ Name = "test_sk_presence"; Script = "res://tests/sk/test_sk_presence.gd" },
    # Cloud SK part grit: brawling, athletics and smithing trees learned and felt from New Journey (player input; minutes).
    @{ Name = "test_sk_grit"; Script = "res://tests/sk/test_sk_grit.gd" },
    # Cloud SK part grit: every grit effect key at its consumer, perk vs the other side (headless, seconds).
    @{ Name = "test_sk_grit_keys"; Script = "res://tests/sk/test_sk_grit_keys.gd" },
    # Cloud SK part might: blade, heavy, polearm trees: every key at its consumer, pure (seconds) and from New Journey
    # by player commands (lesson, rack, post, rest, the choice card, quick save/load; about 6 min).
    @{ Name = "test_sk_might_keys"; Script = "res://tests/sk/test_sk_might_keys.gd" },
    @{ Name = "test_sk_might"; Script = "res://tests/sk/test_sk_might.gd" },
    # Cloud SK acts (docs/cloud/sk/ACTS.md): the weapon trees' acts at the foe's own brain and body, the rest at the rule
    # that carries each with the count of all 400 perks (pure, about a minute each), and five of them by keys from New Journey.
    @{ Name = "test_sk_acts_keys"; Script = "res://tests/sk/test_sk_acts_keys.gd" },
    @{ Name = "test_sk_acts_rules"; Script = "res://tests/sk/test_sk_acts_rules.gd" },
    @{ Name = "test_sk_acts"; Script = "res://tests/sk/test_sk_acts.gd" },
    # Cloud SK trees: perks that gave nothing, cured (New Journey, minutes); climbing credited alike at any frame rate (seconds).
    @{ Name = "test_sk_perks_felt"; Script = "res://tests/sk/test_sk_perks_felt.gd" },
    @{ Name = "test_sk_climb"; Script = "res://tests/sk/test_sk_climb.gd" },
    # Cloud SK part lore: medicine, stewardship, elements, mysteries keys at their consumers (pure, seconds).
    @{ Name = "test_sk_lore_keys"; Script = "res://tests/sk/test_sk_lore_keys.gd" },
    # Cloud SK part lore: the bench, the staff, a house, the choice card after a rest, save/load (New Journey, minutes).
    @{ Name = "test_sk_lore"; Script = "res://tests/sk/test_sk_lore.gd" },
    # Cloud SK magic, core: a spell learned, written, readied and cast from New Journey by keys and cards.
    @{ Name = "test_sk_magic_core"; Script = "res://tests/sk/test_sk_magic_core.gd" },
    @{ Name = "test_sk_places"; Script = "res://tests/sk/test_sk_places.gd" },
    # A school from a person, a book and a story's pay (spec G124).
    @{ Name = "test_sk_magic_tutor"; Script = "res://tests/sk/test_sk_magic_tutor.gd" },
    # Cloud SK: the townspeople who teach a skill and the books that do: the rules (seconds), and lived from New Journey.
    @{ Name = "test_sk_teachers"; Script = "res://tests/sk/test_sk_teachers.gd" },
    @{ Name = "test_sk_teachers_live"; Script = "res://tests/sk/test_sk_teachers_live.gd" },
    @{ Name = "test_sk_ways"; Script = "res://tests/sk/test_sk_ways.gd" },
    @{ Name = "test_sk_now"; Script = "res://tests/sk/test_sk_now.gd" },
    @{ Name = "test_sk_schools"; Script = "res://tests/sk/test_sk_schools.gd" },
    @{ Name = "test_sk_schools_live"; Script = "res://tests/sk/test_sk_schools_live.gd" },
    # Cloud SK magic, bodies: what each school does to a body at its consumer (no valley), and lived from New Journey.
    @{ Name = "test_sk_magic_bodies_keys"; Script = "res://tests/sk/test_sk_magic_bodies_keys.gd" },
    @{ Name = "test_sk_magic_bodies"; Script = "res://tests/sk/test_sk_magic_bodies.gd" },
    # Cloud SK magic, law: the regime table, what counts as harm, one cast one deed (no valley).
    @{ Name = "test_sk_magic_law_rules"; Script = "res://tests/sk/test_sk_magic_law_rules.gd" },
    # Cloud SK magic, law: warned, charged, arrested, licensed, and rot, from New Journey by keys and cards (minutes).
    @{ Name = "test_sk_magic_law"; Script = "res://tests/sk/test_sk_magic_law.gd" },
    @{ Name = "test_sk_magic_places"; Script = "res://tests/sk/test_sk_magic_places.gd" },
    # Cloud SK magic, foes: the rules, bodies and the bone lich without a valley; then a hedge-caster met on the road, live.
    @{ Name = "test_sk_magic_foes_keys"; Script = "res://tests/sk/test_sk_magic_foes_keys.gd" },
    # Cloud SK magic (QA V72): the first staff lays Flame, Tide and Storm on the quick keys; Tab and the numbers by the physical keys.
    @{ Name = "test_sk_magic_first_staff"; Script = "res://tests/sk/test_sk_magic_first_staff.gd" },
    # Cloud SK magic, spec G117: the reagent pouch filled at the writing table and what it does to written spells (minutes).
    @{ Name = "test_sk_magic_pouch"; Script = "res://tests/sk/test_sk_magic_pouch.gd" },
    # Cloud SK magic, spec G125: New Journey's rules of magic reach teachers, books, prices and practice (no valley); then the cards, live.
    @{ Name = "test_sk_magic_knobs"; Script = "res://tests/sk/test_sk_magic_knobs.gd" },
    @{ Name = "test_sk_magic_knobs_live"; Script = "res://tests/sk/test_sk_magic_knobs_live.gd" },
    @{ Name = "test_sk_magic_foes"; Script = "res://tests/sk/test_sk_magic_foes.gd" },
    # Cloud SK magic, specs G121, G110, G118, P44: a hedge-caster by his temper and the law (the rules, then met three times on the
    # road, live); Tide then Storm at the wolf pack and Flame past the end of his Will; the barrow's dead before a ward (minutes).
    @{ Name = "test_sk_magic_temper"; Script = "res://tests/sk/test_sk_magic_temper.gd" },
    @{ Name = "test_sk_magic_temper_live"; Script = "res://tests/sk/test_sk_magic_temper_live.gd" },
    @{ Name = "test_sk_magic_soaked"; Script = "res://tests/sk/test_sk_magic_soaked.gd" },
    @{ Name = "test_sk_magic_hallowed"; Script = "res://tests/sk/test_sk_magic_hallowed.gd" },
    # Cloud SK magic: statuses, Will, a mantle and a burn through quick save and quick load, on the road and in the barrow.
    @{ Name = "test_sk_magic_saves"; Script = "res://tests/sk/test_sk_magic_saves.gd" },
    # Cloud SK: attribute points and the open perk choice spent on the Character page (K) by keys; kept by a save.
    @{ Name = "test_sk_points"; Script = "res://tests/sk/test_sk_points.gd" },
    # The skill trees on the K page (cloud SK, V122): twenty skills, focus, the open choice and the tiers, by keys (~2 min).
    @{ Name = "test_sk_tree_page"; Script = "res://tests/sk/test_sk_tree_page.gd" },
    # Cloud SK, the character sheet: what each card says of several starts, no valley; then the page itself from New Journey by
    # keys, a real blow changes its words, a save keeps them (minutes).
    @{ Name = "test_sk_heavy_word"; Script = "res://tests/sk/test_sk_heavy_word.gd" },
    @{ Name = "test_sk_sheet"; Script = "res://tests/sk/test_sk_sheet.gd" },
    @{ Name = "test_sk_sheet_live"; Script = "res://tests/sk/test_sk_sheet_live.gd" },
    # Cloud SK magic, marks on the body: the count, the wearing off, the saved form (no valley); then from New Journey by keys,
    # read off the drawn body and the first-person arms (minutes).
    @{ Name = "test_sk_marks_rules"; Script = "res://tests/sk/test_sk_marks_rules.gd" },
    @{ Name = "test_sk_magic_marks"; Script = "res://tests/sk/test_sk_magic_marks.gd" },
    # Cloud SK magic, live proofs from New Journey: a spell as defence in the town and Sanctity on the war band; his spells at a
    # wild lair on foot (REALM_REGION=1 set by the test); the bone lich reached on foot and his spell met (the same); the
    # second seat (--slot=1) learning, casting, judged and saved. Minutes each.
    @{ Name = "test_sk_magic_town"; Script = "res://tests/sk/test_sk_magic_town.gd" },
    @{ Name = "test_sk_people_harm"; Script = "res://tests/sk/test_sk_people_harm.gd" },
    @{ Name = "test_sk_street_eyes"; Script = "res://tests/sk/test_sk_street_eyes.gd" },
    @{ Name = "test_sk_house_burns"; Script = "res://tests/sk/test_sk_house_burns.gd" },
    @{ Name = "test_sk_magic_wilds"; Script = "res://tests/sk/test_sk_magic_wilds.gd" },
    @{ Name = "test_sk_magic_lich"; Script = "res://tests/sk/test_sk_magic_lich.gd" },
    @{ Name = "test_sk_magic_seat"; Script = "res://tests/sk/test_sk_magic_seat.gd" },
    # Cloud SK magic, weather and iron, live from New Journey: Storm and Flame at the yard's posts, dry and in rain.
    @{ Name = "test_sk_magic_rain"; Script = "res://tests/sk/test_sk_magic_rain.gd" },
    # Cloud SK magic, a spell bound to a blade: the rules on the duel bench (a minute), what it is worth over a sequence of
    # fights (several minutes), and lived from New Journey by keys and cards.
    @{ Name = "test_sk_magic_binding_rules"; Script = "res://tests/sk/test_sk_magic_binding_rules.gd" },
    @{ Name = "test_sk_magic_binding_balance"; Script = "res://tests/sk/test_sk_magic_binding_balance.gd" },
    @{ Name = "test_sk_magic_binding"; Script = "res://tests/sk/test_sk_magic_binding.gd" },
    # Cloud SK magic: a theme that brings its own magic words brings all of them.
    @{ Name = "test_sk_magic_words"; Script = "res://tests/sk/test_sk_magic_words.gd" },
    # Soak, then shock, in the matter simulation (no special case in the code).
    @{ Name = "test_soak_shock"; Script = "res://magic/tests/test_soak_shock.gd" },
    # Cloud SK magic, river: ice on open water, foes at the water and rot on the lock-up's bars, by rule (seconds); then
    # the river frozen, crossed and thawed under pursuers, and the way out through the bars, from New Journey (minutes each).
    @{ Name = "test_sk_river_keys"; Script = "res://tests/sk/test_sk_river_keys.gd" },
    @{ Name = "test_sk_river"; Script = "res://tests/sk/test_sk_river.gd" },
    @{ Name = "test_foe_ford"; Script = "res://scenes/valley/tests/test_foe_ford.gd" },
    @{ Name = "test_sk_bars"; Script = "res://tests/sk/test_sk_bars.gd" },
    # Cloud SK magic, balance: casters and fighters of the third hour against the same foes, on the game's own fight code
    # with no valley (docs/cloud/sk/MAGIC_CURVES.md; about two and a half minutes; the wide sweep is SK_BALANCE="hours=...").
    @{ Name = "test_sk_balance"; Script = "res://tests/sk/test_sk_balance.gd" },
    # Cloud SK part finesse: short blades, bows, riding learned by doing and their perks felt live, from New Journey.
    @{ Name = "test_sk_finesse"; Script = "res://tests/sk/test_sk_finesse.gd" },
    # Cloud SK part finesse: the finesse keys' consumers called with and without each perk (no valley).
    @{ Name = "test_sk_finesse_keys"; Script = "res://tests/sk/test_sk_finesse_keys.gd" },
    # Cloud SK part wits: every roguery/scouting/tactics/engineering key at its consumer, with and without the perk (pure).
    @{ Name = "test_sk_wits_keys"; Script = "res://tests/sk/test_sk_wits_keys.gd" },
    # Cloud SK part wits: New Journey -> theft, the fence, walking out, a battle, a plot; the choice card; perks live; save/load.
    @{ Name = "test_sk_wits"; Script = "res://tests/sk/test_sk_wits.gd" },
    # B2 cloud X factions: New Journey -> join, rank, council motion sits on the clock, town effect, hall door, save/load (about 12 min; 21 on a full machine)
    @{ Name = "test_life_factions"; Script = "res://tests/life/test_life_factions.gd" },
    # Cloud X rank (docs/cloud/x/rank.md): how people speak to him by rank and standing, their asks, the doors, the fall told; F5/F9; faults.
    @{ Name = "test_life_regard"; Script = "res://tests/life/test_life_regard.gd" },
    @{ Name = "test_life_regard_station"; Script = "res://tests/life/test_life_regard_station.gd" },
    # B2 cloud X part 5 (docs/cloud/x/law.md): a theft, the watch, a cell and time served, the fence, a disguise, the assize.
    @{ Name = "test_life_law"; Script = "res://tests/life/test_life_law.gd" },
    # Cloud X roles (docs/cloud/x/roles.md), the country on: the law by role in a village and a town; a house bought in each.
    @{ Name = "test_own_life"; Script = "res://tests/life/test_own_life.gd" },
    @{ Name = "test_watch_sets_out"; Script = "res://tests/life/test_watch_sets_out.gd" },
    @{ Name = "test_life_law_country"; Script = "res://tests/life/test_life_law_country.gd" },
    @{ Name = "test_life_home_country"; Script = "res://tests/life/test_life_home_country.gd" },
    @{ Name = "test_town_voices_live"; Script = "res://tests/life/test_town_voices_live.gd" },
    @{ Name = "test_life_thief_country"; Script = "res://tests/life/test_life_thief_country.gd" },
    # Cloud X night (docs/cloud/x/night.md): a curfew that is kept (word, coin, heels), a thief met in the dark; F5/F9; planted faults (about 8 min).
    @{ Name = "test_life_curfew"; Script = "res://tests/life/test_life_curfew.gd" },
    # The curfew of a town in the country, kept by its own watch (cloud X).
    @{ Name = "test_curfew_country"; Script = "res://tests/life/test_curfew_country.gd" },
    # Cloud X night: a thief reported, held, judged by the reeve, in the stocks and away from the stall, back after; F5/F9; planted faults (about 6 min).
    @{ Name = "test_life_sentence"; Script = "res://tests/life/test_life_sentence.gd" },
    # Cloud SK with X: who sees a crime: close and facing always does, a low crate hides nobody who stands (seconds, no valley).
    @{ Name = "test_witness_rule"; Script = "res://tests/life/test_witness_rule.gd" },
    # Cloud W ledger, law lane: stolen wares are ItemLedger goods with the stolen mark; stall refuses, fence buys, F5/F9 keep it.
    @{ Name = "test_w_ledger_law"; Script = "res://tests/w_ledger/test_w_ledger_law.gd" },
    # AUDIT_1 item 4 (cloud X fix-forge): five E presses at the forge, grooming twice at the stables, a night, the forge again.
    @{ Name = "test_fix_forge"; Script = "res://tests/life/test_fix_forge.gd" },
    # Audit 2 item 6 (cloud X): a lesson takes its hour and is one a day, refused with when, saved, planted faults (about 3 min).
    @{ Name = "test_fix_lessons"; Script = "res://tests/life/test_fix_lessons.gd" },
    # AUDIT_1 #4, the grooming on its own: once a day, an hour, per slot, saved; its own planted fault (about 3 min).
    @{ Name = "test_groom_bound"; Script = "res://tests/life/test_groom_bound.gd" },
    # Cloud X fix (AUDIT_1 item 9): theft and arson charged, Resist costs, the verdict clears the warrant, one wanted record (about 4 min)
    @{ Name = "test_fix_crime"; Script = "res://tests/life/test_fix_crime.gd" },
    @{ Name = "test_we_horse_e2e"; Script = "res://scenes/valley/we/tests/test_we_horse_e2e.gd" },
    @{ Name = "test_we_poaching_e2e"; Script = "res://scenes/valley/we/tests/test_we_poaching_e2e.gd" },
    # Cloud X: a crime is charged when it is seen, at what a hungry town asks; the watch catches a walking player (QA audit 2 #4).
    @{ Name = "test_crime_seen"; Script = "res://tests/life/test_crime_seen.gd" },
    # Being wanted shuts doors: keepers refuse, sell dear or warn by nature; the smith has no work; planted fault (SP S26).
    @{ Name = "test_life_wanted"; Script = "res://tests/life/test_life_wanted.gd" },
    # Six thefts and nobody saw (law.md): the notice die per deed, the sight line over a counter, planted faults. Seconds.
    # What a witness, a gossip and a keeper say, checked for slips of grammar and for lines no person would say (seconds).
    @{ Name = "test_grammar_fixes"; Script = "res://dialogue/tests/test_grammar_fixes.gd" },
    @{ Name = "test_crime_notice"; Script = "res://tests/life/test_crime_notice.gd" },
    @{ Name = "test_w_watch_comes"; Script = "res://tests/life/test_w_watch_comes.gd" },
    @{ Name = "test_w_dear_morning"; Script = "res://tests/life/test_w_dear_morning.gd" },
    # Cloud X silencing a witness (law.md): price, odds, fear, court, saves and their planted faults on a headless session (under a minute).
    @{ Name = "test_silence_rules"; Script = "res://tests/life/test_silence_rules.gd" },
    @{ Name = "test_hearing_rules"; Script = "res://tests/life/test_hearing_rules.gd" },
    # The same from New Journey: the stall's quiet word, paid, refused and told, frightened, F5/F9, the assize without her (several minutes).
    @{ Name = "test_life_silence"; Script = "res://tests/life/test_life_silence.gd" },
    # Cloud X people with lives (lives.md): ten years of births, deaths and heirs in eight towns, saves, planted faults (seconds).
    @{ Name = "test_lives_rules"; Script = "res://tests/life/test_lives_rules.gd" },
    # The same from New Journey: a neighbour dies, the talk, the graveside, F5/F9, the heir at the post, a cradle (several minutes).
    @{ Name = "test_life_births_deaths"; Script = "res://tests/life/test_life_births_deaths.gd" },
    # Cloud X fix (QA audit 1 round 2 #2, #3, #10): downed at the bandits' camp, the wolf den and the barrow by keys:
    # one defeat, one consequence, woken clear of the foes; the Ironman hint says what the code does (about 8 min).
    @{ Name = "test_fix_defeat"; Script = "res://tests/life/test_fix_defeat.gd" },
    # Cloud X V85: standing still in the barrow and the Sunken Vault: one defeat, one price, clear of the foes, F5/F9, planted faults (about 8 min).
    @{ Name = "test_life_dungeon_defeat"; Script = "res://tests/life/test_life_dungeon_defeat.gd" },
    # Cloud X G107: Ironman: a death ends the journey or hands it to the heir; no save brings the dead back (about 8 min).
    @{ Name = "test_life_permadeath"; Script = "res://tests/life/test_life_permadeath.gd" },
    # Cloud X G106: taken by the outlaws: held at their camp, every way out with its price, F5/F9, planted faults (about 4 min).
    @{ Name = "test_life_captive"; Script = "res://tests/life/test_life_captive.gd" },
    # Cloud CT: beaten out in the country he wakes on the ground there, not under it (about 3 min).
    @{ Name = "test_region_defeat_wake"; Script = "res://tests/life/test_region_defeat_wake.gd" },
    # Cloud CT, P50: the ordinary homes: who is in, the words (pure); knocked at, walked into and looked at from New Journey (about 4 min).
    @{ Name = "test_town_home_visits"; Script = "res://world/townlife/tests/test_town_home_visits.gd" },
    @{ Name = "test_town_home_journey"; Script = "res://tests/townlife/test_town_home_journey.gd" },
    @{ Name = "test_town_home_walls"; Script = "res://tests/townlife/test_town_home_walls.gd" },
    # Cloud CT, V45: the rooms behind the trade houses, the keeper at work, one job done in each (about 5 min).
    @{ Name = "test_town_trade_rooms"; Script = "res://tests/townlife/test_town_trade_rooms.gd" },
    # Cloud CT, V91/A52: the council's chamber: the keeper, the sitting evening, listen, speak, the vote and its effect (about 5 min).
    @{ Name = "test_town_council_hall"; Script = "res://tests/townlife/test_town_council_hall.gd" },
    # The same chamber against a session without a world: the chosen councillor, ballots, two players, 22:00, the stall toll (under a minute).
    @{ Name = "test_town_council_session"; Script = "res://world/townlife/tests/test_town_council_session.gd" },
    # Cloud X: the inn says the hour it is and the crowd it has (seconds).
    @{ Name = "test_inn_hour"; Script = "res://tests/life/test_inn_hour.gd" },
    # Cloud X defeat frame: the lost hours behind the card: the same hash as in one call, no frame over 0.1 s, and a second
    # blow, a save, a load and leaving in the middle (about 2 min).
    @{ Name = "test_defeat_frame"; Script = "res://tests/life/test_defeat_frame.gd" },
    # Cloud X sleep frame: a sleep and a long wait behind the card: the same world and save as in one call, the sleep's save read a
    # part a frame, no frame over 0.1 s, and a save, a load and leaving in the middle (about 5 min; 10 on a shared box).
    @{ Name = "test_sleep_frame"; Script = "res://tests/life/test_sleep_frame.gd" },
    # Cloud X voice item 3: no two living people of Belorgard share a first name; names spelled as data/names/canon.json (about 1.5 min).
    @{ Name = "test_voice_names"; Script = "res://tests/voice/test_voice_names.gd" },
    # Audit 2 item 9 (cloud X): what the screen shows for "[@interact]", doubled articles, raw Chronicle lines and dates, strangers missed (about 3 min).
    @{ Name = "test_voice_slips"; Script = "res://tests/voice/test_voice_slips.gd" },
    # Ledger P33, P34, V126 (cloud X): everybody in Belorgard asked everything for an afternoon: under one sentence in ten from two mouths; planted fault (about 4 min).
    @{ Name = "test_life_lines"; Script = "res://tests/life/test_life_lines.gd" },
    # Cloud Y part 1: the wild encounter director, pure and headless (world facts -> kinds, pacing mean and bounds).
    @{ Name = "test_wild_director"; Script = "res://tests/wild/test_wild_director.gd" },
    # Cloud Y part 1: an encounter on the road from New Journey by player commands (walk, prompt, card, trace, save).
    @{ Name = "test_wild_encounters_journey"; Script = "res://tests/wild/test_wild_encounters_journey.gd" },
    # Cloud Y: one road meeting in each of the six worlds that only it has: rules, words, pacing, saves (under a minute).
    @{ Name = "test_wild_evenings"; Script = "res://tests/wild/test_wild_evenings.gd" },
    # Cloud Y: the first evening of each of the six worlds from New Journey, by keys and card buttons (two worlds a suite, 5-10 min each).
    @{ Name = "test_wild_evenings_journey"; Script = "res://tests/wild/test_wild_evenings_journey.gd" },
    @{ Name = "test_wild_evenings_journey_2"; Script = "res://tests/wild/test_wild_evenings_journey_2.gd" },
    @{ Name = "test_wild_evenings_journey_3"; Script = "res://tests/wild/test_wild_evenings_journey_3.gd" },
    # Play review 22: ten seconds standing still beside two toll-takers met on the road costs health; measures the time to fall.
    @{ Name = "test_toll_takers_strike"; Script = "res://tests/wild/test_toll_takers_strike.gd" },
    # Cloud U part 1: road life, pure (the mean by class and hour, war, fair, night camps, rain, flight, caps; planted faults).
    @{ Name = "test_road_life_model"; Script = "res://tests/roadlife/test_road_life_model.gd" },
    @{ Name = "test_companion_pose"; Script = "res://scenes/valley/tests/test_companion_pose.gd" },
    @{ Name = "test_town_nav"; Script = "res://ai/tests/test_town_nav.gd" },
    @{ Name = "test_stand_tick"; Script = "res://ai/tests/test_stand_tick.gd" },
    # Cloud U part 1: traffic from New Journey by player commands (meet kinds, prompt, card, news, trade, help, save, flight).
    @{ Name = "test_road_life_journey"; Script = "res://tests/roadlife/test_road_life_journey.gd" },
    # Cloud U war (AUDIT_2 #1): a declared war from New Journey: price, march, battle, terms; win, stay, lose; F5/F9 (about 8 min).
    # Cloud U war: the decree desk and the realm battle chain onto the command bus once each, in any order (seconds).
    @{ Name = "test_sink_chain"; Script = "res://tests/war/test_sink_chain.gd" },
    @{ Name = "test_war_march"; Script = "res://tests/war/test_war_march.gd" },
    @{ Name = "test_war_stay"; Script = "res://tests/war/test_war_stay.gd" },
    @{ Name = "test_war_recall"; Script = "res://tests/war/test_war_recall.gd" },
    @{ Name = "test_war_lose"; Script = "res://tests/war/test_war_lose.gd" },
    @{ Name = "test_war_walls"; Script = "res://tests/war/test_war_walls.gd" },
    @{ Name = "test_small_crown"; Script = "res://tests/war/test_small_crown.gd" },
    @{ Name = "test_war_people"; Script = "res://tests/war/test_war_people.gd" },
    @{ Name = "test_war_brought"; Script = "res://tests/war/test_war_brought.gd" },
    @{ Name = "test_war_reasons"; Script = "res://tests/war/test_war_reasons.gd" },
    @{ Name = "test_war_prices"; Script = "res://tests/war/test_war_prices.gd" },
    # Cloud W (docs/cloud/w/WAR_PLAYED.md): a tribute refused, the war of it, its battle, its peace and the week after, the screen read at every step (about 7 min).
    @{ Name = "test_war_small_matter"; Script = "res://tests/war/test_war_small_matter.gd" },
    # The affairs a long prologue settled are history, not quests (a 52 MB quick save that could not be read back). About 1 min.
    @{ Name = "test_quest_old_history"; Script = "res://tests/world/test_quest_old_history.gd" },
    @{ Name = "test_town_reasons"; Script = "res://tests/war/test_town_reasons.gd" },
    @{ Name = "test_envoys"; Script = "res://tests/war/test_envoys.gd" },
    @{ Name = "test_envoy_bearer"; Script = "res://tests/war/test_envoy_bearer.gd" },
    @{ Name = "test_siege_task"; Script = "res://tests/war/test_siege_task.gd" },
    @{ Name = "test_siege_newcomer"; Script = "res://tests/war/test_siege_newcomer.gd" },
    @{ Name = "test_own_works"; Script = "res://tests/war/test_own_works.gd" },
    # Cloud U (docs/cloud/u/PRESETS.md): a declared war in the realms of the settings that were never walked, one a row.
    @{ Name = "test_war_worlds_same"; Script = "res://tests/war/test_war_worlds_same.gd" },
    @{ Name = "test_war_preset_dark"; Script = "res://tests/war/test_war_preset_dark.gd" },
    @{ Name = "test_war_preset_cities"; Script = "res://tests/war/test_war_preset_cities.gd" },
    @{ Name = "test_war_preset_frontier"; Script = "res://tests/war/test_war_preset_frontier.gd" },
    @{ Name = "test_war_preset_wide"; Script = "res://tests/war/test_war_preset_wide.gd" },
    @{ Name = "test_war_preset_bound"; Script = "res://tests/war/test_war_preset_bound.gd" },
    @{ Name = "test_war_preset_old"; Script = "res://tests/war/test_war_preset_old.gd" },
    @{ Name = "test_siege_host"; Script = "res://tests/war/test_siege_host.gd" },
    @{ Name = "test_siege_near"; Script = "res://tests/war/test_siege_near.gd" },
    @{ Name = "test_siege_seen"; Script = "res://tests/war/test_siege_seen.gd" },
    @{ Name = "test_siege_ruins_stand"; Script = "res://tests/war/test_siege_ruins_stand.gd" },
    @{ Name = "test_siege_sack"; Script = "res://tests/war/test_siege_sack.gd" },
    @{ Name = "test_siege_town"; Script = "res://tests/war/test_siege_town.gd" },
    # Cloud U: somebody asks him to help the town, says why, how long it has, and what it was worth (the book; then by keys).
    @{ Name = "test_siege_asked"; Script = "res://tests/war/test_siege_asked.gd" },
    @{ Name = "test_siege_asked_live"; Script = "res://tests/war/test_siege_asked_live.gd" },
    # Spec S27: who storms his own town with its besiegers is told so on the card, and a week, a save and a load later has lost standing, is
    # remembered and is wanted; the town fallen, only the law lets go. A planted fault for each part.
    # Cloud U: hours that pass at once take the sky's day with them (the road, the wild and the market's week read it).
    @{ Name = "test_days_pass"; Script = "res://tests/war/test_days_pass.gd" },
    # Cloud U, the open country: the Chronicle's parties on its roads, the places war makes, and both met by keys (REALM_REGION=1 by the test).
    @{ Name = "test_road_routes"; Script = "res://tests/roadlife/test_road_routes.gd" },
    @{ Name = "test_country_rumours"; Script = "res://tests/rumours/test_country_rumours.gd" },
    @{ Name = "test_howe_rumour"; Script = "res://tests/rumours/test_howe_rumour.gd" },
    @{ Name = "test_lost_people"; Script = "res://tests/people/test_lost_people.gd" },
    @{ Name = "test_world_errands"; Script = "res://tests/roadlife/test_world_errands.gd" },
    @{ Name = "test_errand_met"; Script = "res://tests/roadlife/test_errand_met.gd" },
    # Cloud U trade: carters bring what one place makes to the one that lacks it; what is told of a price is on its board (TRADE_ROADS.md).
    @{ Name = "test_trade_runs"; Script = "res://tests/roadlife/test_trade_runs.gd" },
    @{ Name = "test_trade_met"; Script = "res://tests/roadlife/test_trade_met.gd" },
    # Cloud U: the seat of the realm and the nearest city, pure over ten worlds, and as told by a board, a post, travellers and a keeper; planted faults (about 4 min).
    @{ Name = "test_seat_ways"; Script = "res://tests/roadlife/test_seat_ways.gd" },
    @{ Name = "test_seat_told"; Script = "res://tests/roadlife/test_seat_told.gd" },
    @{ Name = "test_missing_woman"; Script = "res://tests/people/test_missing_woman.gd" },
    @{ Name = "test_country_parties"; Script = "res://tests/roadlife/test_country_parties.gd" },
    @{ Name = "test_war_places"; Script = "res://tests/war/test_war_places.gd" },
    @{ Name = "test_roadside_clear"; Script = "res://tests/wayside/test_roadside_clear.gd" },
    @{ Name = "test_country_war"; Script = "res://tests/war/test_country_war.gd" },
    @{ Name = "test_siege_own_town"; Script = "res://tests/war/test_siege_own_town.gd" },
    @{ Name = "test_siege_own_town_faults"; Script = "res://tests/war/test_siege_own_town_faults.gd" },
    # Cloud U: Rule a Realm offers three crowns of the living world: the picker (5 seeds), the menu, a journey each.
    @{ Name = "test_three_crowns"; Script = "res://tests/war/test_three_crowns.gd" },
    @{ Name = "test_crown_kept"; Script = "res://tests/war/test_crown_kept.gd" },
    # Cloud U enlist: the rules of serving in a realm's host and the slot's saved service (seconds); then war for one who
    # rules nothing from New Journey: the terms, the roll, the drum, the march, the line, pay, a rank; deserting, making good.
    @{ Name = "test_service_rules"; Script = "res://tests/war/test_service_rules.gd" },
    @{ Name = "test_war_start_own"; Script = "res://tests/war/test_war_start_own.gd" },
    @{ Name = "test_war_first_minutes"; Script = "res://tests/war/test_war_first_minutes.gd" },
    @{ Name = "test_enlist_serve"; Script = "res://tests/war/test_enlist_serve.gd" },
    @{ Name = "test_enlist_field"; Script = "res://tests/war/test_enlist_field.gd" },
    @{ Name = "test_enlist_miss"; Script = "res://tests/war/test_enlist_miss.gd" },
    @{ Name = "test_enlist_fell"; Script = "res://tests/war/test_enlist_fell.gd" },
    @{ Name = "test_enlist_peace"; Script = "res://tests/war/test_enlist_peace.gd" },
    @{ Name = "test_enlist_walk"; Script = "res://tests/war/test_enlist_walk.gd" },
    @{ Name = "test_enlist_frontier"; Script = "res://tests/war/test_enlist_frontier.gd" },
    @{ Name = "test_enlist_absent"; Script = "res://tests/war/test_enlist_absent.gd" },
    # Cloud U laws: the laws of a realm (pure, seconds); the book over a live Chronicle (a real succession cried, prices, beds, slips,
    # saves; a minute); then a law that costs and a law that forbids, met by keys from New Journey, with F5/F9.
    @{ Name = "test_realm_laws"; Script = "res://tests/laws/test_realm_laws.gd" },
    @{ Name = "test_realm_law_book"; Script = "res://tests/laws/test_realm_law_book.gd" },
    @{ Name = "test_laws_journey"; Script = "res://tests/laws/test_laws_journey.gd" },
    @{ Name = "test_law_abroad"; Script = "res://tests/laws/test_law_abroad.gd" },
    # QA AUDIT_10 row 8: the far view is said where one sees far; home's election stays at home.
    @{ Name = "test_far_view_and_vote"; Script = "res://tests/rumours/test_far_view_and_vote.gd" },
    # G075: the bridge-warden and the collector stop the player, name the law, wait for yes or no; walking on is a refusal.
    @{ Name = "test_stop_and_ask_toll"; Script = "res://tests/laws/test_stop_and_ask_toll.gd" },
    @{ Name = "test_stop_and_ask_tithe"; Script = "res://tests/laws/test_stop_and_ask_tithe.gd" },
    @{ Name = "test_stop_and_ask_once"; Script = "res://tests/laws/test_stop_and_ask_once.gd" },
    @{ Name = "test_collector_absent"; Script = "res://tests/laws/test_collector_absent.gd" },
    # Cloud U plot (docs/cloud/u/PLOT.md): the rules and a real Chronicle's plots (half a minute); then the realm's plot met by keys from
    # New Journey, never by its page: joined and struck, given up, kept quiet, a ruler warned, a notable who takes the seat.
    @{ Name = "test_plot_thread"; Script = "res://tests/plot/test_plot_thread.gd" },
    @{ Name = "test_plot_join"; Script = "res://tests/plot/test_plot_join.gd" },
    @{ Name = "test_plot_won"; Script = "res://tests/plot/test_plot_won.gd" },
    @{ Name = "test_plot_expose"; Script = "res://tests/plot/test_plot_expose.gd" },
    @{ Name = "test_plot_silent"; Script = "res://tests/plot/test_plot_silent.gd" },
    @{ Name = "test_plot_warned"; Script = "res://tests/plot/test_plot_warned.gd" },
    @{ Name = "test_plot_crown"; Script = "res://tests/plot/test_plot_crown.gd" },
    @{ Name = "test_plot_cell"; Script = "res://tests/plot/test_plot_cell.gd" },
    @{ Name = "test_plot_rope"; Script = "res://tests/plot/test_plot_rope.gd" },
    # Cloud CT: town life, pure (catalogue, plan, hours, crises, the restock loop, prices in the band, acts, save; planted faults).
    @{ Name = "test_town_model"; Script = "res://world/townlife/tests/test_town_model.gd" },
    # Cloud CT days: what goes on in a town over days, pure (choice by the world, beats, endings, marks, the regular, the save; planted faults).
    @{ Name = "test_town_matter"; Script = "res://world/townlife/tests/test_town_matter.gd" },
    # Cloud CT: each kind file of the three kind batches (stock, prices, hours, crises, every act's outcomes).
    @{ Name = "test_town_kinds1"; Script = "res://world/townlife/tests/test_town_kinds1.gd" },
    @{ Name = "test_town_kinds2"; Script = "res://world/townlife/tests/test_town_kinds2.gd" },
    # Cloud CT parts: the arena (bill, odds, duels, the champion); the alchemist's bench from New Journey (live brew).
    @{ Name = "test_town_arena"; Script = "res://world/townlife/tests/test_town_arena.gd" },
    @{ Name = "test_town_brew_live"; Script = "res://world/townlife/tests/test_town_brew_live.gd" },
    @{ Name = "test_town_kinds3"; Script = "res://world/townlife/tests/test_town_kinds3.gd" },
    # Cloud CT parts: towns by size and a town's rhythm; the bank and money changer; owning a business.
    @{ Name = "test_town_sizes"; Script = "res://world/townlife/tests/test_town_sizes.gd" },
    # Cloud CT: a region town's crises read live from a real Chronicle (a siege begins and ends, a fire is lit) with no replan.
    @{ Name = "test_town_crises"; Script = "res://world/townlife/tests/test_town_crises.gd" },
    @{ Name = "test_town_plans"; Script = "res://world/townlife/tests/test_town_plans.gd" },
    # Cloud CT: what each town of the country is proud of, no two of a country the same (pure).
    @{ Name = "test_town_pride"; Script = "res://world/townlife/tests/test_town_pride.gd" },
    @{ Name = "test_town_fronts"; Script = "res://world/townlife/tests/test_town_fronts.gd" },
    @{ Name = "test_table_sets"; Script = "res://world/townlife/tests/test_table_sets.gd" },
    @{ Name = "test_town_bank"; Script = "res://world/townlife/tests/test_town_bank.gd" },
    @{ Name = "test_bank_and_collector"; Script = "res://tests/life/test_bank_and_collector.gd" },
    @{ Name = "test_pledge_live"; Script = "res://tests/life/test_pledge_live.gd" },
    @{ Name = "test_guild_live"; Script = "res://tests/life/test_guild_live.gd" },
    @{ Name = "test_law_tasks"; Script = "res://tests/life/test_law_tasks.gd" },
    @{ Name = "test_guild_stall_live"; Script = "res://tests/life/test_guild_stall_live.gd" },
    @{ Name = "test_two_cards_a_door"; Script = "res://tests/townlife/test_two_cards_a_door.gd" },
    @{ Name = "test_town_own"; Script = "res://world/townlife/tests/test_town_own.gd" },
    @{ Name = "test_town_own_card"; Script = "res://world/townlife/tests/test_town_own_card.gd" },
    @{ Name = "test_stall_day"; Script = "res://world/townlife/tests/test_stall_day.gd" },
    @{ Name = "test_town_holdings"; Script = "res://world/townlife/tests/test_town_holdings.gd" },
    @{ Name = "test_town_own_trade"; Script = "res://world/townlife/tests/test_town_own_trade.gd" },
    @{ Name = "test_town_credit"; Script = "res://world/townlife/tests/test_town_credit.gd" },
    # Cloud CT, A48: what a prayer gives, once a day, with an end and a number (pure).
    # Cloud CT, A48: confession and its three penances, the word said to the one he robbed (needs cloud X's ValleyLaw.atone).
    @{ Name = "test_town_penance"; Script = "res://tests/townlife/test_town_penance.gd" },
    @{ Name = "test_town_blessing"; Script = "res://world/townlife/tests/test_town_blessing.gd" },
    # Cloud CT, A110: the fair's rules (the four days, the rare things, the butts' and the ring's odds), pure.
    @{ Name = "test_town_fair"; Script = "res://world/townlife/tests/test_town_fair.gd" },
    @{ Name = "test_town_niches"; Script = "res://world/settlement/tests/test_town_niches.gd" },
    @{ Name = "test_saved_for"; Script = "res://world/townlife/tests/test_saved_for.gd" },
    @{ Name = "test_road_days"; Script = "res://world/settlement/tests/test_road_days.gd" },
    @{ Name = "test_land_worth"; Script = "res://world/settlement/tests/test_land_worth.gd" },
    # Cloud CT, A51: the election day's rules (the days, the roll, who wins, once per election, the chair), pure.
    @{ Name = "test_town_election"; Script = "res://world/townlife/tests/test_town_election.gd" },
    @{ Name = "test_town_election_session"; Script = "res://world/townlife/tests/test_town_election_session.gd" },
    # Cloud CT: Belorgard's businesses from New Journey by player commands (shut at dusk, sleep, buy, haggle, work, save, steal).
    @{ Name = "test_town_life_journey"; Script = "res://tests/townlife/test_town_life_journey.gd" },
    @{ Name = "test_town_work_time"; Script = "res://tests/townlife/test_town_work_time.gd" },
    # Cloud CT, S12: eight cards that said something happened now take their time and give their skill or coin, or are shut with the reason.
    @{ Name = "test_cards_keep_their_word"; Script = "res://tests/townlife/test_cards_keep_their_word.gd" },
    @{ Name = "test_town_market_day"; Script = "res://tests/townlife/test_town_market_day.gd" },
    @{ Name = "test_town_fair_day"; Script = "res://tests/townlife/test_town_fair_day.gd" },
    @{ Name = "test_fair_on_its_feast"; Script = "res://tests/townlife/test_fair_on_its_feast.gd" },
    @{ Name = "test_town_election_day"; Script = "res://tests/townlife/test_town_election_day.gd" },
    @{ Name = "test_town_givers"; Script = "res://tests/townlife/test_town_givers.gd" },
    # Cloud CT, A40 and V109: a stall of his own founded, staffed and run for two weeks by keys.
    @{ Name = "test_town_own_week"; Script = "res://tests/townlife/test_town_own_week.gd" },
    # Cloud CT, A48: the paired run from New Journey, with and without a prayer (the wind that comes back, what a keeper asks).
    @{ Name = "test_town_blessing_live"; Script = "res://tests/townlife/test_town_blessing_live.gd" },
    @{ Name = "test_ledger_as_player"; Script = "res://tests/ledger/test_ledger_as_player.gd" },
    # Cloud Y parts 3/4: all 88 POI types resolved in wild_places.json, the planner and cards (headless, seconds).
    @{ Name = "test_wild_places_data"; Script = "res://tests/wild/test_wild_places_data.gd" },
    @{ Name = "test_crag_camp"; Script = "res://tests/wild/test_crag_camp.gd" },
    # Cloud Y part 4: nests and hunting grounds move with season, world and hunting, and recover (headless, seconds).
    @{ Name = "test_wild_nests"; Script = "res://tests/wild/test_wild_nests.gd" },
    # Cloud Y, the hunt: the wind, the prints, the buyer (pure, seconds); stalked, shot, dressed and sold by keys (minutes).
    @{ Name = "test_wild_hunt"; Script = "res://tests/wild/test_wild_hunt.gd" },
    @{ Name = "test_wild_hunt_journey"; Script = "res://tests/wild/test_wild_hunt_journey.gd" },
    # Cloud Y parts 3/4: from New Journey, a shrine's ritual, a hunt at Stag Hollow, save/load (about 2 min).
    @{ Name = "test_wild_places_journey"; Script = "res://tests/wild/test_wild_places_journey.gd" },
    # QA audit 1 #10 (Y): the explorer's route by clicks and keys; every place there has a prompt and an act that changes something.
    @{ Name = "test_wild_places_reach"; Script = "res://tests/wild/test_wild_places_reach.gd" },
    # Cloud Y: the den, the wallow and the grotto change something; the cards tell sentences (QA audit 2, a few minutes).
    @{ Name = "test_wild_places_change"; Script = "res://tests/wild/test_wild_places_change.gd" },
    # Cloud Y (A96, G143): the picture stone and the dark place, each of a dated event of this world: data and forms (a minute), then as a player (some minutes).
    @{ Name = "test_valley_memory_data"; Script = "res://tests/wild/test_valley_memory_data.gd" },
    @{ Name = "test_valley_memory_journey"; Script = "res://tests/wild/test_valley_memory_journey.gd" },
    # INBOX_Y 2026-12-22 #3: with the country on (sets REALM_REGION=1 itself), by keys out of Belorgard to a hamlet; walk-ins fit the ground, none in a town, none twice in the hour (about 10 min).
    @{ Name = "test_wild_country_encounters"; Script = "res://tests/wild/test_wild_country_encounters.gd" },
    @{ Name = "test_wild_road_party"; Script = "res://tests/wild/test_wild_road_party.gd" },
    # Cloud Y: the encounter standing before the player (or the fight with it) is in the save, by keys F5/F9 and Continue; never twice, never after it is answered.
    @{ Name = "test_wild_encounter_save"; Script = "res://tests/wild/test_wild_encounter_save.gd" },
    # Owner's order 2026-12-22 item 2 (Y): sight for discovery, the country planner, the nature acts and their adapter (pure, seconds).
    @{ Name = "test_wild_country_data"; Script = "res://tests/wild/test_wild_country_data.gd" },
    # Owner's order 2026-12-22 item 2 (Y): REALM_REGION=1 set by the test; by keys out of Belorgard to a hamlet: country places found in sight, acted on (about 10 min).
    @{ Name = "test_wild_country_places"; Script = "res://tests/wild/test_wild_country_places.gd" },
    # Cloud Y: REALM_REGION=1 set by the test; by keys out of Belorgard to one of the country's own dens or hunting grounds: found in sight, its card changes something, kept by a save (about 10 min).
    @{ Name = "test_wild_country_nests"; Script = "res://tests/wild/test_wild_country_nests.gd" },
    # Cloud Y: the scenic places by biome, their acts and where the country sets them down (headless, seconds).
    @{ Name = "test_wild_scenic"; Script = "res://tests/wild/test_wild_scenic.gd" },
    # Cloud Y (G137): the road's everyday life asks now and then, not at every step (headless, seconds).
    @{ Name = "test_road_quiet"; Script = "res://tests/wild/test_road_quiet.gd" },
    # Cloud Y: their forms: whole, unlike each other, open to foot and horse, on slopes, on workers (headless, a minute).
    @{ Name = "test_wild_scenic_forms"; Script = "res://tests/wild/test_wild_scenic_forms.gd" },
    # The six forms built last (scenic_forms_d.gd): whole, bounded, solid where they are hard, the same each time (headless, seconds).
    @{ Name = "test_wild_scenic_forms_d"; Script = "res://tests/wild/test_wild_scenic_forms_d.gd" },
    @{ Name = "test_we_places"; Script = "res://tests/we/test_we_places.gd" },
    @{ Name = "test_we_camp"; Script = "res://tests/we/test_we_camp.gd" },
    @{ Name = "test_we_places_journey"; Script = "res://tests/we/test_we_places_journey.gd" },
    @{ Name = "test_we_shelter_journey"; Script = "res://tests/we/test_we_shelter_journey.gd" },
    @{ Name = "test_we_way_meets_e2e"; Script = "res://tests/we/test_we_way_meets_e2e.gd" },
    @{ Name = "test_we_front_e2e"; Script = "res://tests/we/test_we_front_e2e.gd" },
    @{ Name = "test_we_camp_journey"; Script = "res://tests/we/test_we_camp_journey.gd" },
    @{ Name = "test_place_bodies"; Script = "res://tests/wild/test_place_bodies.gd" },
    # Cloud SK's eight strange places: the isle climbed, the garden walked through, the shrine's two hours, the lake that keeps off, water that climbs (~1 min).
    @{ Name = "test_sk_bodies"; Script = "res://tests/sk/test_sk_bodies.gd" },
    @{ Name = "test_sk_old_rites"; Script = "res://tests/sk/test_sk_old_rites.gd" },
    @{ Name = "test_sk_old_rites_live"; Script = "res://tests/sk/test_sk_old_rites_live.gd" },
    @{ Name = "test_sk_old_rites_all"; Script = "res://tests/sk/test_sk_old_rites_all.gd" },
    @{ Name = "test_sk_old_rites_country"; Script = "res://tests/sk/test_sk_old_rites_country.gd" },
    @{ Name = "test_sk_traces"; Script = "res://tests/sk/test_sk_traces.gd" },
    @{ Name = "test_sk_traces_country"; Script = "res://tests/sk/test_sk_traces_country.gd" },
    @{ Name = "test_w_bodies"; Script = "res://world/pois/bodies/w/tests/test_w_bodies.gd" },
    @{ Name = "test_w_bridges"; Script = "res://world/pois/bodies/w/tests/test_w_bridges.gd" },
    @{ Name = "test_place_bodies_walk"; Script = "res://tests/wild/test_place_bodies_walk.gd" },
    @{ Name = "test_place_bodies_stand"; Script = "res://tests/wild/test_place_bodies_stand.gd" },
    @{ Name = "test_bodies_one_a_look"; Script = "res://tests/wild/test_bodies_one_a_look.gd" },
    # Lane creatures: the seven places of beasts (forms, walls, who is there by the hour), and the dens' grown beasts as live foes.
    @{ Name = "test_beast_places"; Script = "res://world/wild/beasts/tests/test_beast_places.gd" },
    @{ Name = "test_beast_lairs"; Script = "res://world/wild/beasts/tests/test_beast_lairs.gd" },
    @{ Name = "test_places_apart"; Script = "res://tests/wild/test_places_apart.gd" },
    @{ Name = "test_place_asks"; Script = "res://tests/wild/test_place_asks.gd" },
    @{ Name = "test_country_elders"; Script = "res://tests/wild/test_country_elders.gd" },
    # Cloud T, 25 December 2026: the country's own rows beside suites that never leave Belorgard (docs/cloud/t/COUNTRY_LIST.md on the hub).
    @{ Name = "test_country_companion"; Script = "res://tests/country/test_country_companion.gd" },
    @{ Name = "test_country_night"; Script = "res://tests/country/test_country_night.gd" },
    @{ Name = "test_country_fight"; Script = "res://tests/country/test_country_fight.gd" },
    @{ Name = "test_country_horse"; Script = "res://tests/country/test_country_horse.gd" },
    @{ Name = "test_country_errand"; Script = "res://tests/country/test_country_errand.gd" },
    @{ Name = "test_country_spell"; Script = "res://tests/country/test_country_spell.gd" },
    @{ Name = "test_place_signs"; Script = "res://tests/wild/test_place_signs.gd" },
    @{ Name = "test_place_materials"; Script = "res://tests/wild/test_place_materials.gd" },
    @{ Name = "test_place_word"; Script = "res://tests/wild/test_place_word.gd" },
    @{ Name = "test_place_worth"; Script = "res://tests/wild/test_place_worth.gd" },
    @{ Name = "test_place_moments_data"; Script = "res://tests/wild/test_place_moments_data.gd" },
    @{ Name = "test_place_moments_stage"; Script = "res://tests/wild/test_place_moments_stage.gd" },
    @{ Name = "test_mouth_room"; Script = "res://tests/wild/test_mouth_room.gd" },
    @{ Name = "test_place_moments"; Script = "res://tests/wild/test_place_moments.gd" },
    @{ Name = "test_place_great_forms"; Script = "res://tests/wild/test_place_great_forms.gd" },
    @{ Name = "test_place_moments_dens"; Script = "res://tests/wild/test_place_moments_dens.gd" },
    @{ Name = "test_home_town"; Script = "res://tests/wild/test_home_town.gd" },
    @{ Name = "test_wolves_wary"; Script = "res://tests/wild/test_wolves_wary.gd" },
    @{ Name = "test_ct_bodies"; Script = "res://tests/bodies/test_ct_bodies.gd" },
    # lane DG bodies A: graves, ruins and fields of the dead: three of a kind in two lands, a walk to every hook, what was done to them (~1 min).
    @{ Name = "test_place_greens"; Script = "res://world/pois/bodies/tests/test_place_greens.gd" },
    @{ Name = "test_place_sod"; Script = "res://world/pois/bodies/tests/test_place_sod.gd" },
    @{ Name = "test_dg_bodies_a"; Script = "res://world/pois/bodies/dg/tests/test_dg_bodies_a.gd" },
    @{ Name = "test_culture_halls"; Script = "res://world/structures/tests/test_culture_halls.gd" },
    @{ Name = "test_quarter_things"; Script = "res://world/structures/tests/test_quarter_things.gd" },
    @{ Name = "test_quarter_things_walk"; Script = "res://world/structures/tests/test_quarter_things_walk.gd" },
    # lane DG: the common ground of a village and a town: its things, the player at them, the rules they stand by, the paving.
    @{ Name = "test_common_things"; Script = "res://world/structures/tests/test_common_things.gd" },
    @{ Name = "test_common_things_walk"; Script = "res://world/structures/tests/test_common_things_walk.gd" },
    @{ Name = "test_common_rules"; Script = "res://world/structures/tests/test_common_rules.gd" },
    @{ Name = "test_region_site_out"; Script = "res://world/region/tests/test_region_site_out.gd" },
    @{ Name = "test_region_left_behind"; Script = "res://world/region/tests/test_region_left_behind.gd" },
    @{ Name = "test_closed_in_the_valley"; Script = "res://world/region/tests/test_closed_in_the_valley.gd" },
    @{ Name = "test_dg_bodies_b"; Script = "res://world/pois/bodies/dg/tests/test_dg_bodies_b.gd" },
    # ... and those with a floor of their own, entered by keys where the land falls.
    @{ Name = "test_dg_bodies_steep"; Script = "res://world/pois/bodies/dg/tests/test_dg_bodies_steep.gd" },
    # cloud Y: each land's two scenic places stand wherever the land lies, near enough to a road to be met (six real countries, ~2 min).
    @{ Name = "test_wild_scenic_lands"; Script = "res://tests/wild/test_wild_scenic_lands.gd" },
    # The same as a player meets one: REALM_REGION=1 set by the test, by keys to the nearest, its card, a load (about 10 min).
    @{ Name = "test_wild_scenic_reach"; Script = "res://tests/wild/test_wild_scenic_reach.gd" },
    # Cloud Y: each scenic place with a form, come to on foot, in the saddle, by night, from the road, and after a load (REALM_REGION=1; long).
    @{ Name = "test_wild_scenic_stand"; Script = "res://tests/wild/test_wild_scenic_stand.gd" },
    # Cloud Y, days two to four: the threads that call him onward, their data and rules (headless, seconds).
    @{ Name = "test_onward_data"; Script = "res://tests/wild/test_onward_data.gd" },
    @{ Name = "test_onward_start"; Script = "res://tests/wild/test_onward_start.gd" },
    # The same as a player meets them: New Journey by clicks, keys and card buttons, a load in the middle (minutes).
    @{ Name = "test_onward_journey"; Script = "res://tests/wild/test_onward_journey.gd" },
    # Cloud Y part 2: villains cast from the live Chronicle, their rise, fall, grudges and save (unit, about 10 s).
    @{ Name = "test_villain_roll"; Script = "res://tests/wild/test_villain_roll.gd" },
    # Cloud Y part 2: villains from New Journey by player commands (board, lookout, patrol, resistance, fight, save).
    @{ Name = "test_villains_journey"; Script = "res://tests/wild/test_villains_journey.gd" },
    # Cloud Y part 2: how a crime reaches the live villains, every answer, their own quarrels, the save (unit, seconds).
    @{ Name = "test_villain_ears"; Script = "res://tests/wild/test_villain_ears.gd" },
    # Cloud Y part 2: a theft by keys, the messengers it brings, the answers, F5/F9, Continue (New Journey, minutes).
    @{ Name = "test_villains_hear_journey"; Script = "res://tests/wild/test_villains_hear_journey.gd" },
    # Cloud Y (G128): a town's real trouble is opened as the player comes into it: the rules (~10 s).
    @{ Name = "test_place_troubles"; Script = "res://tests/wild/test_place_troubles.gd" },
    # Cloud Y: the towns down the road have their own people, trade and trouble (New Journey by keys, two towns, F5/F9).
    @{ Name = "test_onward_villages"; Script = "res://tests/wild/test_onward_villages.gd" },
    # Cloud MQ: the great lines are sound (8-12 stages, 3+ endings, all reachable), with 10 planted faults (seconds).
    @{ Name = "test_story_fight_fall"; Script = "res://tests/stories/test_story_fight_fall.gd" },
    @{ Name = "test_story_lines"; Script = "res://tests/stories/test_story_lines.gd" },
    @{ Name = "test_story_wishes"; Script = "res://tests/stories/test_story_wishes.gd" },
    @{ Name = "test_story_season"; Script = "res://tests/stories/test_story_season.gd" },
    @{ Name = "test_story_hands"; Script = "res://tests/stories/test_story_hands.gd" },
    # Cloud MQ: every ending of the great lines has a way by choices or is the world's own (seconds; one played by keys with line= end=).
    @{ Name = "test_story_ends_by_keys"; Script = "res://tests/stories/test_story_ends_by_keys.gd" },
    # Cloud MQ: with the country closed the board posts only what can be done; grain goes to the hungry on a real cart: the rules (seconds), then
    # by the board's card, the granary's key, a save on the way, an ambush, the arrival and the word brought back (about 2.5 min).
    @{ Name = "test_grain_carts"; Script = "res://tests/world/test_grain_carts.gd" },
    @{ Name = "test_carters"; Script = "res://tests/world/test_carters.gd" },
    # Cloud MQ, the generated quests (docs/cloud/mq/GENERATED.md): the rules and words (seconds); every way out in the walked valley; the
    # Chronicle's own; two kinds played by keys from New Journey; what he left, told by a townsman.
    @{ Name = "test_plea_book"; Script = "res://tests/pleas/test_plea_book.gd" },
    @{ Name = "test_plea_stories"; Script = "res://tests/pleas/test_plea_stories.gd" },
    @{ Name = "test_pleas_live"; Script = "res://tests/pleas/test_pleas_live.gd" },
    @{ Name = "test_pleas_beside"; Script = "res://tests/pleas/test_pleas_beside.gd" },
    @{ Name = "test_pleas_chronicle"; Script = "res://tests/pleas/test_pleas_chronicle.gd" },
    @{ Name = "test_pleas_play"; Script = "res://tests/pleas/test_pleas_play.gd" },
    @{ Name = "test_pleas_play_2"; Script = "res://tests/pleas/test_pleas_play_2.gd" },
    @{ Name = "test_pleas_left"; Script = "res://tests/pleas/test_pleas_left.gd" },
    @{ Name = "test_wishes_live"; Script = "res://tests/pleas/test_wishes_live.gd" },
    @{ Name = "test_wishes_play"; Script = "res://tests/pleas/test_wishes_play.gd" },
    @{ Name = "test_wish_marks"; Script = "res://tests/pleas/test_wish_marks.gd" },
    # The same, and the town's own work: ten seeds, two presets, no notice without an end, no empty board (about 2 min).
    @{ Name = "test_pleas_board"; Script = "res://tests/pleas/test_pleas_board.gd" },
    @{ Name = "test_pleas_loaded"; Script = "res://tests/pleas/test_pleas_loaded.gd" },
    # Cloud MQ: the residents' ten errands: both ends of each, what comes of them days later, three planted faults (about half a minute).
    @{ Name = "test_errands"; Script = "res://tests/world/test_errands.gd" },
    # Cloud MQ: one record for every task (what, for whom, why, how big, by when), every notice of three worlds (about half a minute).
    @{ Name = "test_task_record"; Script = "res://tests/errands/test_task_record.gd" },
    # Cloud MQ: six days of every notice and every yes, and no aim without a mark or the reason why there is none (about 4 min).
    @{ Name = "test_every_aim_has_a_place"; Script = "res://tests/errands/test_every_aim_has_a_place.gd" },
    @{ Name = "test_errands_wait"; Script = "res://tests/life/test_errands_wait.gd" },
    # Cloud MQ: three different errands reached by keys in three days, one ended, named days later (about 5 min).
    @{ Name = "test_errands_walked"; Script = "res://tests/world/test_errands_walked.gd" },
    # Cloud MQ: what an ended line leaves in the town (words, a thing to see), one strong voice a day, the goal line's due meeting (about 15 s); every mark on open ground, read with E (about 2 min).
    @{ Name = "test_story_town"; Script = "res://tests/stories/test_story_town.gd" },
    @{ Name = "test_story_marks"; Script = "res://tests/stories/test_story_marks.gd" },
    # Cloud MQ: the meeting at the standing stones, twenty metres from the wolves' den: the pack leaves him alone till it is held (planted: it does not; about 3 min).
    @{ Name = "test_story_den"; Script = "res://tests/stories/test_story_den.gd" },
    # Cloud MQ: the matters of the hamlets by the book: seven trades, five seeds, every end, 9 planted faults (about 4 min).
    @{ Name = "test_hamlet_book"; Script = "res://tests/hamlets/test_hamlet_book.gd" },
    # Cloud MQ: a theme's words for the lines (data/themes/<theme>/stories): real keys, valid placeholders, full coverage, no fantasy words, 6 planted faults (seconds).
    @{ Name = "test_story_theme_words"; Script = "res://tests/stories/test_story_theme_words.gd" },
    # Cloud MQ, "the world draws him in": the rules of the town's quarrels (about 5 s), then in the walked valley: overheard, joined, saved, ended, a
    # runner with the outcome; and a week later, the paper for names, the hearing at the hall and the council's vote (about 2 min each).
    @{ Name = "test_town_matters"; Script = "res://tests/matters/test_town_matters.gd" },
    # Cloud MQ: what the town says of itself: news and ties with their names, the errand he left, the season's song (about 1 min each); his deed, named the next day (3 min).
    @{ Name = "test_town_talk_names"; Script = "res://tests/matters/test_town_talk_names.gd" },
    @{ Name = "test_town_remembers"; Script = "res://tests/matters/test_town_remembers.gd" },
    @{ Name = "test_valley_named"; Script = "res://tests/matters/test_valley_named.gd" },
    @{ Name = "test_valley_habits"; Script = "res://tests/matters/test_valley_habits.gd" },
    @{ Name = "test_valley_matters"; Script = "res://tests/matters/test_valley_matters.gd" },
    @{ Name = "test_valley_matters_2"; Script = "res://tests/matters/test_valley_matters_2.gd" },
    @{ Name = "test_valley_matters_3"; Script = "res://tests/matters/test_valley_matters_3.gd" },
    @{ Name = "test_valley_matters_4"; Script = "res://tests/matters/test_valley_matters_4.gd" },
    # Cloud MQ: the story engine on a real Chronicle: casting, one lead at a time, clocks, the world's answers, save (about 15 s).
    # Cloud MQ: a fight in a great story can be fought and won, by blows (about 1 min).
    @{ Name = "test_story_fight"; Script = "res://tests/stories/test_story_fight.gd" },
    @{ Name = "test_story_engine"; Script = "res://tests/stories/test_story_engine.gd" },
    # Cloud MQ: night scenes at night (through a save), the first hour's quiet, asking the innkeeper for work (about 15 s).
    @{ Name = "test_story_hours"; Script = "res://tests/stories/test_story_hours.gd" },
    # Cloud MQ: a great line from New Journey by player commands (the Flagon, the green, the hall, the bridge, the singer, save).
    @{ Name = "test_stories_journey"; Script = "res://tests/stories/test_stories_journey.gd" },
    # Cloud MQ: bots play every branch of the seven lines in three presets, with saves, cast deaths, a year later (about 4 min).
    @{ Name = "test_story_bots"; Script = "res://tests/stories/test_story_bots.gd" },
    # Cloud MQ: "The Crown" keeps its word: the crowned ending seats the named claimant (Chronicle OP_P_SEAT), three presets.
    @{ Name = "test_story_claim"; Script = "res://tests/stories/test_story_claim.gd" },
    # Cloud MQ play: the war line as a player plays it from New Journey (buttons, keys, pins, goal line): enlist, a siege, a change of sides, F5/F9 (minutes).
    @{ Name = "test_story_play_war"; Script = "res://tests/stories/test_story_play_war.gd" },
    # Cloud MQ play: "What You Left Behind" as a first-timer plays it from New Journey beside the guided road, to an ending, F5/F9 (minutes).
    @{ Name = "test_story_play_past"; Script = "res://tests/stories/test_story_play_past.gd" },
    # Cloud MQ: every meeting place of every line can be walked to in the town as it stands (minutes).
    @{ Name = "test_story_anchor_reach"; Script = "res://tests/stories/test_story_anchor_reach.gd" },
    # Cloud MQ play: the other five lines from New Journey by keys and clicks, asked for at the Flagon, autosaves on, to an ending and its echo a week later (each 15 to 25 minutes, about 4 GB).
    @{ Name = "test_story_play_crown"; Script = "res://tests/stories/test_story_play_crown.gd" },
    @{ Name = "test_story_play_below"; Script = "res://tests/stories/test_story_play_below.gd" },
    @{ Name = "test_story_play_faith"; Script = "res://tests/stories/test_story_play_faith.gd" },
    @{ Name = "test_story_play_guilds"; Script = "res://tests/stories/test_story_play_guilds.gd" },
    @{ Name = "test_story_play_wild"; Script = "res://tests/stories/test_story_play_wild.gd" },
    # Cloud MQ play: the second way through each line, to its most different ending, and a week and more lived on after it (each 15 to 30 minutes, 4 GB).
    @{ Name = "test_story_play_past_2"; Script = "res://tests/stories/test_story_play_past_2.gd" },
    @{ Name = "test_story_play_war_2"; Script = "res://tests/stories/test_story_play_war_2.gd" },
    @{ Name = "test_story_play_crown_2"; Script = "res://tests/stories/test_story_play_crown_2.gd" },
    @{ Name = "test_story_play_below_2"; Script = "res://tests/stories/test_story_play_below_2.gd" },
    @{ Name = "test_story_play_faith_2"; Script = "res://tests/stories/test_story_play_faith_2.gd" },
    @{ Name = "test_story_play_guilds_2"; Script = "res://tests/stories/test_story_play_guilds_2.gd" },
    @{ Name = "test_story_play_wild_2"; Script = "res://tests/stories/test_story_play_wild_2.gd" },
    # Cloud U parts 2/3: life beside the road and animals crossing it, pure model (mean, hour, season, war, fair, bounds; seconds).
    @{ Name = "test_wayside_model"; Script = "res://tests/wayside/test_wayside_model.gd" },
    @{ Name = "test_wayside_things"; Script = "res://tests/wayside/test_wayside_things.gd" },
    # Cloud U parts 2/3: from New Journey, walk every road, ask, rest, a hanging, war, animals crossing and fleeing, save (about 3 min).
    @{ Name = "test_wayside_journey"; Script = "res://tests/wayside/test_wayside_journey.gd" },
    # Cloud U parts 4/5: the teller table, rumour regulation and decay, the map's fog, danger, filters and save (pure, seconds).
    @{ Name = "test_rumours_model"; Script = "res://tests/rumours/test_rumours_model.gd" },
    @{ Name = "test_map_country"; Script = "res://tests/ui/test_map_country.gd" },
    @{ Name = "test_map_quarters"; Script = "res://tests/ui/test_map_quarters.gd" },
    @{ Name = "test_map_place_signs"; Script = "res://tests/ui/test_place_signs.gd" },
    @{ Name = "test_map_old_save"; Script = "res://tests/ui/test_map_old_save.gd" },
    @{ Name = "test_pages_ahead"; Script = "res://tests/ui/test_pages_ahead.gd" },
    @{ Name = "test_doll_rests"; Script = "res://tests/ui/test_doll_rests.gd" },
    @{ Name = "test_unseen_rest"; Script = "res://tests/life/test_unseen_rest.gd" },
    @{ Name = "test_pages_new_day"; Script = "res://tests/ui/test_pages_new_day.gd" },
    # Playtest 3 non-art engineering repairs & audits (A1/A3/A4/A5/A8/A9/A10/B1/C5/D1-D4/E/F2).
    @{ Name = "test_playtest3_wave1"; Script = "res://tests/playtest3/test_playtest3_wave1.gd" },
    @{ Name = "test_playtest3_wave2"; Script = "res://tests/playtest3/test_playtest3_wave2.gd" },
    @{ Name = "test_wind_mercy_lock"; Script = "res://tests/playtest3/test_wind_mercy_lock.gd" },
    @{ Name = "test_blood"; Script = "res://tests/playtest3/test_blood.gd" },
    @{ Name = "test_bow_draw"; Script = "res://tests/playtest3/test_bow_draw.gd" },
    @{ Name = "test_bow_in_play"; Script = "res://scenes/valley/tests/test_bow_in_play.gd" },
    @{ Name = "test_fight_by_keys"; Script = "res://tests/playtest3/test_fight_by_keys.gd" },
    @{ Name = "test_voice_conductor"; Script = "res://tests/playtest3/test_voice_conductor.gd" },
    @{ Name = "test_tpose_detector"; Script = "res://tests/playtest3/test_tpose_detector.gd" },
    @{ Name = "test_inn_collision_audit"; Script = "res://tests/playtest3/test_inn_collision_audit.gd" },
    @{ Name = "test_audit11_fixes"; Script = "res://tests/playtest3/test_audit11_fixes.gd" },
    @{ Name = "test_playtest3_owner_route"; Script = "res://tests/playtest3/test_playtest3_owner_route.gd" },
    @{ Name = "test_people_rules_r29"; Script = "res://tests/playtest3/test_people_rules_r29.gd" },
    @{ Name = "test_struck_people"; Script = "res://tests/playtest3/test_struck_people.gd" },
    @{ Name = "test_flagon_own_hall"; Script = "res://tests/playtest3/test_flagon_own_hall.gd" },
    @{ Name = "test_night_in_the_hall"; Script = "res://tests/playtest3/test_night_in_the_hall.gd" },
    @{ Name = "test_mornings_upstairs"; Script = "res://tests/playtest3/test_mornings_upstairs.gd" },
    @{ Name = "test_first_evening_hall"; Script = "res://tests/playtest3/test_first_evening_hall.gd" },
    @{ Name = "test_n_own_bar"; Script = "res://tests/townlife/test_n_own_bar.gd" },
    @{ Name = "test_rooms_audit"; Script = "res://tests/world/test_rooms_audit.gd" },
    @{ Name = "test_rooms_kinds_1"; Script = "res://tests/world/test_rooms_kinds_1.gd" },
    @{ Name = "test_rooms_kinds_2"; Script = "res://tests/world/test_rooms_kinds_2.gd" },
    @{ Name = "test_rooms_kinds_3"; Script = "res://tests/world/test_rooms_kinds_3.gd" },
    @{ Name = "test_rooms_kinds_4"; Script = "res://tests/world/test_rooms_kinds_4.gd" },
    @{ Name = "test_flagon_look"; Script = "res://tests/world/test_flagon_look.gd" },
    @{ Name = "test_flagon_upper"; Script = "res://tests/world/test_flagon_upper.gd" },
    @{ Name = "test_round_walls"; Script = "res://tests/world/test_round_walls.gd" },
    @{ Name = "test_town_dead"; Script = "res://tests/playtest3/test_town_dead.gd" },
    @{ Name = "test_land_dead"; Script = "res://world/killing/tests/test_land_dead.gd" },
    @{ Name = "test_land_killed"; Script = "res://world/killing/tests/test_land_killed.gd" },
    @{ Name = "test_land_horn"; Script = "res://world/killing/tests/test_land_horn.gd" },
    @{ Name = "test_beast_alarm"; Script = "res://world/killing/tests/test_beast_alarm.gd" },
    @{ Name = "test_land_traces"; Script = "res://world/killing/tests/test_land_traces.gd" },
    @{ Name = "test_land_kin"; Script = "res://world/killing/tests/test_land_kin.gd" },
    @{ Name = "test_land_inn"; Script = "res://world/killing/tests/test_land_inn.gd" },
    # Cloud U: the people of the road: the book, the journey by blows (about 5 min), and near a town of the open country (about 6 min).
    @{ Name = "test_road_dead"; Script = "res://world/killing/tests/test_road_dead.gd" },
    @{ Name = "test_road_killed"; Script = "res://world/killing/tests/test_road_killed.gd" },
    @{ Name = "test_road_killed_country"; Script = "res://world/killing/tests/test_road_killed_country.gd" },
    @{ Name = "test_road_killed_valley"; Script = "res://world/killing/tests/test_road_killed_valley.gd" },
    @{ Name = "test_road_killed_wayside"; Script = "res://world/killing/tests/test_road_killed_wayside.gd" },
    @{ Name = "test_killing_in_the_hall"; Script = "res://tests/playtest3/test_killing_in_the_hall.gd" },
    @{ Name = "test_taken_by_the_watch"; Script = "res://tests/playtest3/test_taken_by_the_watch.gd" },
    @{ Name = "test_magic_on_the_fallen"; Script = "res://tests/playtest3/test_magic_on_the_fallen.gd" },
    @{ Name = "test_dead_in_quests"; Script = "res://tests/playtest3/test_dead_in_quests.gd" },
    @{ Name = "test_dead_teachers"; Script = "res://tests/playtest3/test_dead_teachers.gd" },
    @{ Name = "test_first_evening_keys"; Script = "res://tests/playtest3/test_first_evening_keys.gd" },
    @{ Name = "test_talk_named"; Script = "res://tests/people_p4/test_talk_named.gd" },
    @{ Name = "test_look_choices"; Script = "res://tests/people_p4/test_look_choices.gd" },
    @{ Name = "test_talk_scenes"; Script = "res://tests/people_p4/test_talk_scenes.gd" },
    @{ Name = "test_reach_evening"; Script = "res://tests/z/test_reach_evening.gd" },
    @{ Name = "test_talk_face"; Script = "res://tests/people_p4/test_talk_face.gd" },
    @{ Name = "test_talk_stays"; Script = "res://tests/people_p4/test_talk_stays.gd" },
    @{ Name = "test_talk_stakes"; Script = "res://tests/people_p4/test_talk_stakes.gd" },
    @{ Name = "test_talk_menu"; Script = "res://tests/people_p4/test_talk_menu.gd" },
    @{ Name = "test_talk_look"; Script = "res://tests/people_p4/test_talk_look.gd" },
    @{ Name = "test_first_page"; Script = "res://tests/perf/test_first_page.gd" },
    @{ Name = "test_hurt_on_the_way"; Script = "res://tests/prod_quest/test_hurt_on_the_way.gd" },
    @{ Name = "test_counter_deal"; Script = "res://items/tests/test_counter_deal.gd" },
    @{ Name = "test_talk_after_a_farewell"; Script = "res://tests/ui/test_talk_after_a_farewell.gd" },
    @{ Name = "test_save_over_a_card"; Script = "res://tests/saves/test_save_over_a_card.gd" },
    @{ Name = "test_trade_and_talk_small"; Script = "res://tests/ui/test_trade_and_talk_small.gd" },
    @{ Name = "test_weather_turns"; Script = "res://tests/perf/test_weather_turns.gd" },
    @{ Name = "test_wall_step"; Script = "res://tests/perf/test_wall_step.gd" },
    @{ Name = "test_roll_cloak"; Script = "res://actors/player/tests/test_roll_cloak.gd" },
    @{ Name = "test_roll_held"; Script = "res://actors/player/tests/test_roll_held.gd" },
    @{ Name = "test_ride_smooth"; Script = "res://mounts/tests/test_ride_smooth.gd" },
    @{ Name = "test_ride_smooth_144"; Script = "res://mounts/tests/test_ride_smooth_144.gd" },
    @{ Name = "test_first_half"; Script = "res://tests/gauges/test_first_half.gd" },
    @{ Name = "test_evening_by_mouse"; Script = "res://tests/playtest3/test_evening_by_mouse.gd" },
    @{ Name = "test_to_the_crag"; Script = "res://tests/playtest3/test_to_the_crag.gd" },
    @{ Name = "test_own_life_beggar"; Script = "res://tests/prod_quest/test_own_life_beggar.gd" },
    @{ Name = "test_own_life_unasked"; Script = "res://tests/prod_quest/test_own_life_unasked.gd" },
    @{ Name = "test_story_scene"; Script = "res://tests/prod_quest/test_story_scene.gd" },
    @{ Name = "test_first_looks"; Script = "res://tests/perf/test_first_looks.gd" },
    @{ Name = "test_deed_frame"; Script = "res://tests/world/test_deed_frame.gd" },
    # A9: opens and shuts every page by keys, pad and mouse, rests, yields, sits, and walks after each (the inn, the valley).
    @{ Name = "test_keys_come_back"; Script = "res://tests/ui/test_keys_come_back.gd" },
    @{ Name = "test_keys_come_back_b"; Script = "res://tests/ui/test_keys_come_back_b.gd" },
    @{ Name = "test_keys_come_back_pairs_1"; Script = "res://tests/ui/test_keys_come_back_pairs_1.gd" },
    @{ Name = "test_keys_come_back_pairs_2"; Script = "res://tests/ui/test_keys_come_back_pairs_2.gd" },
    @{ Name = "test_keys_come_back_pairs_3"; Script = "res://tests/ui/test_keys_come_back_pairs_3.gd" },
    @{ Name = "test_keys_come_back_pairs_4"; Script = "res://tests/ui/test_keys_come_back_pairs_4.gd" },
    @{ Name = "test_keys_come_back_pairs_5"; Script = "res://tests/ui/test_keys_come_back_pairs_5.gd" },
    @{ Name = "test_keys_come_back_ways"; Script = "res://tests/ui/test_keys_come_back_ways.gd" },
    @{ Name = "test_keys_come_back_over_1"; Script = "res://tests/ui/test_keys_come_back_over_1.gd" },
    @{ Name = "test_keys_come_back_over_2"; Script = "res://tests/ui/test_keys_come_back_over_2.gd" },
    @{ Name = "test_keys_come_back_valley"; Script = "res://tests/ui/test_keys_come_back_valley.gd" },
    @{ Name = "test_keys_come_back_valley_pairs"; Script = "res://tests/ui/test_keys_come_back_valley_pairs.gd" },
    @{ Name = "test_keys_come_back_valley_rest"; Script = "res://tests/ui/test_keys_come_back_valley_rest.gd" },
    # The search: 2,000 steps through the pages at random, from four fixed seeds, two of them at slow frames.
    @{ Name = "test_keys_random_walk"; Script = "res://tests/ui/test_keys_random_walk.gd" },
    @{ Name = "test_keys_random_walk_2"; Script = "res://tests/ui/test_keys_random_walk_2.gd" },
    @{ Name = "test_keys_random_walk_3"; Script = "res://tests/ui/test_keys_random_walk_3.gd" },
    @{ Name = "test_keys_random_walk_4"; Script = "res://tests/ui/test_keys_random_walk_4.gd" },
    # A9's cause (the pack and the hero's own source count for one slot), the owner of the keys and its watch, quick clicks.
    @{ Name = "test_keys_after_the_pack"; Script = "res://tests/ui/test_keys_after_the_pack.gd" },
    @{ Name = "test_keys_owner"; Script = "res://tests/ui/test_keys_owner.gd" },
    @{ Name = "test_keys_owner_valley"; Script = "res://tests/ui/test_keys_owner_valley.gd" },
    @{ Name = "test_one_counter_per_slot"; Script = "res://tests/ui/test_one_counter_per_slot.gd" },
    @{ Name = "test_quick_taps"; Script = "res://tests/ui/test_quick_taps.gd" },
    @{ Name = "test_keys_photo"; Script = "res://tests/ui/test_keys_photo.gd" },
    @{ Name = "test_keys_photo_valley"; Script = "res://tests/ui/test_keys_photo_valley.gd" },
    @{ Name = "test_settled_line"; Script = "res://tests/ui/test_settled_line.gd" },
    @{ Name = "test_settled_line_valley"; Script = "res://tests/ui/test_settled_line_valley.gd" },
    @{ Name = "test_place_book"; Script = "res://tests/ui/test_place_book.gd" },
    @{ Name = "test_map_wide"; Script = "res://tests/rumours/test_map_wide.gd" },
    # Cloud U parts 4/5: from New Journey, Marta's rumour, walking there resolves it, a signpost, a bought map, save/load (about 3 min).
    @{ Name = "test_rumours_journey"; Script = "res://tests/rumours/test_rumours_journey.gd" },
    @{ Name = "test_rumours_land"; Script = "res://tests/rumours/test_rumours_land.gd" },
    @{ Name = "test_plot_elsewhere"; Script = "res://tests/plot/test_plot_elsewhere.gd" },
    # Cloud U: the valley's map on a market stall's card: one price, the same knowledge, once a slot (about 4 min).
    @{ Name = "test_map_stall"; Script = "res://tests/rumours/test_map_stall.gd" },
    # Cloud MQ G025: who writes the F11 book; two writers of two sides agree on every fact, planted lies caught (three Chronicles, about 3 min).
    @{ Name = "test_chroniclers"; Script = "res://tests/chroniclers/test_chroniclers.gd" },
    # Cloud MQ G025: from New Journey by keys: F11, ask why, the other side's book from a market stall, both read, F5/F9 (about 4 min).
    @{ Name = "test_chroniclers_play"; Script = "res://tests/chroniclers/test_chroniclers_play.gd" },
    # Cloud U: the drawn map as a model: blank unseen land, roads by class and word, a shape a state, toggles, planted faults (pure, seconds).
    @{ Name = "test_known_land"; Script = "res://tests/rumours/test_known_land.gd" },
    # Cloud U: from New Journey, the map key: hearsay pinned in doubt, walked to, settled on the sheet; toggles by mouse, keys and pad; own marks; save/load (about 4 min).
    # test_known_land_journey waits: it plays cloud U's map sheet, which is not bound while the interface lane's chart is the one map (OWNERS.md).
    # Cloud Z: the lanes fit together in Belorgard: use points, door and waystone steps, the square, one owner of the interact key (about 6 min).
    @{ Name = "test_z_belorgard_fit"; Script = "res://tests/z/test_z_belorgard_fit.gd" },
    # Cloud Z (QA audit 1 item 3): E does what the HUD's words say and nothing where it shows none, from New Journey by the buttons and the E key (about 2 min).
    @{ Name = "test_z_e_rule"; Script = "res://tests/z/test_z_e_rule.gd" },
    # Cloud Z first hour (QA audit 1 item 7): a first-timer's first 60 minutes by keys, E only under a prompt: at most 4 notices and 8 new names in any ten minutes, a goal line always on screen (about 2 min).
    @{ Name = "test_z_first_hour"; Script = "res://tests/z/test_z_first_hour.gd" },
    # Cloud Z, V198: of the companions, strays, story and barrel on the way to the Flagon one comes up before Marta's welcome, after a load too (2 min).
    # Cloud Z, V189: first person, chosen by the key, is kept by a quick load and by quit and start (1 min).
    @{ Name = "test_z_view_kept"; Script = "res://tests/z/test_z_view_kept.gd" },
    # Cloud Z, LOOK_1: the card a journey opens with names its hour in every preset; window panes burn from dusk only (seconds).
    @{ Name = "test_z_opening_hour"; Script = "res://tests/z/test_z_opening_hour.gd" },
    # The owner's playtest of 23 December: the followed quest is always on the compass; whoever stands about stands at ease, arms put away.
    @{ Name = "test_compass_goal"; Script = "res://tests/ui/test_compass_goal.gd" },
    @{ Name = "test_free_goal"; Script = "res://tests/z/test_free_goal.gd" },
    @{ Name = "test_goal_plate"; Script = "res://ui/tests/test_goal_plate.gd" },
    @{ Name = "test_no_template_words"; Script = "res://tests/ui/test_no_template_words.gd" },
    @{ Name = "test_quest_where"; Script = "res://tests/ui/test_quest_where.gd" },
    @{ Name = "test_map_truth"; Script = "res://tests/ui/test_map_truth.gd" },
    @{ Name = "test_at_ease"; Script = "res://rig/tests/test_at_ease.gd" },
    # Cloud Z, AUDIT_6 no. 5: "A Land at War" names its war: the goal, a notice, and people of the town in their talk (4 min).
    @{ Name = "test_war_is_named"; Script = "res://tests/war/test_war_is_named.gd" },
    # Cloud Z, AUDIT_6 no. 6: his old teacher in the valley is his old teacher in the Flagon (1 min).
    @{ Name = "test_z_one_teacher"; Script = "res://tests/z/test_z_one_teacher.gd" },
    @{ Name = "test_z_stations_kept"; Script = "res://tests/z/test_z_stations_kept.gd" },
    # The guided first day by the clock: the kept stall, rooms from dusk, no side button in a lesson, the straw men (1 min); QA's own row for the stall.
    @{ Name = "test_first_morning"; Script = "res://tests/ui/test_first_morning.gd" },
    @{ Name = "test_card_keeps_keys"; Script = "res://tests/ui/test_card_keeps_keys.gd" },
    @{ Name = "test_q6_morning_errand"; Script = "res://tests/qa/pt6/test_q6_morning_errand.gd" },
    @{ Name = "test_q6_lent_arms"; Script = "res://tests/qa/pt6/test_q6_lent_arms.gd" },
    # The main thread alone runs above other programs; the process and its loading workers do not (seconds, Windows only).
    @{ Name = "test_main_thread_priority"; Script = "res://tests/prod_perf/test_main_thread_priority.gd" },
    @{ Name = "test_z_one_on_the_way"; Script = "res://tests/z/test_z_one_on_the_way.gd" },
    # Cloud Z, QA audit 2: no trip while the country is off, the first evening, one shrine, the words at every frame.
    @{ Name = "test_z_audit2"; Script = "res://tests/z/test_z_audit2.gd" },
    @{ Name = "test_z_leftovers"; Script = "res://tests/z/test_z_leftovers.gd" },
    # Cloud Z, QA audit 4: the stations use the one purse, a night watch takes the night, their words are plain (about 3 min).
    @{ Name = "test_z_stations_purse"; Script = "res://tests/z/test_z_stations_purse.gd" },
    @{ Name = "test_world_furnished_inn"; Script = "res://tests/slice_ws2/test_world_furnished_inn.gd" },
    # Vertical slice WS3: talk in the valley and the hamlet (ValleyTalk / HamletTalk on the S09 DialoguePanel):
    # quirk tics tell residents apart, Marta's tie line first, a giver's hook into the journal, a second-hand deed
    # line with its source, the hamlet's own people; E with nothing in reach does nothing; the S09 measures.
    @{ Name = "test_ws3_talk"; Script = "res://tests/slice_ws3/test_ws3_talk.gd" },
    # Cloud U: asked for news, nobody says more than the page holds, and whom a question names has been named to him first (~2 min).
    @{ Name = "test_news_asked_for"; Script = "res://tests/rumours/test_news_asked_for.gd" },
    @{ Name = "test_ws3_dialogue_s09"; Script = "res://tests/slice_ws3/test_ws3_dialogue_s09.gd" },
    @{ Name = "test_ws3_bribe_kept"; Script = "res://tests/slice_ws3/test_ws3_bribe_kept.gd" },
    # Cloud MQ: a fine paid, or a quiet going, in the talk panel counts as on the card (about 1.5 min).
    @{ Name = "test_ws3_arrest_in_talk"; Script = "res://tests/slice_ws3/test_ws3_arrest_in_talk.gd" },
    @{ Name = "test_ws3_valley_talk_live"; Script = "res://tests/slice_ws3/test_ws3_valley_talk_live.gd" },
    @{ Name = "test_ws3_hamlet_talk_live"; Script = "res://tests/slice_ws3/test_ws3_hamlet_talk_live.gd" },
    # prod-quest: the orientation questline "The Road In" (docs/slice/prod-quest/README.md): the line's rules, journal,
    # pins, rewards, flavour, skip, save byte-exact and determinism; then played through from New Journey to the barrow
    # mouth by real game events (door, rest, market, board, Aldric's spar, straw men, the crag, the stable), and a skip.
    @{ Name = "test_orientation_line"; Script = "res://quests/tests/test_orientation_line.gd" },
    @{ Name = "test_orientation_save_and_multislot"; Script = "res://quests/tests/test_orientation_save_and_multislot.gd" },
    @{ Name = "test_orientation_never_sticks"; Script = "res://quests/tests/test_orientation_never_sticks.gd" },
    @{ Name = "test_flagon_night_counts"; Script = "res://tests/prod_quest/test_flagon_night_counts.gd" },
    @{ Name = "test_orientation_card_moves_on"; Script = "res://tests/prod_quest/test_orientation_card_moves_on.gd" },
    @{ Name = "test_leaving_asks"; Script = "res://tests/ui/test_leaving_asks.gd" },
    @{ Name = "test_onboarding_card_height"; Script = "res://ui/tests/test_onboarding_card_height.gd" },
    @{ Name = "test_martas_room"; Script = "res://tests/prod_quest/test_martas_room.gd" },
    @{ Name = "test_health_and_minute"; Script = "res://tests/saves/test_health_and_minute.gd" },
    @{ Name = "test_one_truth"; Script = "res://tests/prod_quest/test_one_truth.gd" },
    @{ Name = "test_orientation_live"; Script = "res://tests/prod_quest/test_orientation_live.gd" },
    @{ Name = "test_wagon_and_boy"; Script = "res://tests/prod_quest/test_wagon_and_boy.gd" },
    @{ Name = "test_own_past"; Script = "res://tests/prod_quest/test_own_past.gd" },
    @{ Name = "test_stalls_open"; Script = "res://tests/prod_quest/test_stalls_open.gd" },
    @{ Name = "test_room_upstairs"; Script = "res://tests/prod_quest/test_room_upstairs.gd" },
    # talk-face: a resident being talked to stops, turns to face that slot's player, holds, and walks on afterwards
    # (ValleyResidents.external_hold in the valley, HamletNpcActor.external_hold in the hamlet), per player slot.
    @{ Name = "test_talk_face_valley"; Script = "res://tests/talk_face/test_talk_face_valley.gd" },
    @{ Name = "test_talk_face_hamlet"; Script = "res://tests/talk_face/test_talk_face_hamlet.gd" },
    # WS9: the prop baker, and the headless draw-call census (a proxy) of each scene; the hamlet one loads the whole
    # hamlet (a few minutes and ~3.8 GB on a shared Linux box). The windowed perf_budget stays the gate.
    @{ Name = "test_ws9_prop_baker"; Script = "res://tests/ws9/test_ws9_prop_baker.gd" },
    @{ Name = "test_ws9_census_dungeon"; Script = "res://tests/ws9/test_ws9_census_dungeon.gd" },
    @{ Name = "test_ws9_census_inn"; Script = "res://tests/ws9/test_ws9_census_inn.gd" },
    @{ Name = "test_ws9_census_valley"; Script = "res://tests/ws9/test_ws9_census_valley.gd" },
    @{ Name = "test_ws9_census_hamlet"; Script = "res://tests/ws9/test_ws9_census_hamlet.gd" },
    # polish-r4: the five waystones on grounded standing stones in the default game (one draw call each), each
    # answering interact from its stone (notice, card, codex); the old kiosk spots answer nothing.
    @{ Name = "test_waystone_stones"; Script = "res://scenes/valley/tests/test_waystone_stones.gd" },
    # Cloud W craft: forging, cooking and alchemy at the town's forge, yard kitchen and wise-woman's bench from New
    # Journey (simple / standard / deep, materials from the purse's goods, the item in the ledger, saved, bounded sales).
    @{ Name = "test_w_craft_live"; Script = "res://scenes/valley/tests/test_w_craft_live.gd" },
    # Cloud W: the forge game at the anvil by the player's keys, and a piece ordered from the smith, from New Journey.
    @{ Name = "test_w_forge_game_live"; Script = "res://tests/w_travel/test_w_forge_game_live.gd" },
    @{ Name = "test_w_smith_order_live"; Script = "res://tests/w_travel/test_w_smith_order_live.gd" },
    # Cloud W: weaving and pottery at the town's loom and wheel from New Journey, and what an hour at them is worth.
    @{ Name = "test_w_crafts_two_live"; Script = "res://tests/w_travel/test_w_crafts_two_live.gd" },
    @{ Name = "test_w_crafts_two_pays"; Script = "res://tests/w_travel/test_w_crafts_two_pays.gd" },
    # Cloud W: a cooked dish acts, keeps and goes off at every needs setting; worn gear mended at the forge, by hand or by the smith.
    @{ Name = "test_w_table_live"; Script = "res://tests/w_travel/test_w_table_live.gd" },
    @{ Name = "test_w_mend_live"; Script = "res://tests/w_travel/test_w_mend_live.gd" },
    @{ Name = "test_w_ledger_goods"; Script = "res://tests/w_ledger/test_w_ledger_goods.gd" },
    @{ Name = "test_w_item_caps"; Script = "res://tests/w_ledger/test_w_item_caps.gd" },
    @{ Name = "test_w_place_trade"; Script = "res://tests/w_travel/test_w_place_trade.gd" },
    @{ Name = "test_w_place_trade_live"; Script = "res://tests/w_travel/test_w_place_trade_live.gd" },
    # Audit 1 round 2 (cloud W): the forge's honest worth, its hours and its day bound, played from New Journey.
    @{ Name = "test_w_fix_forge_live"; Script = "res://tests/w_travel/test_w_fix_forge_live.gd" },
    # Cloud W ledger: the craft lane's gathered herbs and mushrooms are ItemLedger goods (glade + forage -> ledger, bench takes them, F5/F9, old-save migration).
    @{ Name = "test_w_ledger_herbs"; Script = "res://tests/w_ledger/test_w_ledger_herbs.gd" },
    # polish-r4 (+ cloud W craft's kitchen and bench: 16): the grounded props are solid (one voxel-bounds box each; the player stops at a stone; every
    # mechanic still opens from 1.5 m beyond its use point).
    @{ Name = "test_prop_collision"; Script = "res://scenes/valley/tests/test_prop_collision.gd" },
    @{ Name = "test_prop_solids"; Script = "res://tests/motion/test_prop_solids.gd" },
    @{ Name = "test_walk_round_live"; Script = "res://tests/motion/test_walk_round_live.gd" },
    # Lane ws7b (inn purse): one journey purse and satchel through the Flagon's door (ale, peddler kit, theft, a save
    # inside, back out on all six readings; F7 keeps the standalone purse), the background's starting coin and kit,
    # and the inn's deeds reaching Belorgard's people.
    @{ Name = "test_inn_purse"; Script = "res://tests/inn_purse/test_inn_purse.gd" },
    @{ Name = "test_inn_town"; Script = "res://tests/pr/test_inn_town.gd" },
    # WS9b: shadow soups, sway twins, per-light caster sets, one-draw rats, the flame field, held-material bakes.
    @{ Name = "test_ws9b_casters"; Script = "res://tests/ws9/test_ws9b_casters.gd" },
    # Lane scenes: the hamlet's resident tiers (only the nearest run the full physics tick; counts and ratios, ~1 min).
    @{ Name = "test_hamlet_resident_lod"; Script = "res://scenes/hamlet/tests/test_hamlet_resident_lod.gd" },
    @{ Name = "test_hamlet_people_names"; Script = "res://people/tests/test_hamlet_people_names.gd" },
    @{ Name = "test_ambitions"; Script = "res://people/tests/test_ambitions.gd" },
    # Lane scenes: the Sunken Vault puts the player's created hero (body, weapon, controller) on its floor.
    @{ Name = "test_vault_hero"; Script = "res://scenes/dungeon/tests/test_vault_hero.gd" },
    @{ Name = "test_vault_fight"; Script = "res://scenes/dungeon/tests/test_vault_fight.gd" },
    @{ Name = "test_vault_lodgers"; Script = "res://scenes/dungeon/tests/test_vault_lodgers.gd" },
    @{ Name = "test_vault_fire"; Script = "res://scenes/dungeon/tests/test_vault_fire.gd" },
    # Cloud DB P43: the crypt's ice wight freezes real water, its storm eel charges it, each can be turned on the other;
    # planted: a breath without cold, a charge on dry stone.
    @{ Name = "test_vault_cold"; Script = "res://scenes/dungeon/tests/test_vault_cold.gd" },
    # The same two met by keys: from where the Vault sets him down, through the crack, down to them, the wight's breath turned
    # on the eel, and out again without a jump; plant=crack: the crack and the stair as the volume has them.
    @{ Name = "test_vault_crypt_walk"; Script = "res://scenes/dungeon/tests/test_vault_crypt_walk.gd" },
    @{ Name = "test_vault_journey"; Script = "res://scenes/dungeon/tests/test_vault_journey.gd" },
    @{ Name = "test_vault_way_up"; Script = "res://scenes/dungeon/tests/test_vault_way_up.gd" },
    # b-review regressions (docs/slice/b-review/README.md).
    @{ Name = "test_drop_words"; Script = "res://scenes/valley/tests/test_drop_words.gd" },
    @{ Name = "test_review_loot_rebuild"; Script = "res://scenes/valley/tests/test_review_loot_rebuild.gd" },
    @{ Name = "test_review_spell_refusal_text"; Script = "res://scenes/valley/tests/test_review_spell_refusal_text.gd" },
    @{ Name = "test_review_props_travel"; Script = "res://scenes/valley/tests/test_review_props_travel.gd" },
    @{ Name = "test_review_spells_rebuild"; Script = "res://scenes/valley/tests/test_review_spells_rebuild.gd" },
    @{ Name = "test_review_loot_provenance_text"; Script = "res://crafting/tests/test_review_loot_provenance_text.gd" },
    @{ Name = "test_review_empty_state_refresh"; Script = "res://ui/tests/test_review_empty_state_refresh.gd" },
    # Lane c-region (B1): the region plan for the 2 x 2 km valley: format, validator, the untouched basin, golden
    # digests (Linux-measured), every honoured knob, real Chronicle settlements (docs/slice/region/README.md).
    @{ Name = "test_region_plan"; Script = "res://world/region/tests/test_region_plan.gd" },
    @{ Name = "test_arrival_view"; Script = "res://world/region/tests/test_arrival_view.gd" },
    @{ Name = "test_quit_while_loading"; Script = "res://world/region/tests/test_quit_while_loading.gd" },
    # Nobody stops before a house that is not there: three countries' roads and streets, with no builder and with a slow one.
    @{ Name = "test_no_unseen_wall"; Script = "res://world/region/tests/test_no_unseen_wall.gd" },
    # Out of the home land on foot, 18 ways a side on two grounds, in four parts (about 5 minutes each).
    @{ Name = "test_border_walk_1"; Script = "res://world/region/tests/test_border_walk_1.gd" },
    @{ Name = "test_border_walk_2"; Script = "res://world/region/tests/test_border_walk_2.gd" },
    @{ Name = "test_border_walk_3"; Script = "res://world/region/tests/test_border_walk_3.gd" },
    @{ Name = "test_border_walk_4"; Script = "res://world/region/tests/test_border_walk_4.gd" },
    @{ Name = "test_hub_bridge_ridden"; Script = "res://world/region/tests/test_hub_bridge_ridden.gd" },
    # Chronicle read-only POI/dungeon site & positioned event views (RECORDS.md §4; unblocks Cloud K & L).
    @{ Name = "test_chronicle_sites_and_poi_events"; Script = "res://tests/world/test_chronicle_sites_and_poi_events.gd" },
    # Cloud M treasury/collectors, caravan road hazards & realm watch + Cloud D draw-call census.
    @{ Name = "test_m_collectors_live"; Script = "res://tests/world/test_m_collectors_live.gd" },
    @{ Name = "test_m_caravan_road"; Script = "res://tests/world/test_m_caravan_road.gd" },
    @{ Name = "test_m_realm_watch"; Script = "res://tests/world/test_m_realm_watch.gd" },
    @{ Name = "test_draw_call_count"; Script = "res://tools/perf/tests/test_draw_call_count.gd" },
    # Phase B pure non-graphical backends (G-40 telemetry, G-44 hardship imprint, G-45 election campaigns) + 2-slot soak.
    @{ Name = "test_hardship_imprint"; Script = "res://people/tests/test_hardship_imprint.gd" },
    @{ Name = "test_balance_telemetry"; Script = "res://core/tests/test_balance_telemetry.gd" },
    @{ Name = "test_two_slot_valley_soak"; Script = "res://tests/multiplayer/test_two_slot_valley_soak.gd" },
    @{ Name = "test_four_slot_lockstep_soak"; Script = "res://tests/multiplayer/test_four_slot_lockstep_soak.gd" },
    # G-41 automated headless gameplay QA & random-moment Format-3 save-fuzz bot.
    @{ Name = "test_qa_first_hour_and_save_fuzz_bot"; Script = "res://tests/qa/test_qa_first_hour_and_save_fuzz_bot.gd" },
    # G-36 100-year save-at-scale budget, bit-flip CRC corruption recovery, ironman lock & legacy Format-2 migration.
    @{ Name = "test_save_scale_recovery_and_migration"; Script = "res://tests/saves/test_save_scale_recovery_and_migration.gd" },
    # B9 (cloud T): every released save format (proto-0.1 .. playtest-2026-12-18) refused with a reason or loaded and played on.
    @{ Name = "test_save_released_formats"; Script = "res://tests/saves/test_save_released_formats.gd" },
    # B9 (cloud T): no string-table key leaks to the player in a live 2-slot session, both themes, ids built at run time.
    @{ Name = "test_l10n_runtime_leak_audit"; Script = "res://tests/l10n/test_l10n_runtime_leak_audit.gd" },
    @{ Name = "test_l10n_pseudo_screens"; Script = "res://tests/l10n/test_l10n_pseudo_screens.gd" },
    # Track 2 / Track 5 pure-backend headless coverage (start.place, SiteDungeonSave+Roster, G-35 l10n packs, M12 132-structure planner, M13 SDK scaffold).
    @{ Name = "test_settlement_start"; Script = "res://world/settlement/tests/test_settlement_start.gd" },
    @{ Name = "test_settlement_people"; Script = "res://world/settlement/tests/test_settlement_people.gd" },
    @{ Name = "test_crowd_leaves"; Script = "res://world/settlement/tests/test_crowd_leaves.gd" },
    @{ Name = "test_settlement_doors"; Script = "res://world/settlement/tests/test_settlement_doors.gd" },
    @{ Name = "test_town_duties"; Script = "res://world/settlement/tests/test_town_duties.gd" },
    @{ Name = "test_post_rail"; Script = "res://world/grammar/tests/test_post_rail.gd" },
    @{ Name = "test_quarter_edge"; Script = "res://world/settlement/dress/tests/test_quarter_edge.gd" },
    @{ Name = "test_quarter_edge_places"; Script = "res://world/settlement/dress/tests/test_quarter_edge_places.gd" },
    # Cloud CT (the owner, 25 December): no two peoples and no two villages with one list of public houses, a bank in its own house, no arena in a home.
    @{ Name = "test_place_works"; Script = "res://world/settlement/tests/test_place_works.gd" },
    @{ Name = "test_journey_countries"; Script = "res://world/settlement/tests/test_journey_countries.gd" },
    @{ Name = "test_small_village"; Script = "res://world/settlement/tests/test_small_village.gd" },
    @{ Name = "test_settlement_voice"; Script = "res://world/settlement/tests/test_settlement_voice.gd" },
    @{ Name = "test_settlement_actors"; Script = "res://world/settlement/tests/test_settlement_actors.gd" },
    @{ Name = "test_street_net"; Script = "res://world/settlement/tests/test_street_net.gd" },
    @{ Name = "test_quarters"; Script = "res://world/settlement/tests/test_quarters.gd" },
    @{ Name = "test_village_ground"; Script = "res://world/settlement/tests/test_village_ground.gd" },
    @{ Name = "test_kept_ground_newer"; Script = "res://tests/saves/test_kept_ground_newer.gd" },
    @{ Name = "test_old_fences"; Script = "res://tests/saves/test_old_fences.gd" },
    @{ Name = "test_snow_cover"; Script = "res://world/grammar/tests/test_snow_cover.gd" },
    @{ Name = "test_one_mark"; Script = "res://world/grammar/tests/test_one_mark.gd" },
    @{ Name = "test_no_lawn"; Script = "res://world/grammar/tests/test_no_lawn.gd" },
    @{ Name = "test_lay_work"; Script = "res://world/region/tests/test_lay_work.gd" },
    @{ Name = "test_pass_pages_kept"; Script = "res://world/region/tests/test_pass_pages_kept.gd" },
    @{ Name = "test_place_ground"; Script = "res://world/region/tests/test_place_ground.gd" },
    @{ Name = "test_place_room"; Script = "res://world/region/tests/test_place_room.gd" },
    @{ Name = "test_parish"; Script = "res://world/settlement/tests/test_parish.gd" },
    @{ Name = "test_valley_site_dungeons_live_backend"; Script = "res://tests/world/test_valley_site_dungeons_live_backend.gd" },
    # Stage 3 C3: site dungeon levels mounted in their roster slots, region on (WIRING.md items 5-6; ~3 min).
    @{ Name = "test_valley_site_dungeon_mount"; Script = "res://scenes/valley/tests/test_valley_site_dungeon_mount.gd" },
    @{ Name = "test_site_level_ahead"; Script = "res://scenes/valley/tests/test_site_level_ahead.gd" },
    @{ Name = "test_dungeon_roost"; Script = "res://world/dungeons/tests/test_dungeon_roost.gd" },
    @{ Name = "test_roost_beast"; Script = "res://world/dungeons/tests/test_roost_beast.gd" },
    @{ Name = "test_lord_bodies"; Script = "res://creatures/tests/test_lord_bodies.gd" },
    @{ Name = "test_hand_line"; Script = "res://creatures/tests/test_hand_line.gd" },
    @{ Name = "test_lord_roofs"; Script = "res://world/dungeons/tests/test_lord_roofs.gd" },
    @{ Name = "test_lord_rooms"; Script = "res://world/dungeons/tests/test_lord_rooms.gd" },
    @{ Name = "test_lord_sounds"; Script = "res://audio/tests/test_lord_sounds.gd" },
    @{ Name = "test_beast_warns"; Script = "res://ai/tests/test_beast_warns.gd" },
    @{ Name = "test_wild_arts"; Script = "res://ai/tests/test_wild_arts.gd" },
    @{ Name = "test_old_lairs"; Script = "res://ai/tests/test_old_lairs.gd" },
    @{ Name = "test_beast_hunt"; Script = "res://world/fauna/tests/test_beast_hunt.gd" },
    @{ Name = "test_beast_tracks"; Script = "res://world/fauna/tests/test_beast_tracks.gd" },
    @{ Name = "test_fauna_life"; Script = "res://world/fauna/tests/test_fauna_life.gd" },
    @{ Name = "test_big_foe_camera"; Script = "res://actors/player/tests/test_big_foe_camera.gd" },
    @{ Name = "test_gear_on_back"; Script = "res://rig/tests/test_gear_on_back.gd" },
    @{ Name = "test_run_arms"; Script = "res://rig/tests/test_run_arms.gd" },
    @{ Name = "test_first_lesson"; Script = "res://tests/prod_quest/test_first_lesson.gd" },
    @{ Name = "test_field_wall"; Script = "res://world/grammar/tests/test_field_wall.gd" },
    @{ Name = "test_cloak_rider"; Script = "res://mounts/tests/test_cloak_rider.gd" },
    @{ Name = "test_work_free_barrow"; Script = "res://actors/player/tests/test_work_free_barrow.gd" },
    @{ Name = "test_work_free_crypt"; Script = "res://actors/player/tests/test_work_free_crypt.gd" },
    @{ Name = "test_work_free_sewer"; Script = "res://actors/player/tests/test_work_free_sewer.gd" },
    @{ Name = "test_board_air"; Script = "res://rig/tests/test_board_air.gd" },
    @{ Name = "test_gear_through_play"; Script = "res://rig/tests/test_gear_through_play.gd" },
    @{ Name = "test_gear_between_ticks"; Script = "res://rig/tests/test_gear_between_ticks.gd" },
    @{ Name = "test_hero_framing"; Script = "res://actors/player/tests/test_hero_framing.gd" },
    @{ Name = "test_vault_warden_body"; Script = "res://scenes/dungeon/tests/test_vault_warden_body.gd" },
        @{ Name = "test_wild_monsters"; Script = "res://ai/tests/test_wild_monsters.gd" },
        @{ Name = "test_creature_voices"; Script = "res://creatures/tests/test_creature_voices.gd" },
        @{ Name = "test_creatures"; Script = "res://creatures/tests/test_creatures.gd" },
        @{ Name = "test_creature_model_turns"; Script = "res://creatures/tests/test_creature_model_turns.gd" },
    @{ Name = "test_wide_bodies"; Script = "res://world/dungeons/tests/test_wide_bodies.gd" },
        @{ Name = "test_biome_fauna"; Script = "res://world/region/tests/test_biome_fauna.gd" },
    # Cloud S live reach: banner purpose and story, clues and lore by the interact key into the save, a puzzle solved (~3 min).
    @{ Name = "test_s_site_dungeon_reach"; Script = "res://scenes/valley/tests/test_s_site_dungeon_reach.gd" },
    # Cloud DB kinds live: a new-kind mouth's prompt names kind and size, the key takes the player in, the entry
    # banner names them (region on, seed 1; planted faults; ~3 min).
    @{ Name = "test_db_kinds_e2e"; Script = "res://scenes/valley/tests/test_db_kinds_e2e.gd" },
    # Cloud DB posts: a price, a held room, a fire, what a den asks: the deal over every kind, places, save (unit, ~3 min); then in the
    # valley with the region on, by the interact key, the hours on both clocks (planted faults; ~5 min).
    @{ Name = "test_db_senses"; Script = "res://world/dungeons/db/tests/test_db_senses.gd" },
    @{ Name = "test_db_lord_event"; Script = "res://world/dungeons/db/tests/test_db_lord_event.gd" },
    @{ Name = "test_db_lord_fall"; Script = "res://world/dungeons/db/tests/test_db_lord_fall.gd" },
    @{ Name = "test_db_lord_sounds"; Script = "res://world/dungeons/db/tests/test_db_lord_sounds.gd" },
    @{ Name = "test_db_lord_halls"; Script = "res://world/dungeons/db/tests/test_db_lord_halls.gd" },
    @{ Name = "test_db_lord_roost"; Script = "res://world/dungeons/db/tests/test_db_lord_roost.gd" },
    @{ Name = "test_db_lord_tide"; Script = "res://world/dungeons/db/tests/test_db_lord_tide.gd" },
    @{ Name = "test_db_lord_sluice"; Script = "res://world/dungeons/db/tests/test_db_lord_sluice.gd" },
    @{ Name = "test_db_lord_ship"; Script = "res://world/dungeons/db/tests/test_db_lord_ship.gd" },
    @{ Name = "test_barrow_road"; Script = "res://world/dungeons/tests/test_barrow_road.gd" },
    @{ Name = "test_last_procession"; Script = "res://world/dungeons/tests/test_last_procession.gd" },
    @{ Name = "test_last_procession_live"; Script = "res://world/dungeons/tests/test_last_procession_live.gd" },
    @{ Name = "test_site_composer"; Script = "res://world/dungeons/tests/test_site_composer.gd" },
    @{ Name = "test_site_late_ways"; Script = "res://world/dungeons/tests/test_site_late_ways.gd" },
    @{ Name = "test_site_made"; Script = "res://world/dungeons/tests/test_site_made.gd" },
    @{ Name = "test_site_way_out"; Script = "res://world/dungeons/tests/test_site_way_out.gd" },
    @{ Name = "test_slain_stay_down"; Script = "res://world/dungeons/tests/test_slain_stay_down.gd" },
    @{ Name = "test_db_lords_owe"; Script = "res://world/dungeons/db/tests/test_db_lords_owe.gd" },
    @{ Name = "test_db_posts"; Script = "res://world/dungeons/db/tests/test_db_posts.gd" },
    @{ Name = "test_db_posts_e2e"; Script = "res://scenes/valley/tests/test_db_posts_e2e.gd" },
    # Whoever opens a hoard wakes its keeper: sound, turn, and two seconds before it may strike (barrow and site level).
    @{ Name = "test_hoard_wakes"; Script = "res://scenes/valley/tests/test_hoard_wakes.gd" },
    # No body stands or walks with its shoulders in the rock, and none is shut in by its width: every kind, every pack room.
    # Cloud DB life after: the model, caps, planted faults and the save (unit + ValleySession), then from New Journey with the
    # region on: a site cleared over the CommandBus, nights at the Flagon, the town's talk, the mouth and the banner (~4 min).
    @{ Name = "test_db_site_after"; Script = "res://world/dungeons/db/tests/test_db_site_after.gd" },
    @{ Name = "test_db_after_reach"; Script = "res://world/dungeons/db/tests/test_db_after_reach.gd" },
    # Cloud DB difficulty: named delve settings (dungeon.delve_setting) unit + planted faults; e2e from New Journey with the
    # region on: the mouth's reading, supplies, a fall below told and saved, Continue (~5 min).
    @{ Name = "test_delve_settings"; Script = "res://world/dungeons/db/tests/test_delve_settings.gd" },
    @{ Name = "test_delve_e2e"; Script = "res://world/dungeons/db/tests/test_delve_e2e.gd" },
    # Cloud DB item 2 bosses: phases, tells, weakness, other ways out, the dragon over a region (unit, planted faults); live from New Journey (~3 min).
    @{ Name = "test_db_bosses_unit"; Script = "res://world/dungeons/db/tests/test_db_bosses_unit.gd" },
    # Cloud DB play item 3: every boss beaten by a reader who parries, one who dodges and one who guards, and lost by a stranger who reads nothing (~6 min).
    @{ Name = "test_db_boss_duels"; Script = "res://world/dungeons/db/tests/test_db_boss_duels.gd" },
    # Cloud DB: a low body (rat, leech, drake, crocodile) can be struck in third person by every weapon; planted: without the stoop none is.
    @{ Name = "test_db_low_foes"; Script = "res://world/dungeons/db/tests/test_db_low_foes.gd" },
    # Cloud DB: a sheer pool can be left by W and Space at every depth; planted: as it was, a pool 1.33 m deep held him for ever.
    @{ Name = "test_db_pool_exit"; Script = "res://world/dungeons/db/tests/test_db_pool_exit.gd" },
    # Cloud DB: a boss's own body: each blow hurts as far as it is drawn, his face turns with the phase, the phase is in the save; planted.
    @{ Name = "test_db_boss_bodies"; Script = "res://world/dungeons/db/tests/test_db_boss_bodies.gd" },
    # Cloud DB: what is read at the mouth and the first room agree, all 25 kinds at tier 1; planted: venom left out, five in a hall.
    @{ Name = "test_db_first_room"; Script = "res://world/dungeons/db/tests/test_db_first_room.gd" },
    # Cloud DB: a boss shot at from where no way leads opens the door that is his and comes, or leaves the line; planted: without the rule both are shot where they stand.
    @{ Name = "test_db_archer"; Script = "res://world/dungeons/db/tests/test_db_archer.gd" },
    @{ Name = "test_db_bosses_e2e"; Script = "res://scenes/valley/tests/test_db_bosses_e2e.gd" },
    # Cloud DB: the great boss of the default game, in the barrow's last room: his seat, the faction's save untouched, beaten by parry, by
    # dodge, by guard, his fall saved (planted faults); then from New Journey by keys to him, his hoard and Continue (~4 min).
    @{ Name = "test_db_barrow_king"; Script = "res://world/dungeons/db/tests/test_db_barrow_king.gd" },
    @{ Name = "test_db_barrow_refuge"; Script = "res://world/dungeons/db/tests/test_db_barrow_refuge.gd" },
    @{ Name = "test_howe_keeper"; Script = "res://world/dungeons/db/tests/test_howe_keeper.gd" },
    @{ Name = "test_db_barrow_e2e"; Script = "res://scenes/valley/tests/test_db_barrow_e2e.gd" },
    # Cloud DB (A55, V55): the barrow's web and hanging spider, seen before they reach and got rid of by blade, hand, stone and fire; its secret.
    @{ Name = "test_db_barrow_traps"; Script = "res://world/dungeons/db/tests/test_db_barrow_traps.gd" },
    @{ Name = "test_db_barrow_traps_e2e"; Script = "res://scenes/valley/tests/test_db_barrow_traps_e2e.gd" },
    # Cloud DB (V55): one who has only the HUD's words finds three secrets, the barrow's among them.
    @{ Name = "test_db_secret_search"; Script = "res://world/dungeons/db/tests/test_db_secret_search.gd" },
    # Cloud DB part 3, loot worth the trip (docs/cloud/db/LOOT.md): rules and planted faults, the bounded manifest and the
    # ledger grant, and the live reach (reward rooms by the interact key into ItemLedger and the purse, a keepsake home; ~3 min).
    @{ Name = "test_db_loot_rules"; Script = "res://world/dungeons/db/tests/test_db_loot_rules.gd" },
    @{ Name = "test_db_loot_roller"; Script = "res://world/dungeons/db/tests/test_db_loot_roller.gd" },
    @{ Name = "test_db_loot_ten"; Script = "res://world/dungeons/db/tests/test_db_loot_ten.gd" },
    @{ Name = "test_db_purse"; Script = "res://world/dungeons/db/tests/test_db_purse.gd" },
    @{ Name = "test_db_history"; Script = "res://world/dungeons/db/tests/test_db_history.gd" },
    @{ Name = "test_db_loot_reach"; Script = "res://world/dungeons/db/tests/test_db_loot_reach.gd" },
    @{ Name = "test_db_trophy"; Script = "res://world/dungeons/db/tests/test_db_trophy.gd" },
    # Cloud DB proof bots, CI mode: novice, steady and expert bots clear a sample of kinds x sizes through the player's
    # commands on a sim clock; bands (steady clears tier 1, expert deaths, no untold deaths, dead ends, repeats, stuck,
    # time) each with a planted fault (~8 min). Full mode: world/dungeons/db/tools/run_db_bots.gd (docs/cloud/db/BOTS.md).
    @{ Name = "test_db_bots"; Script = "res://world/dungeons/db/tests/test_db_bots.gd" },
    @{ Name = "test_l10n_locale_pack_override"; Script = "res://polish/tests/test_l10n_locale_pack_override.gd" },
    @{ Name = "test_m12_structure_registry_planner_coverage"; Script = "res://world/structures/tests/test_m12_structure_registry_planner_coverage.gd" },
    @{ Name = "test_m13_sdk_scaffold_roundtrip"; Script = "res://core/tests/test_m13_sdk_scaffold_roundtrip.gd" },
    # lane N land: the strip, the race, the quarry, the wood, the pen and the produce buyer (unit; e2e from New Journey, ~2 min).
    @{ Name = "test_dg_hamlet_unit"; Script = "res://scenes/valley/dg/tests/test_dg_hamlet_unit.gd" },
    @{ Name = "test_dg_hamlet_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_hamlet_e2e.gd" },
    @{ Name = "test_n_land_unit"; Script = "res://scenes/valley/n/tests/test_n_land_unit.gd" },
    # lane N: bought and sold again at the same stall, nothing is gained; the old rule planted (~40 s).
    @{ Name = "test_n_copper_ahead"; Script = "res://scenes/valley/n/tests/test_n_copper_ahead.gd" },
    @{ Name = "test_earth_ground"; Script = "res://world/earth/tests/test_earth_ground.gd" },
    @{ Name = "test_dg_earth_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_earth_e2e.gd" },
    @{ Name = "test_n_land_e2e"; Script = "res://scenes/valley/n/tests/test_n_land_e2e.gd" },
    # lane N: the rod in hand: the float, the strike by the interact key, the millpond (~4 min).
    @{ Name = "test_n_angling_e2e"; Script = "res://scenes/valley/n/tests/test_n_angling_e2e.gd" },
    # lane N: the living herds hunted with real arrows: a clean shot, a wounded deer followed, the wood thinned (~3 min).
    @{ Name = "test_n_hunt_e2e"; Script = "res://scenes/valley/n/tests/test_n_hunt_e2e.gd" },
    @{ Name = "test_w_ledger_land"; Script = "res://tests/w_ledger/test_w_ledger_land.gd" },
    # lane N needs: player.needs = full in the walked valley (docs/cloud/n/reach/needs.md; the e2e ~2 min).
    @{ Name = "test_n_needs_unit"; Script = "res://scenes/valley/n/tests/test_n_needs_unit.gd" },
    @{ Name = "test_n_needs_e2e"; Script = "res://scenes/valley/n/tests/test_n_needs_e2e.gd" },
    @{ Name = "test_n_cold_e2e"; Script = "res://scenes/valley/n/tests/test_n_cold_e2e.gd" },
    # lane N home: a plot bought, built from plans in stages, furnished, slept in, a shop run (docs/cloud/n/reach/home.md; e2e ~4 min).
    @{ Name = "test_n_home_unit"; Script = "res://scenes/valley/n/tests/test_n_home_unit.gd" },
    @{ Name = "test_n_home_e2e"; Script = "res://scenes/valley/n/tests/test_n_home_e2e.gd" },
    # lane N V118: the finished homestead is walked into: door, places, chest, hearth, family, bed; F9 and Continue (docs/cloud/n/reach/home_inside.md; ~6 min).
    @{ Name = "test_n_home_inside_e2e"; Script = "res://scenes/valley/n/tests/test_n_home_inside_e2e.gd" },
    # lane DG build: houses raised piece by piece (docs/cloud/dg/BUILD.md): the rules, look and save (seconds); the e2e from New Journey ~3 min.
    @{ Name = "test_works_unit"; Script = "res://world/works/tests/test_works_unit.gd" },
    @{ Name = "test_dg_bot_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_bot_e2e.gd" },
    @{ Name = "test_dg_works_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_works_e2e.gd" },
    # lane DG alive: what a player built or dug is in the way of all who walk (HandBars; seconds), and the walked valley proves it from New Journey (~5 min).
    @{ Name = "test_hand_bars"; Script = "res://ai/tests/test_hand_bars.gd" },
    @{ Name = "test_road_breaks"; Script = "res://ai/tests/test_road_breaks.gd" },
    @{ Name = "test_road_meet"; Script = "res://ai/tests/test_road_meet.gd" },
    @{ Name = "test_we_road_meet_e2e"; Script = "res://tests/we/test_we_road_meet_e2e.gd" },
    @{ Name = "test_dg_alive_walls_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_alive_walls_e2e.gd" },
    # lane DG alive: a house the player raised burns on the matter simulation (~10 min); the raid the Chronicle tells of, met and answered (needs a chronicle built with PLA_ANSWER).
    @{ Name = "test_dg_alive_fire_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_alive_fire_e2e.gd" },
    @{ Name = "test_dg_alive_raid_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_alive_raid_e2e.gd" },
    @{ Name = "test_dg_two_slots_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_two_slots_e2e.gd" },
    # lane DG perils: a fire of the player's place, seen
    @{ Name = "test_dg_perils_fire_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_perils_fire_e2e.gd" },
    @{ Name = "test_dg_perils_beasts_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_perils_beasts_e2e.gd" },
    @{ Name = "test_dg_perils_dead_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_perils_dead_e2e.gd" },
    # lane N water: rowboats, swimming, horse gear and fighting from the saddle (rules fast; the e2e from New Journey ~4 min).
    @{ Name = "test_n_water_rules"; Script = "res://scenes/valley/n/tests/test_n_water_rules.gd" },
    @{ Name = "test_n_water_e2e"; Script = "res://scenes/valley/n/tests/test_n_water_e2e.gd" },
    @{ Name = "test_swim_pose"; Script = "res://surfaces/tests/test_swim_pose.gd" },
    @{ Name = "test_climb_out"; Script = "res://surfaces/tests/test_climb_out.gd" },
    @{ Name = "test_line_climb"; Script = "res://actors/player/tests/test_line_climb.gd" },
    @{ Name = "test_ledge"; Script = "res://actors/player/tests/test_ledge.gd" },
    @{ Name = "test_take_seat"; Script = "res://actors/player/tests/test_take_seat.gd" },
    @{ Name = "test_seated_arms"; Script = "res://actors/player/tests/test_seated_arms.gd" },
    @{ Name = "test_in_the_air"; Script = "res://actors/player/tests/test_in_the_air.gd" },
    @{ Name = "test_take_seat_e2e"; Script = "res://scenes/valley/tests/test_take_seat_e2e.gd" },
    @{ Name = "test_sit_by_key"; Script = "res://scenes/valley/tests/test_sit_by_key.gd" },
    @{ Name = "test_sit_full_house"; Script = "res://scenes/valley/tests/test_sit_full_house.gd" },
    @{ Name = "test_dodge_feet"; Script = "res://actors/player/tests/test_dodge_feet.gd" },
    @{ Name = "test_hero_way"; Script = "res://actors/player/tests/test_hero_way.gd" },
    @{ Name = "test_styles_agree"; Script = "res://rig/tests/test_styles_agree.gd" },
    @{ Name = "test_view_heave"; Script = "res://rig/tests/test_view_heave.gd" },
    @{ Name = "test_stairs_walked"; Script = "res://actors/player/tests/test_stairs_walked.gd" },
    # lane N family: courtship, the wedding, children, the heir, pets, dice and the barrel (e2e from New Journey ~8 min).
    @{ Name = "test_n_family_unit"; Script = "res://scenes/valley/n/tests/test_n_family_unit.gd" },
    @{ Name = "test_n_country_family"; Script = "res://scenes/valley/n/tests/test_n_country_family.gd" },
    @{ Name = "test_n_family_e2e"; Script = "res://scenes/valley/n/tests/test_n_family_e2e.gd" },
    @{ Name = "test_n_country_family_e2e"; Script = "res://scenes/valley/n/tests/test_n_country_family_e2e.gd" },
    # lane N, the household: the rules (seconds), then a wedding, a child that grows, supper, a room, an illness and a death by keys (about 15 min a place).
    @{ Name = "test_n_household"; Script = "res://scenes/valley/n/tests/test_n_household.gd" },
    @{ Name = "test_n_household_page"; Script = "res://scenes/valley/n/tests/test_n_household_page.gd" },
    @{ Name = "test_n_own_tasks"; Script = "res://scenes/valley/n/tests/test_n_own_tasks.gd" },
    @{ Name = "test_n_household_e2e"; Script = "res://scenes/valley/n/tests/test_n_household_e2e.gd" },
    @{ Name = "test_n_household_home_e2e"; Script = "res://scenes/valley/n/tests/test_n_household_home_e2e.gd" },
    # lane N, the heirs at a death (rules, then by keys in an Ironman journey), the hound over a load, the pen by his own house (5 to 15 min each).
    @{ Name = "test_n_heirs"; Script = "res://scenes/valley/n/tests/test_n_heirs.gd" },
    @{ Name = "test_n_heirs_e2e"; Script = "res://scenes/valley/n/tests/test_n_heirs_e2e.gd" },
    @{ Name = "test_n_hound_e2e"; Script = "res://scenes/valley/n/tests/test_n_hound_e2e.gd" },
    @{ Name = "test_n_home_pen_e2e"; Script = "res://scenes/valley/n/tests/test_n_home_pen_e2e.gd" },
    # lane N, the wishes of the second month: their rules (1 min), then by keys in a village (house, estate, cart, wood, shop) and the estate in Belorgard (5 to 20 min each).
    @{ Name = "test_n_light_hours"; Script = "res://scenes/valley/n/tests/test_n_light_hours.gd" },
    @{ Name = "test_n_wishes"; Script = "res://scenes/valley/n/tests/test_n_wishes.gd" },
    @{ Name = "test_n_wish_house_e2e"; Script = "res://scenes/valley/n/tests/test_n_wish_house_e2e.gd" },
    @{ Name = "test_n_wishes_e2e"; Script = "res://scenes/valley/n/tests/test_n_wishes_e2e.gd" },
    @{ Name = "test_n_estate_home_e2e"; Script = "res://scenes/valley/n/tests/test_n_estate_home_e2e.gd" },
    @{ Name = "test_n_tavern_unit"; Script = "res://scenes/valley/n/tests/test_n_tavern_unit.gd" },
    @{ Name = "test_n_tavern_e2e"; Script = "res://scenes/valley/n/tests/test_n_tavern_e2e.gd" },
    # lane N by role (docs/cloud/n/reach/roles.md): healer, orders, table, barrel, bed in a country town by E and card rows (the suite sets REALM_REGION=1; 5 to 12 min), and the
    # count over at least forty generated towns of which duties each meets (no world is booted, about 6 min).
    @{ Name = "test_n_roles_e2e"; Script = "res://scenes/valley/n/tests/test_n_roles_e2e.gd" },
    @{ Name = "test_n_roles_count"; Script = "res://scenes/valley/n/tests/test_n_roles_count.gd" },
    # lane N repair (QA audit 1 items 4 and 3): the barrel takes an hour and pays a bounded night's tips once, a fed hound
    # turns food away, E does what the family's prompt says (docs/cloud/n/reach/fix_barrel_dog.md; New Journey by keys ~3 min).
    @{ Name = "test_n_fix_barrel_dog"; Script = "res://scenes/valley/n/tests/test_n_fix_barrel_dog.gd" },
    # lane N weave: the parts answering each other (family in the finished house, livelihood remarks, work as exertion, eat your own; e2e ~8 min).
    @{ Name = "test_n_weave_unit"; Script = "res://scenes/valley/n/tests/test_n_weave_unit.gd" },
    @{ Name = "test_n_weave_e2e"; Script = "res://scenes/valley/n/tests/test_n_weave_e2e.gd" },
    # lane N healer (QA audit 1 round 2): Matron Edyth dresses wounds; the needs' places are in the valley's one pick (~2 min).
    @{ Name = "test_n_healer_e2e"; Script = "res://scenes/valley/n/tests/test_n_healer_e2e.gd" }
    # lane N time (QA audit 1 item 8): the wait key, the Flagon asks first, one sleep a night, no lost day; by keys from New Journey (~3 min).
    @{ Name = "test_n_time_e2e"; Script = "res://scenes/valley/n/tests/test_n_time_e2e.gd" }
    # lane N review item 26: a besieged town looks and acts besieged (bunting down, stalls packed, people in, the watch out) and is itself when it lifts; by keys and the ` console's `siege` from New Journey.
    @{ Name = "test_n_siege_look_e2e"; Script = "res://scenes/valley/n/tests/test_n_siege_look_e2e.gd" }
    # lane N cards (play review items 12, 13, 15, 29, 30): keepers' hours close the trades, time on the buttons, the buyer's facts from the pack, prompts say what E does, no sword at the oars or in the lock-up; by keys from New Journey (~3 min).
    @{ Name = "test_n_cards_e2e"; Script = "res://scenes/valley/n/tests/test_n_cards_e2e.gd" }
    # lane N review, words (play review items 17, 18, 28, 25): gossip comes, a thief is told where they stand, the verdict on the court's card, the plots page in pages (~5 min each).
    @{ Name = "test_n_rv_words_e2e"; Script = "res://scenes/valley/n/tests/test_n_rv_words_e2e.gd" }
    @{ Name = "test_n_rv_plots_e2e"; Script = "res://scenes/valley/n/tests/test_n_rv_plots_e2e.gd" }
    # lane N review (band): followers behind and aside from the one met, no follower's E in a fight, the band in words, wild places found in view, cleared, a way from the road (~6 min).
    @{ Name = "test_n_band_e2e"; Script = "res://scenes/valley/n/tests/test_n_band_e2e.gd" }
    # lane N QA audit 2: the healer by day in a default journey, the barrel's hour played out; by keys from New Journey (~2 min).
    @{ Name = "test_n_audit2_e2e"; Script = "res://scenes/valley/n/tests/test_n_audit2_e2e.gd" }
    # lane N play review, fair fights (INBOX_Z items 7, 10, 22-23, 24): no blows while a card is open, the chief's truce,
    # the camp's card at its fire, careful wins / careless falls, one story for a fall, one fight is not three levels (~12-16 min: on a shared box give --timeout 1800).
    @{ Name = "test_n_fights_e2e"; Script = "res://scenes/valley/n/tests/test_n_fights_e2e.gd" }
    # lane N: what lies in the water (a dropped sword, a boat) is used before the drink at the wader's feet (~1 min).
    @{ Name = "test_n_wading_e2e"; Script = "res://scenes/valley/n/tests/test_n_wading_e2e.gd" }
    # lane N: a stranger lives a week by one trade (five journeys): it pays, prints no money, does not dry up; an empty market purse fills again (~8 min).
    @{ Name = "test_n_week_e2e"; Script = "res://scenes/valley/n/tests/test_n_week_e2e.gd" }
    # lane N: a horse's keep and the seasons of the land's trades (rules; lived through from New Journey, ~3 min).
    @{ Name = "test_n_horse_unit"; Script = "res://scenes/valley/n/tests/test_n_horse_unit.gd" }
    @{ Name = "test_n_horse_e2e"; Script = "res://scenes/valley/n/tests/test_n_horse_e2e.gd" }
    # lane N: while a battle is open nobody passes the time and no bed is let (~1 min).
    @{ Name = "test_n_battle_rest_e2e"; Script = "res://scenes/valley/n/tests/test_n_battle_rest_e2e.gd" }
    # lane N: a night in the open that a party near him breaks: the rules (seconds); hide, talk, fight from New Journey (~5 min).
    @{ Name = "test_n_waking_unit"; Script = "res://scenes/valley/n/tests/test_n_waking_unit.gd" }
    @{ Name = "test_n_waking_e2e"; Script = "res://scenes/valley/n/tests/test_n_waking_e2e.gd" }
    # lane N: a fast road takes the hours its signpost names, there and back, over midnight, on sky and Chronicle (~5 min).
    @{ Name = "test_n_fast_road_e2e"; Script = "res://scenes/valley/n/tests/test_n_fast_road_e2e.gd" }
    # lane N: the outlying markets' purses and shelves come back by the day and are read back from the save (~10 s).
    @{ Name = "test_n_away_markets"; Script = "res://scenes/valley/n/tests/test_n_away_markets.gd" }
    # lane N: a city's people by the hours of their houses, its market day, night and hard days, on the wide country's city (~1 min).
    @{ Name = "test_n_city_day"; Script = "res://scenes/valley/n/tests/test_n_city_day.gd" }
    # lane N: no stall of the country is laid out and lit without its keeper behind it: five seeds, every place and hour (~2 min).
    @{ Name = "test_n_stalls"; Script = "res://scenes/valley/n/tests/test_n_stalls.gd" }
    # lane N: the near country's villages by the hour: fields, well, tavern, feast, sorrow, and where somebody is (~1 min).
    @{ Name = "test_n_village_day"; Script = "res://scenes/valley/n/tests/test_n_village_day.gd" }
    # lane N: the doors of the houses by the hour, and who goes through them (~4 min).
    @{ Name = "test_n_house_doors"; Script = "res://scenes/valley/n/tests/test_n_house_doors.gd" }
    # lane N: an evening at the inn: every inn's room and benches, who sits there, the dice, the words (~1 min).
    @{ Name = "test_n_evening"; Script = "res://scenes/valley/n/tests/test_n_evening.gd" }
    # lane N: the same by keys in every place of the near country at 18, 20 and 22, the bed and the morning after (~8 min).
    @{ Name = "test_n_evening_e2e"; Script = "res://scenes/valley/n/tests/test_n_evening_e2e.gd" }
    @{ Name = "test_sit_in_inns"; Script = "res://scenes/valley/n/tests/test_sit_in_inns.gd" }
    # lane N: whom he has drunk or spoken with knows him, the same day and after F9; a fire and a rescue are spoken of that day, by keys (~6 min).
    @{ Name = "test_n_known_e2e"; Script = "res://scenes/valley/n/tests/test_n_known_e2e.gd" }
    # lane N: no row on a notice board, or on the post in the hall, without a job behind it; the hall speaks as the house does (~1 min).
    @{ Name = "test_n_hall_board"; Script = "res://scenes/valley/n/tests/test_n_hall_board.gd" }
    # lane N: the bounty post in the hall by keys: a bill taken, in the journal outside, and after F9 (~5 min).
    @{ Name = "test_n_hall_keys"; Script = "res://scenes/valley/n/tests/test_n_hall_keys.gd" }
    # lane N: who is where by the hour in each kind of quarter, and a hamlet in its village (~4 min).
    @{ Name = "test_n_quarter_hours"; Script = "res://scenes/valley/n/tests/test_n_quarter_hours.gd" }
    # lane N: a village by keys from New Journey: the stall kept and shut, the fields, the mark by the hour, F5 and F9 (~4 min).
    @{ Name = "test_n_villages_e2e"; Script = "res://scenes/valley/n/tests/test_n_villages_e2e.gd" }
    # lane N: the horse market: its days, prices and faults, and that nobody lives by it (~20 s).
    @{ Name = "test_n_horse_market"; Script = "res://scenes/valley/n/tests/test_n_horse_market.gd" }
    # lane N: a horse looked over, bought, ridden, saved and sold back on a town's market day, by keys (~5 min).
    @{ Name = "test_n_horse_market_e2e"; Script = "res://scenes/valley/n/tests/test_n_horse_market_e2e.gd" }
    # lane N: a day in the far city by keys: baker, market guest, guild, court, changer, theatre, crier, fire, dearth, save (long, 5 GB).
    @{ Name = "test_n_city_e2e"; Script = "res://scenes/valley/n/tests/test_n_city_e2e.gd" }
    # lane N: a share in a cart: the rules, the Chronicle's caravan read right, the save, 120 days bounded on three worlds (~1 min).
    @{ Name = "test_n_share_unit"; Script = "res://scenes/valley/n/tests/test_n_share_unit.gd" }
    # lane N: a share in a cart lived from New Journey: loaded, walked beside, fought for, saved, sold, told, robbed (~5 min).
    @{ Name = "test_n_share_e2e"; Script = "res://scenes/valley/n/tests/test_n_share_e2e.gd" }
    # lane N: a week of mixed work, walked by keys: it feeds a man, buys the mare and a wish, prints no money (long).
    @{ Name = "test_n_mixed_week_e2e"; Script = "res://scenes/valley/n/tests/test_n_mixed_week_e2e.gd" }
    # lane N: a neighbour's order at the produce buyer: asked, promised, kept, thanked, broken, turned down (~3 min).
    @{ Name = "test_n_orders_e2e"; Script = "res://scenes/valley/n/tests/test_n_orders_e2e.gd" }
    @{ Name = "test_n_bread_eases_e2e"; Script = "res://scenes/valley/n/tests/test_n_bread_eases_e2e.gd" }
    # lane N: hired hands: the rules (instant); lived with from New Journey: the bench, the work, the wage, the count, a siege (~3 min).
    @{ Name = "test_n_hands_unit"; Script = "res://scenes/valley/n/tests/test_n_hands_unit.gd" }
    @{ Name = "test_n_hands_e2e"; Script = "res://scenes/valley/n/tests/test_n_hands_e2e.gd" }
    # lane N: a second plot above Halungard: the rules, the road there and home, the save, sixty days bounded on three worlds (~2 min).
    @{ Name = "test_n_upland_unit"; Script = "res://scenes/valley/n/tests/test_n_upland_unit.gd" }
    # lane N: a second plot lived from New Journey: refused, told of, bought, worked, visited, its timber fetched and sent down (~6 min).
    @{ Name = "test_n_upland_e2e"; Script = "res://scenes/valley/n/tests/test_n_upland_e2e.gd" }
    # lane N: a month of honest work: the mare, land, a house built, a bed, a stall, promises kept (~5 min).
    @{ Name = "test_n_month_e2e"; Script = "res://scenes/valley/n/tests/test_n_month_e2e.gd" }
    # lane DG ways: the rules (a hole under a wall, the save, fire over a trench in a real cottage's matter, ditch water, the mine's heap, the siege's numbers, the words) (~4 min).
    @{ Name = "test_dg_ways_unit"; Script = "res://scenes/valley/dg/tests/test_dg_ways_unit.gd" }
    # lane DG ways: what lies in the ground of an old place: the finds and their worth, the guard, the depth, the save (seconds).
    @{ Name = "test_dg_ways_places"; Script = "res://scenes/valley/dg/tests/test_dg_ways_places.gd" }
    # lane DG ways: the same from New Journey, dug by key: a field, a grave meant and laid back, a load, a week (~5 min).
    @{ Name = "test_dg_ways_places_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_ways_places_e2e.gd" }
    # lane DG ways: out of the lock-up by a hole under its bars, from New Journey (a theft, the watch, the spoon, the pick, the round, the stone floor) (~5 min).
    @{ Name = "test_dg_ways_cell_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_ways_cell_e2e.gd" }
    # lane DG ways: a sap under the besiegers' palisade, from New Journey: the raid, the props fired, the next assault smaller (~5 min).
    @{ Name = "test_dg_ways_siege_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_ways_siege_e2e.gd" }
    # lane DG ways: the unburied man, a mound robbed and mended, the leaning cairn, his own cache, a ditch and a trench, from New Journey (~5 min).
    @{ Name = "test_dg_ways_ground_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_ways_ground_e2e.gd" }
    # lane DG ore: seams at the old quarry and on the crag's slope, by keys from New Journey, kept by a save; what ten hours of digging pay against honest work (~6 min).
    @{ Name = "test_dg_ore_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_ore_e2e.gd" }
    # lane DG ore: the forgotten cellar and one under his own house: food keeps there and rots in a hole (~5 min).
    @{ Name = "test_dg_cellar_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_cellar_e2e.gd" }
    # lane DG ore: a pit on a page of the open country (sets REALM_REGION=1 itself): walked away from, unloaded, come back to, saved and loaded (~8 min).
    @{ Name = "test_dg_country_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_country_e2e.gd" }
    @{ Name = "test_dg_country_build_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_country_build_e2e.gd" }
    # lane DG ore: shots, the horse, the river and a passage against dug ground; two hundred strokes' time on the main thread (DG_HITCH_MS widens the 4 ms bound on a crowded box) (~4 min).
    @{ Name = "test_dg_hold_e2e"; Script = "res://scenes/valley/dg/tests/test_dg_hold_e2e.gd" }
)

if ($Profile -eq "full") {
    $godotSuites += @(
        # Cloud T, 23 December 2026: these stood in no list and nobody ran them (318 of 836; test_list_guard G5 refuses the next).
        # Each was run alone and green on that day before it was put here.
        @{ Name = "test_actor_fade_and_stick"; Script = "res://actors/player/tests/test_actor_fade_and_stick.gd" },
        @{ Name = "test_camera_lock_mouse"; Script = "res://actors/player/tests/test_camera_lock_mouse.gd" },
        @{ Name = "test_house_back"; Script = "res://actors/player/tests/test_house_back.gd" },
        @{ Name = "test_input_and_prefs_wiring"; Script = "res://actors/player/tests/test_input_and_prefs_wiring.gd" },
        @{ Name = "test_mouse_capture_modals"; Script = "res://actors/player/tests/test_mouse_capture_modals.gd" },
        @{ Name = "test_open_shoulder"; Script = "res://actors/player/tests/test_open_shoulder.gd" },
        @{ Name = "test_overhaul_p5_locomotion"; Script = "res://actors/player/tests/test_overhaul_p5_locomotion.gd" },
        @{ Name = "test_tight_camera"; Script = "res://actors/player/tests/test_tight_camera.gd" },
        @{ Name = "test_two_players"; Script = "res://actors/player/tests/test_two_players.gd" },
        @{ Name = "test_village_fixes"; Script = "res://actors/player/tests/test_village_fixes.gd" },
        @{ Name = "test_person_foe"; Script = "res://ai/tests/test_person_foe.gd" },
        @{ Name = "test_wild_keep_out"; Script = "res://ai/tests/test_wild_keep_out.gd" },
        @{ Name = "test_yard_animals"; Script = "res://ai/tests/test_yard_animals.gd" },
        @{ Name = "test_soundscape_integrated"; Script = "res://audio/soundscape/tests/test_soundscape_integrated.gd" },
        @{ Name = "test_archery_militia_integrated"; Script = "res://combat/archery/tests/test_archery_militia_integrated.gd" },
        @{ Name = "test_chivalric_orders_integrated"; Script = "res://combat/chivalry/tests/test_chivalric_orders_integrated.gd" },
        @{ Name = "test_combat_blow_order"; Script = "res://combat/feel/tests/test_combat_blow_order.gd" },
        @{ Name = "test_combat_feel_integrated"; Script = "res://combat/feel/tests/test_combat_feel_integrated.gd" },
        @{ Name = "test_combat_impact_feel"; Script = "res://combat/feel/tests/test_combat_impact_feel.gd" },
        @{ Name = "test_combat_live_rules"; Script = "res://combat/feel/tests/test_combat_live_rules.gd" },
        @{ Name = "test_strike_window"; Script = "res://combat/feel/tests/test_strike_window.gd" },
        @{ Name = "test_siege_fortifications_integrated"; Script = "res://combat/fortifications/tests/test_siege_fortifications_integrated.gd" },
        @{ Name = "test_mercenaries_integrated"; Script = "res://combat/mercenaries/tests/test_mercenaries_integrated.gd" },
        @{ Name = "test_voxel_siege_integrated"; Script = "res://combat/siege/tests/test_voxel_siege_integrated.gd" },
        @{ Name = "test_combat_profiles"; Script = "res://combat/tests/test_combat_profiles.gd" },
        @{ Name = "test_combat_rules"; Script = "res://combat/tests/test_combat_rules.gd" },
        @{ Name = "test_defeat_order"; Script = "res://combat/tests/test_defeat_order.gd" },
        @{ Name = "test_directional_hud"; Script = "res://combat/tests/test_directional_hud.gd" },
        @{ Name = "test_overhaul_p6a_weapons"; Script = "res://combat/tests/test_overhaul_p6a_weapons.gd" },
        @{ Name = "test_projectile_aim"; Script = "res://combat/tests/test_projectile_aim.gd" },
        @{ Name = "test_throwing"; Script = "res://combat/tests/test_throwing.gd" },
        @{ Name = "test_grand_tournament_integrated"; Script = "res://combat/tournaments/tests/test_grand_tournament_integrated.gd" },
        @{ Name = "test_country_biomes"; Script = "res://core/tests/test_country_biomes.gd" },
        @{ Name = "test_lands_asked"; Script = "res://tests/country/test_lands_asked.gd" },
        @{ Name = "test_map_rim"; Script = "res://tests/country/test_map_rim.gd" },
        @{ Name = "test_interact_pick"; Script = "res://core/tests/test_interact_pick.gd" },
        @{ Name = "test_band_view_asks"; Script = "res://scenes/valley/n/tests/test_band_view_asks.gd" },
        @{ Name = "test_royal_armoury_integrated"; Script = "res://crafting/armoury/tests/test_royal_armoury_integrated.gd" },
        @{ Name = "test_ceramics_majolica_integrated"; Script = "res://crafting/ceramics/tests/test_ceramics_majolica_integrated.gd" },
        @{ Name = "test_chandlers_perfumery_integrated"; Script = "res://crafting/chandlers/tests/test_chandlers_perfumery_integrated.gd" },
        @{ Name = "test_buon_fresco_integrated"; Script = "res://crafting/frescoes/tests/test_buon_fresco_integrated.gd" },
        @{ Name = "test_goldsmith_lapidary_integrated"; Script = "res://crafting/goldsmiths/tests/test_goldsmith_lapidary_integrated.gd" },
        @{ Name = "test_craft_guilds_integrated"; Script = "res://crafting/guilds/tests/test_craft_guilds_integrated.gd" },
        @{ Name = "test_horology_bells_integrated"; Script = "res://crafting/horology/tests/test_horology_bells_integrated.gd" },
        @{ Name = "test_luthiers_pipe_organs_integrated"; Script = "res://crafting/luthiers/tests/test_luthiers_pipe_organs_integrated.gd" },
        @{ Name = "test_optics_integrated"; Script = "res://crafting/optics/tests/test_optics_integrated.gd" },
        @{ Name = "test_papermill_vellum_integrated"; Script = "res://crafting/papermills/tests/test_papermill_vellum_integrated.gd" },
        @{ Name = "test_sculptor_foundry_integrated"; Script = "res://crafting/sculptors/tests/test_sculptor_foundry_integrated.gd" },
        @{ Name = "test_tannery_saddlery_integrated"; Script = "res://crafting/tannery/tests/test_tannery_saddlery_integrated.gd" },
        @{ Name = "test_crafting_integrated"; Script = "res://crafting/tests/test_crafting_integrated.gd" },
        @{ Name = "test_wheelwright_integrated"; Script = "res://crafting/wheelwrights/tests/test_wheelwright_integrated.gd" },
        @{ Name = "test_m7_craft_crime_integrated"; Script = "res://crime/tests/test_m7_craft_crime_integrated.gd" },
        @{ Name = "test_m13_depth_integrated"; Script = "res://depth/tests/test_m13_depth_integrated.gd" },
        @{ Name = "test_coverage"; Script = "res://dialogue/tests/test_coverage.gd" },
        @{ Name = "test_feelings"; Script = "res://dialogue/tests/test_feelings.gd" },
        @{ Name = "test_multiplayer"; Script = "res://dialogue/tests/test_multiplayer.gd" },
        @{ Name = "test_said_gestures"; Script = "res://dialogue/tests/test_said_gestures.gd" },
        @{ Name = "test_royal_mint_integrated"; Script = "res://economy/mint/tests/test_royal_mint_integrated.gd" },
        @{ Name = "test_stealth_gather_integrated"; Script = "res://gather/tests/test_stealth_gather_integrated.gd" },
        @{ Name = "test_item_loop"; Script = "res://items/tests/test_item_loop.gd" },
        @{ Name = "test_start_gear"; Script = "res://items/tests/test_start_gear.gd" },
        @{ Name = "test_amber_coral_integrated"; Script = "res://livelihoods/amber/tests/test_amber_coral_integrated.gd" },
        @{ Name = "test_royal_apiaries_integrated"; Script = "res://livelihoods/apiaries/tests/test_royal_apiaries_integrated.gd" },
        @{ Name = "test_royal_banquets_integrated"; Script = "res://livelihoods/banquets/tests/test_royal_banquets_integrated.gd" },
        @{ Name = "test_culinary_integrated"; Script = "res://livelihoods/culinary/tests/test_culinary_integrated.gd" },
        @{ Name = "test_distilleries_integrated"; Script = "res://livelihoods/distilleries/tests/test_distilleries_integrated.gd" },
        @{ Name = "test_manor_estates_integrated"; Script = "res://livelihoods/estates/tests/test_manor_estates_integrated.gd" },
        @{ Name = "test_forestry_glassworks_integrated"; Script = "res://livelihoods/forestry/tests/test_forestry_glassworks_integrated.gd" },
        @{ Name = "test_royal_icehouses_integrated"; Script = "res://livelihoods/icehouses/tests/test_royal_icehouses_integrated.gd" },
        @{ Name = "test_hydropower_mills_integrated"; Script = "res://livelihoods/mills/tests/test_hydropower_mills_integrated.gd" },
        @{ Name = "test_mining_foundry_integrated"; Script = "res://livelihoods/mining/tests/test_mining_foundry_integrated.gd" },
        @{ Name = "test_botanical_orangeries_integrated"; Script = "res://livelihoods/orangeries/tests/test_botanical_orangeries_integrated.gd" },
        @{ Name = "test_polder_dykes_integrated"; Script = "res://livelihoods/polders/tests/test_polder_dykes_integrated.gd" },
        @{ Name = "test_saltworks_fishery_integrated"; Script = "res://livelihoods/saltworks/tests/test_saltworks_fishery_integrated.gd" },
        @{ Name = "test_stables_falconry_integrated"; Script = "res://livelihoods/stables/tests/test_stables_falconry_integrated.gd" },
        @{ Name = "test_m11_livelihoods_integrated"; Script = "res://livelihoods/tests/test_m11_livelihoods_integrated.gd" },
        @{ Name = "test_register_ops_order"; Script = "res://livelihoods/tests/test_register_ops_order.gd" },
        @{ Name = "test_textiles_sumptuary_integrated"; Script = "res://livelihoods/textiles/tests/test_textiles_sumptuary_integrated.gd" },
        @{ Name = "test_viticulture_integrated"; Script = "res://livelihoods/viticulture/tests/test_viticulture_integrated.gd" },
        @{ Name = "test_arcane_academy_integrated"; Script = "res://magic/academy/tests/test_arcane_academy_integrated.gd" },
        @{ Name = "test_door_burn"; Script = "res://magic/tests/test_door_burn.gd" },
        @{ Name = "test_m9_magic_combat_integrated"; Script = "res://magic/tests/test_m9_magic_combat_integrated.gd" },
        @{ Name = "test_attribution"; Script = "res://matter/tests/test_attribution.gd" },
        @{ Name = "test_r104_materials"; Script = "res://matter/tests/test_r104_materials.gd" },
        @{ Name = "test_boss_encounters_integrated"; Script = "res://monsters/bosses/tests/test_boss_encounters_integrated.gd" },
        @{ Name = "test_wildlife_ecology_integrated"; Script = "res://monsters/ecology/tests/test_wildlife_ecology_integrated.gd" },
        @{ Name = "test_bestiary_integrated"; Script = "res://monsters/tests/test_bestiary_integrated.gd" },
        @{ Name = "test_monster_forms"; Script = "res://monsters/tests/test_monster_forms.gd" },
        @{ Name = "test_saddle_fight"; Script = "res://mounts/tests/test_saddle_fight.gd" },
        @{ Name = "test_coop_net_integrated"; Script = "res://net/tests/test_coop_net_integrated.gd" },
        @{ Name = "test_bubble_npc_ai_integrated"; Script = "res://people/ai/tests/test_bubble_npc_ai_integrated.gd" },
        @{ Name = "test_character_creator"; Script = "res://people/creator/tests/test_character_creator.gd" },
        @{ Name = "test_hero_look"; Script = "res://people/creator/tests/test_hero_look.gd" },
        @{ Name = "test_intrigue_integrated"; Script = "res://people/intrigue/tests/test_intrigue_integrated.gd" },
        @{ Name = "test_plague_medicine_integrated"; Script = "res://people/medicine/tests/test_plague_medicine_integrated.gd" },
        @{ Name = "test_notables_integrated"; Script = "res://people/notables/tests/test_notables_integrated.gd" },
        @{ Name = "test_companion_retinue_integrated"; Script = "res://people/retinue/tests/test_companion_retinue_integrated.gd" },
        @{ Name = "test_opening_g32_scene_gate"; Script = "res://people/tests/test_opening_g32_scene_gate.gd" },
        @{ Name = "test_presenter"; Script = "res://people/tests/test_presenter.gd" },
        @{ Name = "test_rng"; Script = "res://people/tests/test_rng.gd" },
        @{ Name = "test_traits"; Script = "res://people/tests/test_traits.gd" },
        @{ Name = "test_underworld_heists_integrated"; Script = "res://people/underworld/tests/test_underworld_heists_integrated.gd" },
        @{ Name = "test_cadastral_domesday_integrated"; Script = "res://politics/cadastral/tests/test_cadastral_domesday_integrated.gd" },
        @{ Name = "test_noble_dynasties_integrated"; Script = "res://politics/dynasties/tests/test_noble_dynasties_integrated.gd" },
        @{ Name = "test_royal_assize_integrated"; Script = "res://politics/judiciary/tests/test_royal_assize_integrated.gd" },
        @{ Name = "test_post_m14_world_systems"; Script = "res://post_m14/tests/test_post_m14_world_systems.gd" },
        @{ Name = "test_m7_progression_integrated"; Script = "res://progression/tests/test_m7_progression_integrated.gd" },
        @{ Name = "test_dynamic_quests"; Script = "res://quests/dynamic/tests/test_dynamic_quests.gd" },
        @{ Name = "test_emergent_contracts_integrated"; Script = "res://quests/emergent/tests/test_emergent_contracts_integrated.gd" },
        @{ Name = "test_quests_integrated"; Script = "res://quests/tests/test_quests_integrated.gd" },
        @{ Name = "test_ripples_headless"; Script = "res://rendering/water/tests/test_ripples_headless.gd" },
        @{ Name = "test_body_rules"; Script = "res://rig/figure/tests/test_body_rules.gd" },
        @{ Name = "test_elbows"; Script = "res://rig/figure/tests/test_elbows.gd" },
        @{ Name = "test_cover"; Script = "res://rig/figure/tests/test_cover.gd" },
        @{ Name = "test_culture_order"; Script = "res://rig/figure/tests/test_culture_order.gd" },
        @{ Name = "test_figure_bones"; Script = "res://rig/figure/tests/test_figure_bones.gd" },
        @{ Name = "test_figure_sculpt"; Script = "res://rig/figure/tests/test_figure_sculpt.gd" },
        @{ Name = "test_headgear"; Script = "res://rig/figure/tests/test_headgear.gd" },
        @{ Name = "test_skirts"; Script = "res://rig/figure/tests/test_skirts.gd" },
        @{ Name = "test_worker_readback"; Script = "res://rig/figure/tests/test_worker_readback.gd" },
        @{ Name = "test_worn_tools"; Script = "res://rig/figure/tests/test_worn_tools.gd" },
        @{ Name = "test_arm_clear"; Script = "res://rig/tests/test_arm_clear.gd" },
        @{ Name = "test_arms_worn"; Script = "res://rig/tests/test_arms_worn.gd" },
        @{ Name = "test_fp_ribbon"; Script = "res://rig/tests/test_fp_ribbon.gd" },
        @{ Name = "test_hand_grip"; Script = "res://rig/tests/test_hand_grip.gd" },
        @{ Name = "test_relaxed_no_cost"; Script = "res://rig/tests/test_relaxed_no_cost.gd" },
        @{ Name = "test_shoulder_attach"; Script = "res://rig/tests/test_shoulder_attach.gd" },
        @{ Name = "test_soles"; Script = "res://rig/tests/test_soles.gd" },
        @{ Name = "test_step_room"; Script = "res://rig/tests/test_step_room.gd" },
        @{ Name = "test_viewmodel_coverage"; Script = "res://rig/tests/test_viewmodel_coverage.gd" },
        @{ Name = "test_weapon_fit"; Script = "res://rig/tests/test_weapon_fit.gd" },
        @{ Name = "test_dungeon_puzzles_integrated"; Script = "res://scenes/dungeon/puzzles/tests/test_dungeon_puzzles_integrated.gd" },
        @{ Name = "test_dungeon_polish_integrated"; Script = "res://scenes/dungeon/tests/test_dungeon_polish_integrated.gd" },
        @{ Name = "test_vault_interior_cut"; Script = "res://scenes/dungeon/tests/test_vault_interior_cut.gd" },
        @{ Name = "test_hamlet_place_name"; Script = "res://scenes/hamlet/tests/test_hamlet_place_name.gd" },
        @{ Name = "test_followups"; Script = "res://scenes/inn/tests/test_followups.gd" },
        @{ Name = "test_inn_captions_prose"; Script = "res://scenes/inn/tests/test_inn_captions_prose.gd" },
        @{ Name = "test_inn_interact_pick"; Script = "res://scenes/inn/tests/test_inn_interact_pick.gd" },
        @{ Name = "test_stall_manned"; Script = "res://scenes/valley/tests/test_stall_manned.gd" },
        @{ Name = "test_valley_adaptive_music_backend"; Script = "res://scenes/valley/tests/test_valley_adaptive_music_backend.gd" },
        @{ Name = "test_valley_m9_spell_composer_backend"; Script = "res://scenes/valley/tests/test_valley_m9_spell_composer_backend.gd" },
        @{ Name = "test_lockpick_trap_stealth_integrated"; Script = "res://stealth/heists/tests/test_lockpick_trap_stealth_integrated.gd" },
        @{ Name = "test_leap_out"; Script = "res://surfaces/tests/test_leap_out.gd" },
        @{ Name = "test_m4_surfaces_and_dungeon"; Script = "res://surfaces/tests/test_m4_surfaces_and_dungeon.gd" },
        @{ Name = "test_swim_and_needs"; Script = "res://surfaces/tests/test_swim_and_needs.gd" },
        @{ Name = "test_tree_switch"; Script = "res://tests/motion/test_tree_switch.gd" },
        @{ Name = "test_first_calls"; Script = "res://tests/prod_perf/test_first_calls.gd" },
        @{ Name = "test_voxel_threads"; Script = "res://tests/prod_perf/test_voxel_threads.gd" },
        @{ Name = "test_full_world_integration"; Script = "res://tests/test_full_world_integration.gd" },
        @{ Name = "test_atlas_sheet"; Script = "res://tests/ui_review/test_atlas_sheet.gd" },
        @{ Name = "test_siege_journey"; Script = "res://tests/war/test_siege_journey.gd" },
        @{ Name = "test_playable_wave5_integrated"; Script = "res://tests/wave5/test_playable_wave5_integrated.gd" },
        @{ Name = "test_l10n_runtime_bridge"; Script = "res://tests/wave7_l10n/test_l10n_runtime_bridge.gd" },
        @{ Name = "test_m_council_save"; Script = "res://tests/world/test_m_council_save.gd" },
        @{ Name = "test_m_p5_day_slices"; Script = "res://tests/world/test_m_p5_day_slices.gd" },
        @{ Name = "test_quest_sync_place"; Script = "res://tests/world/test_quest_sync_place.gd" },
        @{ Name = "test_quest_slice"; Script = "res://tests/world/test_quest_slice.gd" },
        @{ Name = "test_ground_shortcuts"; Script = "res://tests/world/test_ground_shortcuts.gd" },
        @{ Name = "test_kept_news_and_fairs"; Script = "res://tests/world/test_kept_news_and_fairs.gd" },
        @{ Name = "test_read_once"; Script = "res://tests/world/test_read_once.gd" },
        @{ Name = "test_places_after_digging"; Script = "res://tests/world/test_places_after_digging.gd" },
        @{ Name = "test_land_words_once"; Script = "res://tests/world/test_land_words_once.gd" },
    @{ Name = "test_place_shortcuts"; Script = "res://tests/world/test_place_shortcuts.gd" },
        @{ Name = "test_brawl_cost"; Script = "res://tests/world/test_brawl_cost.gd" },
        @{ Name = "test_swing_cost"; Script = "res://tests/world/test_swing_cost.gd" },
        @{ Name = "test_steampunk_theme_pack"; Script = "res://themes/steampunk/tests/test_steampunk_theme_pack.gd" },
        @{ Name = "test_alpine_hospice_integrated"; Script = "res://travel/alpine/tests/test_alpine_hospice_integrated.gd" },
        @{ Name = "test_market_auctions_integrated"; Script = "res://travel/auctions/tests/test_market_auctions_integrated.gd" },
        @{ Name = "test_campcraft_hearth_integrated"; Script = "res://travel/campcraft/tests/test_campcraft_hearth_integrated.gd" },
        @{ Name = "test_canal_locks_integrated"; Script = "res://travel/canals/tests/test_canal_locks_integrated.gd" },
        @{ Name = "test_caravanserai_integrated"; Script = "res://travel/caravanserai/tests/test_caravanserai_integrated.gd" },
        @{ Name = "test_cartography_integrated"; Script = "res://travel/cartography/tests/test_cartography_integrated.gd" },
        @{ Name = "test_road_encounters_integrated"; Script = "res://travel/encounters/tests/test_road_encounters_integrated.gd" },
        @{ Name = "test_wilderness_expeditions_integrated"; Script = "res://travel/expeditions/tests/test_wilderness_expeditions_integrated.gd" },
        @{ Name = "test_horsemanship_stables_integrated"; Script = "res://travel/horsemanship/tests/test_horsemanship_stables_integrated.gd" },
        @{ Name = "test_post_roads_integrated"; Script = "res://travel/postroads/tests/test_post_roads_integrated.gd" },
        @{ Name = "test_signal_relay_integrated"; Script = "res://travel/signals/tests/test_signal_relay_integrated.gd" },
        @{ Name = "test_m8_integrated"; Script = "res://travel/tests/test_m8_integrated.gd" },
        @{ Name = "test_world_codex_integrated"; Script = "res://ui/codex/tests/test_world_codex_integrated.gd" },
        @{ Name = "test_extra_screens"; Script = "res://ui/screens/tests/test_extra_screens.gd" },
        @{ Name = "test_player_screens"; Script = "res://ui/screens/tests/test_player_screens.gd" },
        @{ Name = "test_m7_screens"; Script = "res://ui/screens_m7/tests/test_m7_screens.gd" },
        @{ Name = "test_ui_strings"; Script = "res://ui/strings/tests/test_ui_strings.gd" },
        @{ Name = "test_arrival_card"; Script = "res://ui/tests/test_arrival_card.gd" },
        @{ Name = "test_calendar_and_console"; Script = "res://ui/tests/test_calendar_and_console.gd" },
        @{ Name = "test_ten_screens_host"; Script = "res://ui/tests/test_ten_screens_host.gd" },
        @{ Name = "test_ui_review_kit"; Script = "res://ui/tests/test_ui_review_kit.gd" },
        @{ Name = "test_archaeology_integrated"; Script = "res://world/archaeology/tests/test_archaeology_integrated.gd" },
        @{ Name = "test_astronomy_omens_integrated"; Script = "res://world/astronomy/tests/test_astronomy_omens_integrated.gd" },
        @{ Name = "test_thermal_bathhouses_integrated"; Script = "res://world/baths/tests/test_thermal_bathhouses_integrated.gd" },
        @{ Name = "test_botany_herbalism_integrated"; Script = "res://world/botany/tests/test_botany_herbalism_integrated.gd" },
        @{ Name = "test_stone_bridges_integrated"; Script = "res://world/bridges/tests/test_stone_bridges_integrated.gd" },
        @{ Name = "test_canopy_fade"; Script = "res://world/canopy/tests/test_canopy_fade.gd" },
        @{ Name = "test_caravans_integrated"; Script = "res://world/caravans/tests/test_caravans_integrated.gd" },
        @{ Name = "test_cathedral_megaproject_integrated"; Script = "res://world/cathedrals/tests/test_cathedral_megaproject_integrated.gd" },
        @{ Name = "test_barrow_halls"; Script = "res://world/dungeons/tests/test_barrow_halls.gd" },
        @{ Name = "test_barrow_ways_round"; Script = "res://world/dungeons/tests/test_barrow_ways_round.gd" },
        @{ Name = "test_dungeon_roster"; Script = "res://world/dungeons/tests/test_dungeon_roster.gd" },
        @{ Name = "test_m5_dungeons_integrated"; Script = "res://world/dungeons/tests/test_m5_dungeons_integrated.gd" },
        @{ Name = "test_fauna_ecology_integrated"; Script = "res://world/fauna/tests/test_fauna_ecology_integrated.gd" },
        @{ Name = "test_festivals_integrated"; Script = "res://world/festivals/tests/test_festivals_integrated.gd" },
        @{ Name = "test_heraldry_atlas_integrated"; Script = "res://world/heraldry/tests/test_heraldry_atlas_integrated.gd" },
        @{ Name = "test_interior_kits_integrated"; Script = "res://world/interiors/tests/test_interior_kits_integrated.gd" },
        @{ Name = "test_m12_landplan_integrated"; Script = "res://world/land_plan/tests/test_m12_landplan_integrated.gd" },
        @{ Name = "test_libraries_press_integrated"; Script = "res://world/libraries/tests/test_libraries_press_integrated.gd" },
        @{ Name = "test_maritime_shipping_integrated"; Script = "res://world/maritime/tests/test_maritime_shipping_integrated.gd" },
        @{ Name = "test_royal_menagerie_integrated"; Script = "res://world/menagerie/tests/test_royal_menagerie_integrated.gd" },
        @{ Name = "test_monastic_abbeys_integrated"; Script = "res://world/monasteries/tests/test_monastic_abbeys_integrated.gd" },
        @{ Name = "test_pageant_fireworks_integrated"; Script = "res://world/pageants/tests/test_pageant_fireworks_integrated.gd" },
        @{ Name = "test_backlog_pois_integrated"; Script = "res://world/pois/tests/test_backlog_pois_integrated.gd" },
        @{ Name = "test_shipwreck_salvage_integrated"; Script = "res://world/salvage/tests/test_shipwreck_salvage_integrated.gd" },
        @{ Name = "test_shipyards_armada_integrated"; Script = "res://world/shipyards/tests/test_shipyards_armada_integrated.gd" },
        @{ Name = "test_terrain_streamer_integrated"; Script = "res://world/streaming/tests/test_terrain_streamer_integrated.gd" },
        @{ Name = "test_m12_craft_civic_integrated"; Script = "res://world/structures/tests/test_m12_craft_civic_integrated.gd" },
        @{ Name = "test_m12_grand_sacred_integrated"; Script = "res://world/structures/tests/test_m12_grand_sacred_integrated.gd" },
        @{ Name = "test_m5_structures_integrated"; Script = "res://world/structures/tests/test_m5_structures_integrated.gd" },
        @{ Name = "test_m7_structures_integrated"; Script = "res://world/structures/tests/test_m7_structures_integrated.gd" },
        @{ Name = "test_m8_city_structures_integrated"; Script = "res://world/structures/tests/test_m8_city_structures_integrated.gd" },
        @{ Name = "test_m8_town_structures_integrated"; Script = "res://world/structures/tests/test_m8_town_structures_integrated.gd" },
        @{ Name = "test_travelling_troupes_integrated"; Script = "res://world/troupes/tests/test_travelling_troupes_integrated.gd" },
        @{ Name = "test_universities_integrated"; Script = "res://world/universities/tests/test_universities_integrated.gd" },
        @{ Name = "test_weather_climate_integrated"; Script = "res://world/weather/tests/test_weather_climate_integrated.gd" },
        # Cloud WE: a horse taken, ridden, saved and tied up again, saddlebags, a licence and a hunt, all by keys.
        @{ Name = "test_we_horse_keys"; Script = "res://scenes/valley/we/tests/test_we_horse_keys.gd" },
        @{ Name = "test_we_house_e2e"; Script = "res://tests/life/test_we_house_e2e.gd" },
        @{ Name = "test_we_sight_journey"; Script = "res://scenes/valley/tests/test_we_sight_journey.gd" },
        # Out of play (data/ui/out_of_play.json, docs/cloud/ct/LEDGER.md): their systems stay and so do their tests, outside the core list.
        @{ Name = "test_institutional_realm_hub"; Script = "res://world/institutions/tests/test_institutional_realm_hub.gd" },
        @{ Name = "test_realm_enterprise_hub"; Script = "res://world/enterprise/tests/test_realm_enterprise_hub.gd" },
        @{ Name = "test_realm_civic_martial_hub"; Script = "res://world/civic_martial/tests/test_realm_civic_martial_hub.gd" },
        @{ Name = "test_realm_artisans_hub"; Script = "res://world/artisans/tests/test_realm_artisans_hub.gd" },
        @{ Name = "test_realm_agrarian_hub"; Script = "res://world/agrarian/tests/test_realm_agrarian_hub.gd" },
        @{ Name = "test_realm_court_spectacle_hub"; Script = "res://world/court_spectacle/tests/test_realm_court_spectacle_hub.gd" },
        @{ Name = "test_m12_hub_world_ripples_e2e"; Script = "res://scenes/valley/tests/test_m12_hub_world_ripples_e2e.gd" },
        @{ Name = "test_election_campaign_sim"; Script = "res://politics/tests/test_election_campaign_sim.gd" },
        # Cloud CT (INBOX 15:55 ET): every button a player can see is pressed once in a real valley; any engine error line fails it (about ten minutes).
        @{ Name = "test_one_money_word"; Script = "res://tests/ui/test_one_money_word.gd" },
        @{ Name = "test_press_every_button"; Script = "res://tests/ui/test_press_every_button.gd" },
        @{ Name = "test_l10n_string_table"; Script = "res://tests/l10n/test_l10n_string_table.gd" },
        @{ Name = "test_ui_reskin"; Script = "res://scenes/inn/tests/test_ui_reskin.gd" },
        @{ Name = "test_m6_integrated"; Script = "res://scenes/menu/tests/test_m6_integrated.gd" },
        @{ Name = "test_hamlet_integration"; Script = "res://scenes/hamlet/tests/test_hamlet_integration.gd" },
        @{ Name = "test_valley_polish"; Script = "res://scenes/valley/tests/test_valley_polish.gd" },
        @{ Name = "test_save_behind_play"; Script = "res://core/tests/test_save_behind_play.gd" },
        @{ Name = "test_save_memory"; Script = "res://tests/saves/test_save_memory.gd" },
        @{ Name = "test_save_long_war"; Script = "res://tests/saves/test_save_long_war.gd" },
        @{ Name = "test_pages_after_load"; Script = "res://tests/saves/test_pages_after_load.gd" },
        @{ Name = "test_home_land"; Script = "res://tests/saves/test_home_land.gd" },
        @{ Name = "test_country_rim"; Script = "res://tests/saves/test_country_rim.gd" },
        @{ Name = "test_country_kept"; Script = "res://tests/saves/test_country_kept.gd" },
        @{ Name = "test_country_plants"; Script = "res://tests/saves/test_country_plants.gd" },
        @{ Name = "test_country_settings"; Script = "res://tests/saves/test_country_settings.gd" },
        @{ Name = "test_region_switch"; Script = "res://tests/saves/test_region_switch.gd" },
        @{ Name = "test_two_rooms"; Script = "res://tests/saves/test_two_rooms.gd" },
        @{ Name = "test_two_countries"; Script = "res://tests/saves/test_two_countries.gd" },
        @{ Name = "test_city_hours"; Script = "res://world/region/tests/test_city_hours.gd" },
        @{ Name = "test_hamlet_hours"; Script = "res://world/region/tests/test_hamlet_hours.gd" },
        @{ Name = "test_hamlet_day_e2e"; Script = "res://world/region/tests/test_hamlet_day_e2e.gd" },
        @{ Name = "test_region_switch_released"; Script = "res://tests/saves/test_region_switch_released.gd" },
        @{ Name = "test_owned_places"; Script = "res://tests/saves/test_owned_places.gd" },
        @{ Name = "test_valley_save_behind_play"; Script = "res://scenes/valley/tests/test_valley_save_behind_play.gd" },
        @{ Name = "test_quick_save_behind_play"; Script = "res://scenes/valley/tests/test_quick_save_behind_play.gd" },
        @{ Name = "test_overhaul_p1_ui_detox"; Script = "res://tests/test_overhaul_p1_ui_detox.gd" },
        @{ Name = "test_overhaul_p2_perf_and_viewmodel"; Script = "res://polish/tests/test_overhaul_p2_perf_and_viewmodel.gd" },
        @{ Name = "test_live_play_fixes_a"; Script = "res://tests/test_live_play_fixes_a.gd" },
        @{ Name = "test_live_play_fixes_b"; Script = "res://tests/test_live_play_fixes_b.gd" },
        @{ Name = "test_m14_ship_quality"; Script = "res://polish/tests/test_m14_ship_quality.gd" },
        # Cloud U part 6: the measured ride, 20 km in each of the six presets (about 30 min on Linux; bands in the test).
        @{ Name = "test_measured_ride"; Script = "res://tests/ride/test_measured_ride.gd" },
        # Cloud U: a region road ridden from one settlement to another (REALM_REGION=1), people met per km, traffic-off fault (about 4 min).
        @{ Name = "test_region_ride"; Script = "res://tests/roadlife/test_region_ride.gd" },
        # Cloud CT: thirty kinds in a planned city laid beside Belorgard, used door to door as a player, a save, a siege (about 30 min).
        @{ Name = "test_town_city_walk"; Script = "res://tests/townlife/test_town_city_walk.gd" },
        # Cloud CT towns (INBOX 11:05 ET): from New Journey with the country on (the suite sets REALM_REGION=1 and two rules), two towns and a village of other cultures by player commands: own keepers, told apart, quiet arrival, sleep, next day, quick save/load (about 12 min).
        @{ Name = "test_town_towns_journey"; Script = "res://tests/townlife/test_town_towns_journey.gd" },
        # Cloud CT: three towns of three peoples, a day each: every house of a trade has its keeper, its words and one thing to do (long: --timeout 5400).
        @{ Name = "test_town_home_country"; Script = "res://tests/townlife/test_town_home_country.gd" },
        @{ Name = "test_town_every_house"; Script = "res://tests/townlife/test_town_every_house.gd" },
        @{ Name = "test_town_near_places"; Script = "res://tests/townlife/test_town_near_places.gd" },
        # Cloud W: a country inn's bed by either of its two cards at one price, the morning, the bell, and why a shop is shut (about 5 min).
        @{ Name = "test_town_inn_bed"; Script = "res://tests/townlife/test_town_inn_bed.gd" },
        @{ Name = "test_town_pride_journey"; Script = "res://tests/townlife/test_town_pride_journey.gd" },
        @{ Name = "test_town_tables_live"; Script = "res://tests/townlife/test_town_tables_live.gd" },
        # Cloud CT days: a stranger lives three days in a country town by player commands; day 3 has what day 1 had not (about 15 to 25 minutes: run it with --timeout 2400).
        @{ Name = "test_town_three_days"; Script = "res://tests/townlife/test_town_three_days.gd" },
        # Cloud CT: two crisis matters lived over three days (unrest the Chronicle has by itself, a fire lit in it), and one whose crisis ends half way.
        @{ Name = "test_town_crisis_matters"; Script = "res://tests/townlife/test_town_crisis_matters.gd" },
        @{ Name = "test_town_crisis_unrest"; Script = "res://tests/townlife/test_town_crisis_unrest.gd" },
        # Cloud Y (G128): the same unrest, found on walking into the town: opened once, told by the first townsman, lived to its end (~20 min).
        @{ Name = "test_place_troubles_journey"; Script = "res://tests/wild/test_place_troubles_journey.gd" },
        # Cloud MQ (S32): the town's own work, taken and ended by one who follows the screen alone (about 5 min).
        @{ Name = "test_errands_by_screen"; Script = "res://tests/errands/test_errands_by_screen.gd" },
        # Cloud MQ (S32): three errands done by one who knows only the goal line: its deed, its place, its hour (about 10 min).
        @{ Name = "test_goal_deeds"; Script = "res://tests/stories/test_goal_deeds.gd" },
        # Cloud MQ (QA AUDIT_9): what sends a newcomer out: the road's last word, the board, the goal line, a small errand (about 15 min).
        @{ Name = "test_hamlet_board"; Script = "res://tests/hamlets/test_hamlet_board.gd" },
        # Cloud MQ: one hamlet's matter lived by keys from New Journey to a week after its end (about 20 min).
        @{ Name = "test_hamlet_play"; Script = "res://tests/hamlets/test_hamlet_play.gd" },
        # Cloud MQ: the villages that thank with a thing (a mantle, a knife, a bed for life), and the coin where it cannot be given (about 2 min).
        @{ Name = "test_hamlet_gifts"; Script = "res://tests/hamlets/test_hamlet_gifts.gd" },
        @{ Name = "test_hamlet_ever"; Script = "res://tests/hamlets/test_hamlet_ever.gd" },
        @{ Name = "test_hamlet_road"; Script = "res://tests/hamlets/test_hamlet_road.gd" },
        @{ Name = "test_place_troubles_journey_2"; Script = "res://tests/wild/test_place_troubles_journey_2.gd" },
        @{ Name = "test_town_crisis_over"; Script = "res://tests/townlife/test_town_crisis_over.gd" },
        @{ Name = "test_quickload_lets_go"; Script = "res://tests/townlife/test_quickload_lets_go.gd" },
        # Cloud CT join A: Royal Mint, Craft Guilds, Market Auctions, Plague Medicine, Academy + Universities rules as acts at five businesses, by player commands.
        @{ Name = "test_town_joins_a"; Script = "res://tests/townlife/test_town_joins_a.gd" },
        # Cloud CT joins B: the library, theatre, arena, bathhouse and brewery's acts joined from five old sims, from New Journey by player commands.
        @{ Name = "test_town_joins_b"; Script = "res://tests/townlife/test_town_joins_b.gd" },
        # AI track: the whole valley (about a minute each) and the five-minute soak with a fight in it.
        # Motion: everybody who walks, measured as drawn, at 30, 60 and 144 fps (starts itself once a rate; about 6 minutes).
        @{ Name = "test_walk_smooth"; Script = "res://tests/motion/test_walk_smooth.gd" },
        @{ Name = "test_valley_life"; Script = "res://ai/tests/test_valley_life.gd" },
        @{ Name = "test_overhaul_p6b_live_combat"; Script = "res://scenes/valley/tests/test_overhaul_p6b_live_combat.gd" },
        @{ Name = "test_valley_soak"; Script = "res://ai/tests/test_valley_soak.gd" },
        @{ Name = "test_room_sight"; Script = "res://ai/tests/test_room_sight.gd" },
        # WS8: the live valley's dungeon combat hooks (boots the whole valley, about two minutes on Linux).
        @{ Name = "test_living_valley_integrated"; Script = "res://scenes/valley/tests/test_living_valley_integrated.gd" },
        @{ Name = "test_ws8_valley_dungeon_combat"; Script = "res://scenes/valley/tests/test_ws8_valley_dungeon_combat.gd" },
        # WS8b: a live arrow in the crypt and Continue after a fight, on the live valley (two boots, about a minute).
        @{ Name = "test_way_back"; Script = "res://world/dungeons/tests/test_way_back.gd" },
        @{ Name = "test_barrow_end"; Script = "res://scenes/valley/tests/test_barrow_end.gd" },
        @{ Name = "test_site_ladders"; Script = "res://scenes/valley/tests/test_site_ladders.gd" },
        @{ Name = "test_ladder_in_play"; Script = "res://scenes/valley/tests/test_ladder_in_play.gd" },
        @{ Name = "test_dungeon_watch"; Script = "res://world/dungeons/tests/test_dungeon_watch.gd" },
        @{ Name = "test_barrow_mouth"; Script = "res://scenes/valley/tests/test_barrow_mouth.gd" },
        @{ Name = "test_ws8b_valley_barrow"; Script = "res://scenes/valley/tests/test_ws8b_valley_barrow.gd" },
        @{ Name = "test_barrow_keeps_him"; Script = "res://scenes/valley/tests/test_barrow_keeps_him.gd" },
        # WS8: the Sunken Vault scene mounts the shared WorldHudOrchestrator (generates the vault, about 40 s).
        @{ Name = "test_ws8_vault_hud"; Script = "res://scenes/dungeon/tests/test_ws8_vault_hud.gd" },
        # Cloud SP: the depth gauge's planted faults in the walked valley (one boot, two weeks lived; about 5 minutes).
        @{ Name = "test_gauge_depth"; Script = "res://tests/gauges/test_gauge_depth.gd" },
        # valley-crash: 10 valley loads/frees, 3 craft jobs, 100 adversarial craft rounds, 3000 race rounds (~15 min).
        @{ Name = "test_valley_load_stress_long"; Script = "res://tests/world/test_valley_load_stress_long.gd" },
        @{ Name = "test_country_year"; Script = "res://tests/country/test_country_year.gd" },
        @{ Name = "test_biome_looks"; Script = "res://world/region/tests/test_biome_looks.gd" },
        @{ Name = "test_country_ahead"; Script = "res://world/region/tests/test_country_ahead.gd" },
        @{ Name = "test_far_water"; Script = "res://world/region/tests/test_far_water.gd" },
        @{ Name = "test_far_words"; Script = "res://world/region/tests/test_far_words.gd" },
        @{ Name = "test_finished_houses"; Script = "res://world/region/tests/test_finished_houses.gd" },
        @{ Name = "test_first_look"; Script = "res://tests/world/test_first_look.gd" },
        @{ Name = "test_gate_roads_clear"; Script = "res://world/region/tests/test_gate_roads_clear.gd" },
        @{ Name = "test_home_roads_ridden"; Script = "res://tests/world/test_home_roads_ridden.gd" },
        @{ Name = "test_houses_ahead"; Script = "res://world/region/tests/test_houses_ahead.gd" },
        @{ Name = "test_riding_growers"; Script = "res://world/region/tests/test_riding_growers.gd" },
        @{ Name = "test_land_of"; Script = "res://world/region/tests/test_land_of.gd" },
        @{ Name = "test_region_callers"; Script = "res://world/region/tests/test_region_callers.gd" },
        @{ Name = "test_region_far"; Script = "res://world/region/tests/test_region_far.gd" },
        @{ Name = "test_region_landforms"; Script = "res://world/region/tests/test_region_landforms.gd" },
        @{ Name = "test_region_lay"; Script = "res://world/region/tests/test_region_lay.gd" },
        @{ Name = "test_region_places"; Script = "res://world/region/tests/test_region_places.gd" },
        @{ Name = "test_region_readers"; Script = "res://world/region/tests/test_region_readers.gd" },
        @{ Name = "test_region_sites"; Script = "res://world/region/tests/test_region_sites.gd" },
        @{ Name = "test_settlement_planner"; Script = "res://world/settlement/tests/test_settlement_planner.gd" },
        @{ Name = "test_settlement_tiers"; Script = "res://world/settlement/tests/test_settlement_tiers.gd" },
        @{ Name = "test_town_variants"; Script = "res://world/region/tests/test_town_variants.gd" },
        @{ Name = "test_wide_country"; Script = "res://world/region/tests/test_wide_country.gd" },
        @{ Name = "test_wide_far"; Script = "res://world/region/tests/test_wide_far.gd" },
        @{ Name = "test_wide_journey"; Script = "res://world/region/tests/test_wide_journey.gd" },
        @{ Name = "test_wide_places"; Script = "res://world/region/tests/test_wide_places.gd" },
        @{ Name = "test_border_walk"; Script = "res://world/region/tests/test_border_walk.gd" },
        @{ Name = "test_flagon_first_minute"; Script = "res://tests/world/test_flagon_first_minute.gd" },
        @{ Name = "test_herds_unseen"; Script = "res://ai/tests/test_herds_unseen.gd" },
        @{ Name = "test_house_room"; Script = "res://world/settlement/tests/test_house_room.gd" },
        @{ Name = "test_items_valley_live"; Script = "res://items/tests/test_items_valley_live.gd" },
        @{ Name = "test_land_haze"; Script = "res://world/region/tests/test_land_haze.gd" },
        @{ Name = "test_m_battle_live"; Script = "res://scenes/valley/tests/test_m_battle_live.gd" },
        @{ Name = "test_muted_music"; Script = "res://tests/prod_perf/test_muted_music.gd" },
        @{ Name = "test_no_read_back"; Script = "res://world/region/tests/test_no_read_back.gd" },
        @{ Name = "test_overhaul_p3_pbr_foliage"; Script = "res://world/foliage/tests/test_overhaul_p3_pbr_foliage.gd" },
        @{ Name = "test_p5_rank_manor_scene"; Script = "res://scenes/valley/tests/test_p5_rank_manor_scene.gd" },
        @{ Name = "test_pack_rules"; Script = "res://world/dungeons/tests/test_pack_rules.gd" },
        @{ Name = "test_player_words"; Script = "res://tests/ui/test_player_words.gd" },
        @{ Name = "test_region_close"; Script = "res://world/region/tests/test_region_close.gd" },
        @{ Name = "test_region_lands"; Script = "res://world/region/tests/test_region_lands.gd" },
        @{ Name = "test_roadside"; Script = "res://world/region/tests/test_roadside.gd" },
        @{ Name = "test_settlement_animals"; Script = "res://world/settlement/tests/test_settlement_animals.gd" },
        @{ Name = "test_settlement_build"; Script = "res://world/settlement/tests/test_settlement_build.gd" },
        @{ Name = "test_settlement_dress"; Script = "res://world/settlement/dress/tests/test_settlement_dress.gd" },
        @{ Name = "test_settlement_looks"; Script = "res://world/settlement/tests/test_settlement_looks.gd" },
        @{ Name = "test_settlement_placement"; Script = "res://world/settlement/tests/test_settlement_placement.gd" },
        @{ Name = "test_settlement_places"; Script = "res://world/settlement/tests/test_settlement_places.gd" },
        @{ Name = "test_settlement_services"; Script = "res://world/settlement/tests/test_settlement_services.gd" },
        @{ Name = "test_site_dungeon_plan"; Script = "res://world/dungeons/tests/test_site_dungeon_plan.gd" },
        @{ Name = "test_site_dungeon_story"; Script = "res://world/dungeons/tests/test_site_dungeon_story.gd" },
        @{ Name = "test_way_floor"; Script = "res://world/region/tests/test_way_floor.gd" },
        @{ Name = "test_weather_carry"; Script = "res://world/region/tests/test_weather_carry.gd" },
        @{ Name = "test_another_ground"; Script = "res://tests/saves/test_another_ground.gd" },
        @{ Name = "test_cave_plants"; Script = "res://world/nature/tests/test_cave_plants.gd" },
        @{ Name = "test_directional_live"; Script = "res://combat/tests/test_directional_live.gd" },
        @{ Name = "test_dry_after_water"; Script = "res://tests/world/test_dry_after_water.gd" },
        @{ Name = "test_every_place_stands"; Script = "res://tests/saves/test_every_place_stands.gd" },
        @{ Name = "test_every_place_stands_b"; Script = "res://tests/saves/test_every_place_stands_b.gd" },
        @{ Name = "test_every_place_stands_c"; Script = "res://tests/saves/test_every_place_stands_c.gd" },
        @{ Name = "test_home_land_climate"; Script = "res://tests/saves/test_home_land_climate.gd" },
        @{ Name = "test_house_entries"; Script = "res://world/settlement/tests/test_house_entries.gd" },
        @{ Name = "test_kept_ground"; Script = "res://tests/saves/test_kept_ground.gd" },
        @{ Name = "test_launcher"; Script = "res://scenes/tests/test_launcher.gd" },
        @{ Name = "test_m_manor_live"; Script = "res://tests/world/test_m_manor_live.gd" },
        @{ Name = "test_m_realm_watch_valley"; Script = "res://tests/world/test_m_realm_watch_valley.gd" },
        @{ Name = "test_nature"; Script = "res://world/nature/tests/test_nature.gd" },
        @{ Name = "test_over_the_way"; Script = "res://tests/world/test_over_the_way.gd" },
        @{ Name = "test_playable_wave3_wiring"; Script = "res://tests/test_playable_wave3_wiring.gd" },
        @{ Name = "test_region_stream_cost"; Script = "res://world/region/tests/test_region_stream_cost.gd" },
        @{ Name = "test_region_valley_build"; Script = "res://world/region/tests/test_region_valley_build.gd" },
        @{ Name = "test_settlement_reasons"; Script = "res://world/settlement/tests/test_settlement_reasons.gd" },
        @{ Name = "test_shoulder_closed"; Script = "res://rig/tests/test_shoulder_closed.gd" },
        @{ Name = "test_shut_leaf"; Script = "res://world/dungeons/tests/test_shut_leaf.gd" },
        @{ Name = "test_structure_registry_132"; Script = "res://world/structures/tests/test_structure_registry_132.gd" },
        @{ Name = "test_two_journeys"; Script = "res://tests/saves/test_two_journeys.gd" },
        @{ Name = "test_unified_m9_m14_playable"; Script = "res://tests/test_unified_m9_m14_playable.gd" },
        @{ Name = "test_valley_grounding"; Script = "res://tests/world/test_valley_grounding.gd" },
        @{ Name = "test_valley_m7_craft_property_faction_e2e"; Script = "res://scenes/valley/tests/test_valley_m7_craft_property_faction_e2e.gd" },
        @{ Name = "test_wave7_dungeon_reliquary"; Script = "res://tests/wave7_dungeon/test_wave7_dungeon_reliquary.gd" },
        @{ Name = "test_wave7_valley_stations"; Script = "res://tests/wave7_valley/test_wave7_valley_stations.gd" },
        @{ Name = "test_wave8_hud_perf_l10n"; Script = "res://tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd" },
        @{ Name = "test_wave8_valley_encounters"; Script = "res://tests/wave8_encounters/test_wave8_valley_encounters.gd" },
        @{ Name = "test_wave9_wilderness_sites"; Script = "res://tests/wave9_wilderness/test_wave9_wilderness_sites.gd" },
        # Out of every water: every reachable bank by a man in cloth and in plate, as a player steers him (planted: walls, a pier, no jump; about 28 min on a shared box: give --timeout 2400).
        @{ Name = "test_out_of_the_water"; Script = "res://tests/world/test_out_of_the_water.gd" },
        @{ Name = "test_wave9_realm_travel"; Script = "res://tests/wave9_realm_travel/test_wave9_realm_travel.gd" },
        @{ Name = "test_barrow_no_standstill"; Script = "res://scenes/valley/tests/test_barrow_no_standstill.gd" },
        @{ Name = "test_camp_ground"; Script = "res://scenes/valley/tests/test_camp_ground.gd" },
        @{ Name = "test_country_holds"; Script = "res://world/region/tests/test_country_holds.gd" },
        @{ Name = "test_culture_forms"; Script = "res://world/structures/tests/test_culture_forms.gd" },
        @{ Name = "test_knobs"; Script = "res://scenes/inn/tests/test_knobs.gd" },
        @{ Name = "test_m4_structures_in_game"; Script = "res://world/structures/tests/test_m4_structures_in_game.gd" },
        @{ Name = "test_m_deeds_live"; Script = "res://scenes/valley/tests/test_m_deeds_live.gd" },
        @{ Name = "test_m_economy_live"; Script = "res://tests/world/test_m_economy_live.gd" },
        @{ Name = "test_m_rank_verbs_live"; Script = "res://tests/world/test_m_rank_verbs_live.gd" },
        @{ Name = "test_m_warband_live"; Script = "res://scenes/valley/tests/test_m_warband_live.gd" },
        @{ Name = "test_playable_wave2_wiring"; Script = "res://tests/test_playable_wave2_wiring.gd" },
        @{ Name = "test_region_line"; Script = "res://world/region/tests/test_region_line.gd" },
        @{ Name = "test_region_sweep"; Script = "res://world/region/tests/test_region_sweep.gd" },
        @{ Name = "test_settle_drain"; Script = "res://scenes/inn/tests/test_settle_drain.gd" },
        @{ Name = "test_stop_and_ask"; Script = "res://tests/laws/test_stop_and_ask.gd" },
        @{ Name = "test_tree_stock"; Script = "res://world/nature/tests/test_tree_stock.gd" },
        @{ Name = "test_valley_interact_pick"; Script = "res://scenes/valley/tests/test_valley_interact_pick.gd" },
        @{ Name = "test_key_by_the_look"; Script = "res://scenes/valley/tests/test_key_by_the_look.gd" },
        @{ Name = "test_valley_m8_m11_world_depth_e2e"; Script = "res://scenes/valley/tests/test_valley_m8_m11_world_depth_e2e.gd" },
        @{ Name = "test_wave10_inn_tales"; Script = "res://tests/wave10_inn_tales/test_wave10_inn_tales.gd" },
        @{ Name = "test_wave7_hamlet_stations"; Script = "res://tests/wave7_hamlet/test_wave7_hamlet_stations.gd" },
        @{ Name = "test_wave8_dungeon_hazards"; Script = "res://tests/wave8_dungeon_hazards/test_wave8_dungeon_hazards.gd" },
        @{ Name = "test_wave8_inn_activities"; Script = "res://tests/wave8_inn_activities/test_wave8_inn_activities.gd" },
        @{ Name = "test_wave9_hamlet_events"; Script = "res://tests/wave9_hamlet_events/test_wave9_hamlet_events.gd" },
        @{ Name = "test_playable_slice_release"; Script = "res://tests/slice_release/test_playable_slice_release.gd" },
        @{ Name = "test_playable_wave4_wiring"; Script = "res://tests/wave4/test_playable_wave4_wiring.gd" },
        @{ Name = "test_playable_world_wiring"; Script = "res://scenes/tests/test_playable_world_wiring.gd" },
        @{ Name = "test_region_entrances"; Script = "res://world/region/tests/test_region_entrances.gd" },
        @{ Name = "test_wave10_codex_and_guide"; Script = "res://tests/wave10_codex_guide/test_wave10_codex_and_guide.gd" },
        @{ Name = "test_wave10_dungeon_alcove"; Script = "res://tests/wave10_dungeon_alcove/test_wave10_dungeon_alcove.gd" },
        @{ Name = "test_region_safety"; Script = "res://world/region/tests/test_region_safety.gd" },
        @{ Name = "test_collision_stream_alone"; Script = "res://actors/player/tests/test_collision_stream_alone.gd" },
        @{ Name = "test_m2_ux_and_knobs"; Script = "res://scenes/inn/tests/test_m2_ux_and_knobs.gd" }
    )
}

$pythonChecks = @(
    @{ Name = "input_lint --strict-raw"; Args = @("-I", "-B", "tools/input_lint/input_lint.py", "--data", "data/input/actions.json", "--scan", "game", "--strict-raw") },
    @{ Name = "raw_rng_lint check"; Args = @("-I", "-B", "tools/determinism_lint/raw_rng_lint.py", "check") },
    @{ Name = "mouse_capture_lint check"; Args = @("-I", "-B", "tools/input_lint/mouse_capture_lint.py", "check") },
    @{ Name = "shortcut_clash_lint check"; Args = @("-I", "-B", "tools/input_lint/shortcut_clash_lint.py", "check") },
    @{ Name = "verify_release_readiness --strict"; Args = @("-I", "-B", "tools/release_pkg/verify_release_readiness.py", "--root", ".", "--strict") }
)

Write-Host "=========================================================================="
Write-Host "REALMGDX HEADLESS GODOT + HYGIENE CI (profile=$Profile)"
Write-Host "Godot: $godot"
Write-Host "Repo:  $repoRoot"
Write-Host "=========================================================================="

# `-File` hands a comma list over as one string.
$Only = @($Only | ForEach-Object { $_ -split "," } | Where-Object { $_ })
if ($Only.Count -gt 0) {
    $known = @($godotSuites | ForEach-Object { $_.Name })
    $unknown = @($Only | Where-Object { $known -notcontains $_ })
    if ($unknown.Count -gt 0) {
        Write-Host "No such suite in profile ${Profile}: $($unknown -join ', ')"
        exit 2
    }
    $godotSuites = @($godotSuites | Where-Object { $Only -contains $_.Name })
}

$ciDir = Join-Path $repoRoot ".userdata\ci"
$ciLogs = Join-Path $ciDir "logs"

# The --fixed-fps a suite's own usage line asks for (a "##" line in its first 80 that names the file), as in the .sh.
function Get-SuiteFps {
    param([string]$Script)
    $file = Join-Path $gameDir ($Script -replace '^res://', '')
    if (-not (Test-Path -LiteralPath $file)) { return "" }
    $leaf = [regex]::Escape((Split-Path -Leaf $file))
    foreach ($line in @(Get-Content -LiteralPath $file -TotalCount 80 -Encoding UTF8)) {
        if ($line -match '^##' -and $line -match $leaf -and $line -match '--fixed-fps +([0-9]+)') { return $Matches[1] }
    }
    return ""
}

function Start-Suite {
    param($Suite, [int]$Worker, [string]$LogPath)
    $workerDir = Join-Path $ciDir "w$Worker"
    $tmp = Join-Path $workerDir "tmp"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $fps = Get-SuiteFps $Suite.Script
    $fixed = if ($fps) { "--fixed-fps $fps " } else { "" }
    $godotArgs = "--headless $fixed--path `"$gameDir`" --script $($Suite.Script)"
    if ($SlotWrapper) {
        $wrap = $SlotWrapper -replace "\\", "/"
        $cmd = "`"$BashExe`" `"$wrap`" -t $SuiteTimeout -- `"$($godot -replace '\\', '/')`" $godotArgs"
    } else {
        $cmd = "`"$godot`" $godotArgs"
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = "/d /s /c `"$cmd > `"$LogPath`" 2>&1`""
    $psi.WorkingDirectory = $repoRoot
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.EnvironmentVariables["APPDATA"] = $workerDir
    $psi.EnvironmentVariables["TEMP"] = $tmp
    $psi.EnvironmentVariables["TMP"] = $tmp
    $psi.EnvironmentVariables["GDRUN_KEEP_APPDATA"] = "1"
    return [System.Diagnostics.Process]::Start($psi)
}

# Runs $Suites on $Workers workers; returns one row per suite. Prints each suite's whole output as it ends.
function Invoke-SuitePool {
    param([object[]]$Suites, [int]$Workers, [string]$Tag)
    $queue = New-Object System.Collections.Generic.Queue[object]
    foreach ($s in $Suites) { $queue.Enqueue($s) }
    $rows = New-Object System.Collections.Generic.List[object]
    $running = @{}
    $stop = $false
    try {
        while ($queue.Count -gt 0 -or $running.Count -gt 0) {
            for ($w = 1; $w -le $Workers; $w++) {
                if ($stop -or $running.ContainsKey($w) -or $queue.Count -eq 0) { continue }
                $s = $queue.Dequeue()
                $log = Join-Path $ciLogs "$($s.Name)$Tag.log"
                $running[$w] = @{ Suite = $s; Log = $log; Proc = (Start-Suite -Suite $s -Worker $w -LogPath $log); Sw = [System.Diagnostics.Stopwatch]::StartNew() }
            }
            Start-Sleep -Milliseconds 200
            foreach ($w in @($running.Keys)) {
                $j = $running[$w]
                # Behind a slot wrapper the wait for a slot is not the suite's time: the wrapper keeps the limit.
                $late = (-not $SlotWrapper) -and $j.Sw.Elapsed.TotalSeconds -gt $SuiteTimeout
                if (-not $j.Proc.HasExited -and -not $late) { continue }
                if ($late) {
                    & taskkill.exe /F /T /PID $j.Proc.Id 2>$null | Out-Null
                    $j.Proc.WaitForExit()
                    $rc = 124
                } else {
                    $j.Proc.WaitForExit()
                    $rc = $j.Proc.ExitCode
                }
                $j.Sw.Stop()
                $running.Remove($w)
                $lines = @()
                if (Test-Path -LiteralPath $j.Log) { $lines = @(Get-Content -LiteralPath $j.Log -Encoding UTF8) }
                $errs = @($lines | Where-Object { $_ -match "^SCRIPT ERROR" }).Count
                $sec = [Math]::Round($j.Sw.Elapsed.TotalSeconds, 1)
                Write-Host ""
                Write-Host "== [GODOT] $($j.Suite.Name) ($($j.Suite.Script))"
                $lines | ForEach-Object { Write-Host $_ }
                Write-Host "== [END] $($j.Suite.Name) exit=$rc $($sec)s$(if ($late) { ' TIMEOUT' }) ($($queue.Count) waiting, $($running.Count) running)"
                $rows.Add([PSCustomObject]@{ Kind = "GODOT"; Name = $j.Suite.Name; Status = $(if ($rc -eq 0) { "PASS" } else { "FAIL" }); ExitCode = $rc; Seconds = $sec; ScriptErrors = $errs })
                if ($rc -ne 0 -and $FailFast) { $stop = $true; $queue.Clear() }
            }
        }
    } finally {
        foreach ($j in $running.Values) {
            if (-not $j.Proc.HasExited) { & taskkill.exe /F /T /PID $j.Proc.Id 2>$null | Out-Null }
        }
    }
    return $rows
}

$results = New-Object System.Collections.Generic.List[object]
$failed = 0
$totalSw = [System.Diagnostics.Stopwatch]::StartNew()

Push-Location $repoRoot
try {
    if (-not $SkipPython) {
        foreach ($c in $pythonChecks) {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Write-Host ""
            Write-Host "== [PY] $($c.Name)"
            & $PythonExe @($c.Args)
            $rc = $LASTEXITCODE
            $sw.Stop()
            $ok = ($rc -eq 0)
            if (-not $ok) { $failed++ }
            $results.Add([PSCustomObject]@{ Kind = "PY"; Name = $c.Name; Status = $(if ($ok) { "PASS" } else { "FAIL" }); ExitCode = $rc; Seconds = [Math]::Round($sw.Elapsed.TotalSeconds, 1); ScriptErrors = 0 })
            if (-not $ok -and $FailFast) { break }
        }
    }

    if ($Jobs -gt 1 -and -not ($FailFast -and $failed -gt 0)) {
        New-Item -ItemType Directory -Force -Path $ciLogs | Out-Null
        # The longest first (times of the last run), so that no long suite is left running alone at the end.
        $timesPath = Join-Path $ciDir "times.json"
        $times = @{}
        if (Test-Path -LiteralPath $timesPath) {
            try { (Get-Content -LiteralPath $timesPath -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $times[$_.Name] = [double]$_.Value } } catch { $times = @{} }
        }
        $order = @($godotSuites | Sort-Object -Property @{ Expression = { if ($times.ContainsKey($_.Name)) { $times[$_.Name] } else { 1e9 } }; Descending = $true })
        $rows = @(Invoke-SuitePool -Suites $order -Workers $Jobs -Tag "")
        # Behind a slot wrapper a suite's seconds hold its wait for a slot, so they say nothing about its length.
        if (-not $SlotWrapper) { foreach ($r in $rows) { if ($r.ExitCode -ne 124) { $times[$r.Name] = $r.Seconds } } }
        $times | ConvertTo-Json | Out-File -LiteralPath $timesPath -Encoding utf8
        $bad = @($rows | Where-Object { $_.Status -eq "FAIL" })
        if ($bad.Count -gt 0 -and -not $NoRetry -and -not $FailFast) {
            Write-Host ""
            Write-Host "== $($bad.Count) failed beside others; each again, alone: $(($bad | ForEach-Object { $_.Name }) -join ', ')"
            $names = @($bad | ForEach-Object { $_.Name })
            $again = @(Invoke-SuitePool -Suites @($godotSuites | Where-Object { $names -contains $_.Name }) -Workers 1 -Tag ".alone")
            foreach ($a in $again) {
                $first = $bad | Where-Object { $_.Name -eq $a.Name }
                if ($a.Status -eq "PASS") { $first.Status = "LOAD" } else { $first.ExitCode = $a.ExitCode }
            }
        }
        foreach ($r in $rows) {
            $results.Add($r)
            if ($r.Status -eq "FAIL") { $failed++ }
        }
        if ($rows.Count -ne $godotSuites.Count) {
            Write-Host "== $($godotSuites.Count - $rows.Count) suites did not run"
            if (-not $FailFast) { $failed++ }
        }
    } elseif (-not ($FailFast -and $failed -gt 0)) {
        foreach ($s in $godotSuites) {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            Write-Host ""
            Write-Host "== [GODOT] $($s.Name) ($($s.Script))"
            & $godot --headless --path $gameDir --script $s.Script
            $rc = $LASTEXITCODE
            $sw.Stop()
            $ok = ($rc -eq 0)
            if (-not $ok) { $failed++ }
            $results.Add([PSCustomObject]@{ Kind = "GODOT"; Name = $s.Name; Status = $(if ($ok) { "PASS" } else { "FAIL" }); ExitCode = $rc; Seconds = [Math]::Round($sw.Elapsed.TotalSeconds, 1) })
            if (-not $ok -and $FailFast) { break }
        }
    }
} finally {
    Pop-Location
}

$totalSw.Stop()
$passed = $results.Count - $failed

Write-Host ""
Write-Host "=========================================================================="
Write-Host "SUMMARY ($passed/$($results.Count) passed, $([Math]::Round($totalSw.Elapsed.TotalSeconds, 1)) s)"
Write-Host "=========================================================================="
$results | Format-Table -AutoSize
if ($Jobs -gt 1) {
    foreach ($st in @("FAIL", "LOAD")) {
        $names = @($results | Where-Object { $_.Status -eq $st } | ForEach-Object { $_.Name })
        if ($names.Count -gt 0) { Write-Host "$st ($($names.Count)): $($names -join ', ')" }
    }
}

if ($failed -gt 0) {
    exit 1
}
exit 0
