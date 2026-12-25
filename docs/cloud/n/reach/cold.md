# Lane N: the cold that is felt

Ledger A11. Branch `claude/cloud-n-cold`, on `claude/cloud-n-living`. Linux headless; NOT GPU-verified.

**Before.** New Journey's own setting (`player.needs` = wet_cold) showed "Chilled" on the HUD and did nothing. The number behind it
ran to the end of its scale within some thirty seconds of any day cooler than fifteen degrees, dry or wet, standing or running, so
with full needs every hero had half his breath in autumn, winter and most nights.

**Now.** A body cools toward what the air, the wet and the wind make of it, over about an hour and a half of the valley's day, and
warms by a fire in a fifth of that (`NeedsSim`, `body_tau_s`; callers that do not give it keep the old rates). A cool dry day chills
nobody; standing about on a hard winter's night does, a little; wet clothes in winter do it properly. Moving keeps some of it off.
Chilled, his stamina comes back more slowly, a fifth to a half. He is told as it comes on, if it goes further, and when he is warm
again. It never downs or kills. Needs off: nothing of this.

Proof: `test_n_cold_e2e` (New Journey in winter; planted `N_COLD_PLANT=idle`, the rule as it was).

Shared files: `game/surfaces/needs_sim.gd` (`tick_slot`, one optional key), `living_valley.gd` (`_process`, the call that ticks the wet
and the cold: `ValleyNeeds.body_env`).

**Not done.** What he wears does not count yet (`insulation` is the seam). Hours passed at one stroke (the wait key) neither chill
nor warm him. Weather that acts (lane WE) may hand its wind chill to the same call (`wind_chill`).

**To photograph.** New Journey in winter, 20:00, in the rain off the green: "Chilled" and the line, then the hearth by the green.
