# Cloud W -> lead status (B3/B4: war, travel and craft at a personal scale)

## Now
Updated 2026-12-22 01:45 UTC. Base `origin/claude/trial-stage3` `c416fbbc` (INBOX_W 2026-12-21).

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| reach index | reach index | `claude/cloud-w-reach` | `a405f1ac` | done: `docs/cloud/w/REACH.md` verdicts per item; part pages `docs/cloud/w/reach/{war,travel,craft}.md` on the part branches | - | - |
| war (items 1, 2: war band, simulated-war battles, sieges) | `claude/cloud-w-war` | `8f92d090` | **READY**: daily wages out of the one purse (unpaid -> morale falls, desertion after 3 days; pay at the muster card); a Chronicle battle the player marches into is capped by standing (`WarTip`: player-caused enemy losses count up to min(0.4, 0.1 x standing) of the slice; over-cap wins go back undecided); a besieged town reached by atlas shows a camp (tents, palisade, trebuchet, ram, banner, breach rubble), dear food, thin stock, a shut stall from day 3, and four answers at the siege banner (defend, attack, sneak, bargain), saved. Tunables in data + host overrides (`player.warband_wage_mult`, `player.war_tip_mult`); no knob added (324). No chronicle change. Small edits: living_valley.gd 1 line, valley_session.gd 3, valley_surfaces.gd market closed reason, valley_economy_binding.gd 1. | `test_war_band_journey` 29/29 and `test_walked_siege_journey` 18/18 from New Journey (rerun by lead: same); planted faults caught (wages off 7 fails, cap off 1, shortage off 2); `test_m_warband_live` 40/40, `test_m_battle_live` 29/29 (expectation follows the cap, commented); data_tools 70/70; overhaul_checks 69; lints 0; 0 SCRIPT ERROR; full profile not run | `docs/cloud/w/reach/war.md` Photograph: seed 3 A Land at War, atlas to Ulobrook day 0, banner ~44 m east of the board at 10:00 and 18:00 (camp, rubble), siege card and shut market day 3; muster card wages/owed/pay; seed 7 March with the levy battle and its cap line. Camp shapes are placeholders (llvmpipe / NOT GPU-verified) |
| travel + lord (items 3, 4) | `claude/cloud-w-travel` | `f3bdce72` | item 3 **READY**: wayfarers' waystone card lists places (km, hours, road risk); the trip runs the living clock, then a road encounter stands on the road (robbers, caravan to escort or raid with Chronicle deeds and recorded prices, the road watch, pilgrims, broken cart); News on Arrival card; counting house table in the market (deposit, withdraw, letter of credit, loan, repay; default -> bounty + fine); ferry at the fishing jetty (fare, half the hours, shut at night and in storms). Item 4 running: decrees live (tax notice + stall prices +15% + grumbling; levy men on the green; wall scaffold then wall), courts in progress. No chronicle change. Small hooks in living_valley.gd, valley_pillar_hub.gd, valley_session.gd; 5 props in aip_stations.py | `test_w_travel_live` 22/22 (planted fault: interact hook removed -> 10 gates fail), `test_w_lord_live` 16/16 (planted fault owed); data_tools 70/70; overhaul_checks OK; lints 0 | `docs/cloud/w/reach/travel.md` section 4: waystone card; arrival at Wilimere's stone and the news card; road party (robbers, wagon, cart wreck); counting house ~(10, -31); ferry landing ~(-60, 23) by day and 21:00; tax notice ~(-16, -33); levy on the green; wall scaffold ~(-42, -48) |
| **all W merged** | `claude/cloud-w-all` | `6c5a0f78` | war + craft + travel merged; only conflict was the props table (`aip_stations.py`, its test list, generated `voxel_props.json`): both kept, re-exported (112 models, 0 errors) | on the merge: craft 38/38, siege 18/18, war band 29/29, travel 22/22, lord 16/16, m_warband_live 40/40, ws7_economy 57/57, grounded_props 62/62, data_tools 70/70, overhaul_checks OK; prop_collision 37/39 (the 2 WALK fails are on the untouched base too) | one branch to pull for every frame below |
| craft (item 5) | `claude/cloud-w-craft` | `651facb8` | **READY**: forge (smithy yard), yard kitchen and wise-woman's bench in Belorgard by `interact`; simple/standard/deep (knob `crafting.complexity`, simple when unset); materials from the purse and gathered goods, quality and material change worth; bounded sale (fair worth x town price 0.6-1.6 x glut >= 0.4, 3 sales/day/buyer, buyer purse); saved (`valley_craft`, SAVES row). No chronicle change. | `test_w_craft_live` 38/38 (from New Journey, player input only, planted fault caught; rerun by lead 38/38); data_tools 70/70; overhaul_checks 69/69; lints 0; neighbours green. Pre-existing on base, not from W: `test_waystone_stones` 35/37 (grand_guild_post), `test_prop_collision` WALK 2 | `docs/cloud/w/reach/craft.md` section 4: forge card at (23.2, 13.6) 18:30 vs farrier card 2.6 m away; deep card temperature line and swing bar at 1080p and 2560x1080; yard kitchen 09:00; bench 09:00 and 21:00; town board after two sales. Kitchen and bench are furniture assemblies: a hearth and a still model are owed |

## Log

### 2026-12-21 21:15 UTC
Started; no earlier STATUS_W. Linux toolchain (`tools/ci/cloud_linux_toolchain.sh`) building. Three parts run as parallel
subagents on their own worktrees; Godot runs on this 4-CPU container are capped at 2 at once. Nothing for the PC yet.

### 2026-12-21 22:25 UTC
Toolchain ready (Linux .so built, import OK, native smoke OK). War and craft parts pushing work in progress; not READY.
INBOX_W read at 21:15, 21:50 and 22:20: no new entries; `claude/overhaul-integration` has not moved.

### 2026-12-21 23:10 UTC
Craft READY at `651facb8` (contains `claude/overhaul-integration`; gates above). Still missing in craft: exotic forges (panel only,
need site tags), buyers are roles not residents, Chronicle prices do not move with sales (would need chronicle/), mining does not
feed the forge, the Crafting page's old `sell_crafted_item` stays unbounded (panel only). The lead confirmed the base's
`test_waystone_stones` 35/37 on untouched `trial-stage3`.

### 2026-12-22 00:05 UTC
War READY at `8f92d090` (lead fixed player pronouns to neutral in notes and the reach doc). Still missing in war: the siege
answers cannot lift or win the Chronicle's siege (no op; sieges belong to session R's `sys_politics.cpp`); the start town is
rarely besieged in 300-day soaks (3 worlds), so sieges are reached by travel; no muster-field prop for the realm's host;
`warband_battle.gd` and the mercenaries code are still not in the walked world. INBOX_W unchanged; integration not moved.

### 2026-12-22 01:45 UTC
Travel item 3 READY at `f3bdce72`; lord decrees live, courts running as a follow-up on the same branch. `claude/cloud-w-all`
merges the three parts and passes every W live test (numbers above). Seen on the travel run, not changed: a night at the Flagon
sometimes runs 32-38 hours (`sleep_until_morning` reads the sky's hour). INBOX_W unchanged; integration not moved.
