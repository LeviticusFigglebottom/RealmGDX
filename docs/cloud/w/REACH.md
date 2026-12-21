# W reach: from Title to war, sieges, travel, lordship and crafting

The player's path, by real input and prompts, from Title -> New Journey -> the walked valley (`game/scenes/valley/living_valley.tscn`,
booted by `game/scenes/launcher.tscn` through `MainMenu.launch_new_world()`), to each system of CLOUD_BRIEF_W. Each part keeps its own
detailed page with file:line references; this page is the index and the one-line verdict.

| Item | Part page | Branch | Verdict (reachable live / only a panel / missing) |
|---|---|---|---|
| 1. War band, wages, orders, morale; joining and tipping simulated wars | `reach/war.md` | `claude/cloud-w-war` | audit running |
| 2. Sieges in the walked world | `reach/war.md` | `claude/cloud-w-war` | audit running |
| 3. Travel: fast travel, encounters, news, caravans, banking, ferries | `reach/travel.md` | `claude/cloud-w-travel` | audit running |
| 4. Lord play: directives, levies, taxes, works, courts | `reach/travel.md` | `claude/cloud-w-travel` | audit running |
| 5. Crafting at real stations, three modes | `reach/craft.md` | `claude/cloud-w-craft` | audit running |

Words: *reachable live* = a player walking the valley after New Journey meets it through a place, person or prompt and an input
action; *only a panel* = it exists in a ledger/pause page or developer console but nothing in the world offers it; *missing* =
no player path at all (headless simulation only).
