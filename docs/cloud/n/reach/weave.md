# Lane N reach: weave (the parts answering each other)

Part `weave` of cloud lane N. Branch `claude/cloud-n-weave`, based on `claude/cloud-n-all` (land, needs, home, family,
water merged). One new node, `ValleyWeave` (`game/scenes/valley/n/valley_weave.gd`), built from one line in
`ValleyEconomyBinding.after_world_ready` (`valley_economy_binding.gd:345`); words and bounds in
`data/ai/valley_weave.json`.

## (a) What the parts did not do for each other (traced on `claude/cloud-n-all`)

| Seam | Before | Where |
|---|---|---|
| Family in the finished house | `ValleyFamily.home_lot` asked the homestead node for `resident_home_lot`, which it never had: the spouse always slept at the Flagon. `home_label` read `ValleyHomestead.house_ready`, which is true once the house's voxels are built (stage 0 of building), so the wedding toast said "your house" while it was a bare plot. | `valley_family.gd:404-430`, `valley_homestead.gd:445` |
| Residents remark on livelihoods | Only the buyer's toast and the homestead's own build/price remarks; nothing on a catch, a harvest, a hunt, a glut, a boat or war gear. | `valley_land.gd` (no event out), `valley_homestead.gd:1250` (`_react_residents`, the pattern reused) |
| Eating your own catch | The fishing card's "Cook a fish" sent `&"eat"` without the `item` arg the command table requires (`core/commands/command_ops.gd:36`), so the bus refused it: the fish left the pack and hunger never fell. No way to eat your own grain or eggs. | `valley_land.gd:946` (fixed), `valley_sim_command_router.gd:562` |
| Hard work as exertion | `ValleyNeeds.exertion_now` saw only movement, sprint, fight and swimming; a 45-minute dig at the card was drained as standing idle (0.7); rowing (carried in the boat) read as idle too. | `valley_needs.gd:259`, `:317` |
| Builders take quarry stone | Already held: the quarry gives `&"stone"`/`&"iron"` into the same surfaces goods that the site's "Carry from your pack" moves (`valley_homestead.gd` `carry`). The plans' bills are stone, timber, iron only; the land yields no timber, and grain is not in any bill (it is the bakery's counter good, which "Put goods on the counter" already takes from the pack). Proven, no change. | `homestead_business.gd:70-110` |

## (b) Now

1. **The family moves into the finished house.** `ValleyWeave.house_ready(slot)` is the homestead's `phase == "home"`;
   `resident_home_lot(slot)` adds the house as a home lot of the residents' places (`BelorgardPlaces.homes`, door, way
   out, a doorstep seat) and returns `homestead_<slot>`. `ValleyFamily` reads this node first (`_home_node`), so the
   spouse's schedule home is the house; until it is finished they stay at the Flagon. The move is told once (toast
   "... Your family lives in your shopfront now.", notice "... have made their home in your shopfront south of
   Belorgard."); its day rides in the family sim's spouse record (`home_moved_day`, saved in TRVL `livelihoods_json`).
   The wedding toast and the child's birth notice name the house ("your cottage"). At the house's door the card
   greets: "<spouse> meets you at the door." (and the children by name).
   Cloud X (LIFE_GAPS plan 2): while no homestead is finished, a house bought in town (`ValleyHomes`: the hearth house,
   else the first owned, only while its door opens) is the home lot `house_<site>` the same way, with its own words;
   a repossession sends them to the Flagon and paying the upkeep brings them back (`test_life_family_home`).
2. **Residents remark** (one line, through the ambient bark gate as the homestead's remarks): a resident out and about
   within 6 m of the player speaks on the first due kind of catch, harvest, hunt, glut (from `ValleyLand.worked`, a new
   signal emitted by every land choice), shop, boat, gear (held: the homestead's shop, a bought skiff, any bought
   horse gear). Bounds: each kind once a day per player, 6 a day, 20 s apart; an event stays fresh the day after.
3. **Needs meet the land.** Till, harvest, dig and hunt each note their game minutes at exertion 2.0
   (`ValleyNeeds.note_work`); the next drain counts them (`ValleyWeave.blend_exertion`, work longer than a drained span
   waits for the next). Rowing with the movement keys reads 1.8. The fishing card's meal now reaches the needs
   (`item` arg); the field card offers "Eat a bowl of porridge from your grain" and the pen card "Cook and eat from
   your own eggs and meat" when the pack holds some (`ValleyLand._eat_own`, data `land.json` `eat`).
4. Saves: no new section. Remark bounds are per day and not saved (after a load a resident may say today's line again).

## (c) Proof

- `game/scenes/valley/n/tests/test_n_weave_e2e.gd` (Title -> Needs: full -> New Journey, player commands only):
  fish, remark on the catch, quarry (exertion), eat a fish, sell into a glut (remark), buy the plot and carry the
  quarried stone to the builders, rent/till/sow, buy and row a skiff (exertion, remark), horse and war saddle
  (remark), court and wed while building (spouse at the Flagon), the builders finish, the family moves in (toast,
  notice, the door greeting), harvest and eat your own grain, the shop stocked with it (remarks), the remark log's
  bounds; save -> title -> Continue keeps it. `N_WEAVE_E2E_SUMMARY: passed=51 failed=0 total=51` (~4 min headless).
- `game/scenes/valley/n/tests/test_n_weave_unit.gd`: data, `blend_exertion`, `pick_kind`, three simulated days, and
  planted faults (a kind twice a day, lines too close, over the day's cap, an empty line, a forgetful picker) that
  `check_log` catches. `N_WEAVE_UNIT_SUMMARY: passed=34 failed=0`.

## Still missing

- The spouse walks to the house's door lot. Since V118 (`home_inside.md`) they stand in the hall when the player is in.
- Children have bodies only inside the house (V118); remarks are text barks only (no voice); timber has no source on the land.

## For the PC to photograph (llvmpipe / NOT GPU-verified; headless draws nothing)

1. A finished homestead (south road past Harrow's Stable, ~(15, 55)) with a spouse: evening 19:00-21:00, the spouse
   on the doorstep seat beside the door; then the door card with the greeting.
2. The mill race (-99, 27) at dusk: land a fish, then walk to the market cross: a resident's bark about the catch.
