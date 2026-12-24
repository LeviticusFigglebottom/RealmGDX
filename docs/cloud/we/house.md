# WE house: skills follow the household (spec ledger A120, GAPS G-44)

Branch `claude/cloud-we-house`, on `claude/cloud-we-core`. Linux headless; nothing here draws anything new.

**What a player meets.** Every townsman has the row "What trade did you grow up in?" in his talk. He names the house he comes from
(Garren Pike of the watch: "Fisher folk. I had blisters from the oar before I had teeth to complain with. Put me in a boat and I'll
row you there yet.") and says how good he still is. Then he can be asked to show it: an hour, once a day, for 6 copper and one more
for each level he has. He teaches what his house taught him, never past what he knows. So it matters whom you ask: the smith teaches
smithing to 54, a merchant from a forge to 38, the guard teaches rowing and strength, not the watch's trade. Children say what they are
learning. At home, "Our family" says what the heir has picked up from the parent (from level 10).

**The rule.** `HouseholdSkills` (`game/people/household_skills.gd`) puts trades on `HardshipImprint.derive_household_skills`, which existed
and which nobody called for this: house, the country's yield of what the house worked with, whether they still live by it, age. Pure; nothing saved. Who has no house written
down takes the trade of those he lives with. Numbers: `data/progression/household_trades.json`; words: the theme's `progression/household.json`.

**Bounds.** It uses the drill-master's own bound ("lesson"): one lesson a day in all, an hour on the clock. The learner's limit holds.

**Proof.** `test_we_house_unit` 7/7 (planted: a house that teaches nothing), `test_we_house_e2e` 8/8 from New Journey by keys (planted: no houses in the data, no row; F5 and F9 keep skill and bound).

**Not proved.** The settlement's yield is not passed in the walked town yet (rule and test have it). `heir_line` was not played: no test here reaches a child.
**For lane N:** the hired hands (`cloud-n-hands`) take their pace from traits; `HouseholdSkills.levels({raised, job, age})` would give it from their house.
**Shared files:** `valley_talk.gd` (two lines), `n/valley_family.gd` (one line).
