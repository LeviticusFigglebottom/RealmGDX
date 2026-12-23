# W reach: from Title to war, sieges, travel, lordship and crafting

The player's path, by real input and prompts, from Title -> New Journey -> the walked valley (`game/scenes/valley/living_valley.tscn`,
booted by `game/scenes/launcher.tscn` through `MainMenu.launch_new_world()`), to each system of CLOUD_BRIEF_W. Each part keeps its own
detailed page with file:line references; this page is the index and the one-line verdict.

| Item | Part page | Branch | Verdict (reachable live / only a panel / missing) |
|---|---|---|---|
| 1. War band, wages, orders, morale; joining and tipping simulated wars | `reach/war.md` | `claude/cloud-w-war` | **Reachable live.** Before W: hire, shout orders, morale/rout and "March with the levy" (a Chronicle battle opened round the player) were live; wages and any bound on the player's effect were missing. Now: daily wages from the one purse, unpaid -> morale falls and desertion, pay at the muster card; the battle's result sent to the Chronicle counts player-caused losses only up to a standing-scaled cap (`WarTip`). Missing: a muster-field prop; `warband_battle.gd` and mercenaries stay panel/command only |
| 2. Sieges in the walked world | `reach/war.md` | `claude/cloud-w-war` | **Reachable live by travel.** Before W: missing (notices only). Now: a besieged town reached by the atlas shows a camp, engines, breach rubble, dear food, thin stock, a shut stall from day 3, and defend/attack/sneak/bargain at the siege banner, saved. Missing: the answers cannot lift the Chronicle's siege itself (no op; session R's `sys_politics.cpp`); the start town is rarely besieged |
| 3. Travel: fast travel, encounters, news, caravans, banking, ferries | `reach/travel.md` | `claude/cloud-w-travel` | **Reachable live.** Before W: trips were a command and a panel. Now: the wayfarers' waystone card lists places (km, hours, risk); the trip runs the living clock, a rolled road encounter stands on the road (robbers, a caravan to escort or raid, the road watch, pilgrims, a broken cart), a News on Arrival card; a counting house table in the market (deposit, withdraw, letter of credit, loan, repay; default -> bounty and fine); a ferry at the fishing jetty. Missing: bodies for carters, watch and pilgrims; an encounter standing at save time is not restored; region on untested |
| 4. Lord play: directives, levies, taxes, works, courts | `reach/travel.md` | `claude/cloud-w-travel` | **Decrees reachable live** (as the town's ruler by take-over, at the war-council map table): tax -> crier's notice, stall prices +15%, grumbling; muster -> levy men on the green; walls -> a scaffold, then the finished wall. **Courts: in progress** (follow-up on `claude/cloud-w-travel`) |
| 5. Crafting at real stations, three modes | `reach/craft.md` | `claude/cloud-w-craft` | **Reachable live.** Before W: craft ops were panel/command only. Now: the smithy's forge, the Flagon's yard kitchen and the wise-woman's bench by `interact`; simple/standard/deep (`crafting.complexity`, simple when unset); materials matter; bounded sale exit; saved. Missing: exotic forges, buyers as real residents, Chronicle prices moving with sales |

Words: *reachable live* = a player walking the valley after New Journey meets it through a place, person or prompt and an input
action; *only a panel* = it exists in a ledger/pause page or developer console but nothing in the world offers it; *missing* =
no player path at all (headless simulation only).

All three parts are merged together on `claude/cloud-w-all` (the only conflict was the props table `tools/ai_props/aip_stations.py`
and its generated `data/ai/voxel_props.json`: both kept, re-exported).
