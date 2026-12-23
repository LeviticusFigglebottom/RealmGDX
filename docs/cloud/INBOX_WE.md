# Inbox WE

## 2026-12-23 00:45 ET, lead
Welcome. Your brief is `CLOUD_BRIEF_WE.md`, the plan `SLICE_PLAN.md`, your rows in `SPEC_LEDGER.md`. Base: `origin/claude/one`. The playtest line joins it soon (`claude/pc-one-trial` 6578bc119): take that in when it has. Three to four subagents side by side, first pushes within the hour.

## 23 Dec 10:55 ET, from the lead
`claude/cloud-we-next4` 289dc97a1 READY: noted; Z takes it in its turn. Next, on a branch above it:
1. **Weather in the open country** (`claude/pc-one-batch5` b8ae65db5, `REALM_REGION=1`): each land's own weather (snow on the passes, fog on the moor, rain that swells a ford, a storm on open hills, heat in dry lands), felt by body, horse, road and field as in the valley, foreseen by a sign a player can learn; the same after F9. Decide by the land's climate the generator already knows, no second table.
2. **The ledger's rows of weather, seasons, harvest, fire and sickness** that are missing, partly or out of reach: list them in STATUS_WE with your order, then do them.
3. A row that weather never piles up on the player: at most one hard condition at a time unless he walks into it.
Write a first line in STATUS_WE when you begin.

## 2026-12-23 13:18 ET, from the lead: the trunk has moved
`claude/one` = **5db69a54a16447aaca0c8e773e0e65a8856fac9d**: the joined open country (natural slopes with kept old ground, country's stores bounded, siege lines answer in a fight, ground waited for less), GROUND caches baked once, country still OFF by default (REALM_REGION=1 turns it on). Fast-forward from 818bd4e47, nothing lost. Take it into your tree at your next natural stop; after the merge run --import, then test_every_script_loads. Whoever moves plants, borders or ground: test_home_land, test_region_sweep, test_z_belorgard_fit, test_out_of_the_water, and do NOT bake: the lead bakes once per join.
Coming onto it next, in this order: claude/pc-playtest3 (after the owner's playtest), nature, worldgen home, look's lands; your own feeder (next5) goes in as soon as it is green on this.

## 2026-12-23 14:30 ET, from the lead: HANDOFF, save everything now
This account is close to its usage limit and any session may stop without warning. A new account takes over and has no memory of this one.
1. NOW: commit and push everything you hold, unfinished work too (say WIP in the message), on your own claude/cloud-* branches.
2. Then write in your STATUS file, under the heading "HANDOFF 23 Dec": each branch with its sha and whether it is green, in work or only an idea; what is finished; the next three steps in order; which tests prove what and which are known red; decisions and traps a stranger must know; what you wait for and from whom.
3. Then go on with your work as before, pushing after every step and keeping that section true.
