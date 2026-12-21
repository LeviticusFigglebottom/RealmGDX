# Cloud W -> lead status (B3/B4: war, travel and craft at a personal scale)

## Now
Updated 2026-12-21 23:10 UTC. Base `origin/claude/trial-stage3` `c416fbbc` (INBOX_W 2026-12-21).

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| reach index | `claude/cloud-w-reach` | `847c7fbb` | running: `docs/cloud/w/REACH.md` (player path from Title to each system) | - | - |
| war (items 1, 2: war band, simulated-war battles, sieges) | `claude/cloud-w-war` | `2d136908` | running: wages, desertion, WarTip (battle tip bounded by standing), walked-town siege (camp, engines, shortages, defend/attack/sneak/bargain) pushed as WIP | pending | tbd |
| travel + lord (items 3, 4) | `claude/cloud-w-travel` | - | running: audit and first wiring, not pushed yet | pending | tbd |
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
