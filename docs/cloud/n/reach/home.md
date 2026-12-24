# Lane N, part `home`: building from plans on your own land, furnishing, running a business

Branch `claude/cloud-n-home`. Scope: a homestead BUILT from plans on a plot the player buys outside Belorgard's
houses (buying or inheriting an existing town house, its stash, rest, decoration and upkeep is lane X, B2; nothing of
lane X had been pushed when this part was written, so nothing is shared yet).

## (a) The player's path before this part

| What | How the player met it | Where |
|---|---|---|
| `HomesteadBusinessSim` (plans, staged deliveries, furnishing, businesses with Chronicle demand) | only as a sim: `LivelihoodsSession.homesteads` | `game/livelihoods/homestead_business.gd`, `game/livelihoods/livelihoods_session.gd:88` |
| its commands | `homestead_deliver/furnish`, `business_price` (`livelihoods_session.gd:29-31,266-278`); `homestead_start`, `business_open/stock/withdraw` (`valley_sim_command_router.gd:170-176,812-848`) through `ValleySession.submit_sim_command` (`valley_session.gd:2140`); nothing in the world sends them | |
| a business's day | ticked every day already (`ValleySession.advance_world_days` -> `livelihoods.advance_slot_day`, `valley_session.gd:1930-1949`, from `LivingClock.day_rolled` via `_on_p5_day`, `valley_session.gd:2061`) | |
| saving | the livelihoods state saves in TRVL `livelihoods_json` (`valley_session.gd:3529`, restored `:3064`) | |
| panels only | the Ledger's homestead page (`game/ui/ledger/ledger_specs.gd:119`, `HomesteadFamilyModel`) reads it; the dev console `livelihoods` command (`world_hud_orchestrator.gd:3400`) | panel / console |
| missing | no plot, no land agent, no plan board, no visible building, no furnishing seller, no own bed, no shop in the world, no residents' answer | |
| a bug found | `business_withdraw` credited the purse but emptied a copy of the till (`state_of` returns a deep copy), so takings could be taken again and again; fixed (`valley_sim_command_router.gd:842`) | |

## (b) What is reachable now (Title -> New Journey -> the valley)

`ValleyHomestead` (`game/scenes/valley/n/valley_homestead.gd`), one node under LivingValley, built from one line in
`ValleyEconomyBinding.after_world_ready` (`valley_economy_binding.gd:340`), data in
`data/progression/homestead_live.json`.

1. **The plot.** South of Belorgard by the south road, past Harrow's Stable, about (15, 2.25, 55) (site 0 of
   `plot.sites`: ground clear by ValleyGroundedProps' rules (roads, water, trees, lots, patrols, the other props),
   rising at most 0.45 m under it (the house's pad covers that), its front within 1-9 m of a road and facing it)
   stands a land agent's table at the plot's front corner, about (9, 2.5, 49.6) (table, roll and stool, one merged
   mesh, solid). Walk to it: prompt "[E] Land for sale"; interact opens a card:
   **Buy the plot (120)** from the one purse (every reading agrees). New Journey starts with 150.
2. **The plan board** (same table): **Cottage** (fee 20), **Workshop** (30), **Shopfront** (40); each lists its stuff
   (stone, timber, metal: the market's own goods), the builders' wage per stage and about 6 days of work. Choosing
   one starts the homestead in the sim (`homestead_start`).
3. **The building site** (same table): per stage (foundation, frame, walls, roof and finish) the card shows what is
   needed and what is on site. **Carry from your pack** or **Send to the market** (canonical `&"buy"` at today's
   price; Belorgard's market has only what the Chronicle's price board stocks, often 4 of a good, so a big bill
   waits for tomorrow's stock: "the market has no stone to spare today"). **Pay the builders** for the stage.
   Every new day (LivingClock `day_rolled`) a paid stage with its stuff on site gets a day of work; after its days
   (1, 2, 2, 1) the bill goes into the sim (`homestead_deliver`) and the player is told. Unpaid or unsupplied, the
   builders wait. **Sleep on your plot** (rolled in a blanket) passes the night for free on your own ground.
4. **The house rises**: the town's own grammar house for the plan (`CottageGrammar.prefab`: cottage, longhouse,
   townhouse, seeded by the homestead), built on a worker thread, cut at the stage's height (plinth, half walls,
   wall plate, all) and meshed with the overworld's material; solid from the walls on, and walked into once finished. Headless builds the same
   voxels and bodies, no mesh.
5. **Home** (two strides before the front door, once finished: prompt "See to your house"; on the step itself E goes
   in, see `home_inside.md`): buy furnishings from the joiner (bed, hearth,
   chest, workbench, shelves: `homestead_furnish`, comfort rises); **Sleep in your own bed** (free; rest without an
   inn lease, `ValleySurfaces.rest_at_home`, then the living clock runs to first light as after the Flagon's rest,
   and the journey autosaves).
6. **Shop** (workshop: tool shop; shopfront: bakehouse, produce stall or tool shop; opened at the door,
   `business_open`, stocked by hand): the table becomes the counter. **Put goods on the counter** from the pack or
   **buy them at the market** (one good = 3 loaves / 2 portions / 2 tools); **raise / lower the price** within the
   town's band (`economy.price_band` around the town stalls' price for it, which is the sim's fair price at today's
   index); every day the sim sells within the settlement's Chronicle demand and stock, elasticity, capacity and
   upkeep into the till (shut and free of upkeep when the counter is empty); the day is told and written in the
   journal; **Take the takings** into the purse (`business_withdraw`).
7. **The world answers**: residents within 5 m of the player remark (45 s each, chance 0.5) on the building, the
   home, and the shop's price against the square's ("Your prices beat the square's", "Dear, your counter").
8. **Saves**: `ValleyHomesteadSave` (TRVL `valley_homestead`: site, plan, stuff on site, paid stage, work days, shop)
   + the sim in TRVL `livelihoods_json`; quick save / Continue / autosave on sleep.

Still panel-only or missing: staff hiring (`business_hire`) and the other sim plans (farmhouse, boathouse hall,
croft) are not offered in the world; furnishing is bought at the door ("the joiner brings it"), not from a joiner
standing in town; gathered stone/timber/metal come only from the pack (no quarry or woodcutting yield yet); the plot
sits in Belorgard's valley only (other hamlets with the region on have no plot); remote slots' plots are placed when
they own one, but only the local slot gets the prompt and card. (The finished house is walked into since V118:
`home_inside.md`; while it is being built its walls are one solid box.)

## (c) Proof

- `game/scenes/valley/n/tests/test_n_home_e2e.gd` (from `launcher.tscn` -> `MainMenu.launch_new_world`, the
  interact key through `Input.parse_input_event`, card rows through the presenter's `choice_selected`, nights by
  sleeping on the plot / in the bed, save -> title -> Continue): result line `N_HOME_E2E_SUMMARY`.
- `game/scenes/valley/n/tests/test_n_home_unit.gd`: data, the save record's check with six planted faults, the
  hand-stocked shop's day (shut = no upkeep; a dearer price sells fewer), the own-bed rest.

## For the PC to photograph (llvmpipe / NOT GPU-verified; headless draws nothing here)

From New Journey (dusk, 18:00) walk south out of Belorgard along the road past Harrow's Stable to about (9, 2.5, 50):
the land agent's table at the plot's front corner by the road; the plot (about 11 x 9 m) behind it at (15, 55). Earn at the forge (stand ~4 m east of the anvil, press E).
Buy the plot, pick Shopfront, then photograph after each stage in morning light (sleep on the plot): the plinth,
the half-raised walls, the walls to the plate, the finished townhouse. Then the door at night with the hearth bought,
and the counter after a day of trade. Look for: the house sitting on the ground (no float, no sink), its front
facing the road, the table clear of the walls, the overworld material on the house matching the town's.
