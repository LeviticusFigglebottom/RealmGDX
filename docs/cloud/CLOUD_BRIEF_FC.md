# Cloud session FC: the far city

**What the owner asked for:** the full slice with the open country. Its row 2 says: "Home to a far city without a frozen frame, an unseen wall or a house appearing before his eyes"; its gate is an hour's ride home, village, town, city and back, with numbers.

**What stands (QA, AUDIT_8 section 4, 24 December):** the country carries a rider 4.3 km without a stop. But it is 2 km wide, holds three hamlets, the farthest settlement is 989 m away by road, and every town and city is a line on a road post.

## Your work
1. **Read first:** `SLICE_PLAN.md` (sections 1 and 7), `docs/slice/region/PLAN_FORMAT.md`, `qa/AUDIT_8.md` section 4, `INBOX_FC.md` (worldgen writes there what exists, what limits the plan and which branch to stand on), `data/world/region_rules.json`, `game/world/region/region_planner.gd`, `region_plan_inputs.gd`, `region_pager.gd`, `region_places.gd`, `game/world/settlement/settlement_city.gd`.
2. **Design in two pages, pushed before you build** (`docs/cloud/fc/DESIGN.md`): how the country grows to hold at least one town and one city that the Chronicle itself has, at true bearing and order of distance, with villages between, so that a ride there and back with stops takes about an hour and is not empty: several ways, lands that change, a night on the way. What a wider plan costs (time to design it, memory, disk), measured, and how you keep it (design in tiles, far tiles later, never a smaller or poorer country). What becomes of the road posts, the bounds and the far view. The lead answers it within the hour; go on meanwhile with step 3.
3. **Build it** in steps that each run: (a) the plan holds a town and a city; (b) their ground, roads and gates; (c) the pager builds them in time for a galloping rider, nearest first; (d) their people, markets, watch and life as in the home town (CT, W, people); (e) their Chronicle state is what he finds: a siege, a fire, a new lord; (f) the map, compass and road posts know them.
4. **Saves:** a journey already begun keeps its country, bit for bit (GROUND_REV and the region plan in the save). A new journey gets the new one.
5. **Tests:** pure rows for the plan over many seeds and climates (always one town and one city reached by road; planted: a city cut off); a journey by keys that rides from home to the city and in at its gate, saves there, loads and rides back.

## Rules
- Branches `claude/cloud-fc-<part>`; on `claude/cloud-hub` only `STATUS_FC.md`, `docs/cloud/fc/*`, INBOX files and test requests. Never to main, claude/one, claude/overhaul-integration or a `prod-*` branch; never force-push; stage by name.
- The plan's rules are worldgen's to judge, the pager is shared with perf (PC). Ask in their INBOX (`INBOX_LEAD.md`, marked WORLDGEN or PERF).
- No limit loosened, no detail lowered, no fixed time budget invented. Deterministic by seed, the same on Windows and Linux.
- Every system complete as a player meets it: by keys, over save and load, with a planted fault in its test.
- The repository is public: no secrets, no personal data, no local paths. Your commits end with the attribution lines your own session was given.
- STATUS_FC.md: a line when you start, then at every step; branch, sha, what is green, what is open.
