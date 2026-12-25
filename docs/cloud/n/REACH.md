# Lane N reach: livelihoods, home and family in the walked world

What a player could reach before lane N, what they reach now, and what is still missing. Path for everything:
Title -> New Journey (`MainMenu.launch_new_world`) -> the Living Valley (Belorgard); the interact key goes through
`LivingValley._unhandled_input` -> `action_context_interact` -> InteractPick over `interact_candidates()`, and the
talk menu (`valley_talk.gd`). Details, file:line references and photo lists per part are in `reach/<part>.md`.
Branch with everything merged: `claude/cloud-n-all`. Software renders, if any: llvmpipe / NOT GPU-verified.

## Before lane N

| System | Sim | In the walked world | Only a panel |
| --- | --- | --- | --- |
| Farming | `livelihoods/farming_fishing.gd` | nothing; the livelihoods day never moved (always spring) | ledger homestead page |
| Fishing | `farming_fishing.gd` `cast_fishing` | nothing (no rod, no spot) | none |
| Mining | `gather/dig_mine.gd` | the old quarry was a lore card | camp/gather page |
| Hunting | `gather/forage_hunt.gd` | hunter's spoor post: survey only, no game taken | camp/gather page |
| Livestock | `ai/yard_animals.gd`, `creatures/stock_pens.gd` | ambient animals, nothing owned | none |
| Selling produce | `surfaces/valley_surfaces.gd` `sell` | no buyer; player sales never moved a price | market page |
| Needs = full | `livelihoods/full_needs_disease.gd` | drained per real second, not by the game clock; nothing read the effects; no place to eat, drink, sleep it off or be cured; no disease source | dev console |
| Homestead, furnishing, business | `livelihoods/homestead_business.gd` | nothing (no plot, plan, build, bed, shop) | ledger page |
| Courtship, marriage, children, heir | `livelihoods/family_heir_pets.gd` | nothing; the valley hero never died (`combat.permadeath` never reached `RigActor`) | ledger page |
| Pets, tavern dice, performing | `family_heir_pets.gd` | nothing in the valley (the Flagon interior has its own knucklebones) | ledger page |
| Swimming | `SwimController` | yes; no stamina cost, breath at 0 had no consequence | - |
| Rowboats | `livelihoods/rowboat_sim.gd` | nothing (router ops only) | - |
| Coastal sailing | `depth/sailing_naval.gd` | nothing; the valley has no coast | - |
| Mounted combat, mount gear | `depth/mounted_combat.gd` | the saddle refused every attack; no gear sold | M13 panel |

## Now (claude/cloud-n-all)

| Part | Where in Belorgard | What the player does | Bounds and the world answering | Proof |
| --- | --- | --- | --- | --- |
| land | mill race (-99,27), rented strip (101,32), pen gate (120,22), quarry face (15,-144), hunting ground by the spoor post, produce buyer at the market cross | buy a rod/hoe lease/pick/bow/hen or goat; cast, till, sow by season, water, harvest after nights; dig; hunt; feed and collect; sell | time on the living clock, stamina, money; stocks refill daily; each sale discounts the local price up to 30% within `economy.price_band`, halving back each day; toasts, buyer remarks, journal | `test_n_land_e2e`, `test_n_land_unit` |
| needs | village well (-8.5,6.5), river cove, Flagon serving hatch, healer Edyth's step (-22.5,11.5) | with Needs: Full, drink, eat, take a room, buy remedies | drain only on the game clock; stamina regen 0.5-1.25x, never downs or kills; HUD condition line only when a need matters; one fever per journey (<=2 residents, ends within 4 days, no deaths); Off proven free | `test_n_needs_e2e`, `test_n_needs_unit` |
| home | land agent's table south past Harrow's Stable ~(9,50), plot ~(15,55) | buy a plot, choose a plan, bring materials, pay builders per stage, furnish, sleep in own bed, open a shop and set prices, take the takings | money and goods costs, four stages over days, the house drawn by the town's house grammar per stage; shop sales within the Chronicle's demand and `economy.price_band`, upkeep; residents remark on build and prices | `test_n_home_e2e`, `test_n_home_unit` |
| family | talk menu of grown residents; the green; the Flagon forecourt | court (walks, gifts), propose, wed, children (<=3), name an heir, retire to the heir or die under permadeath and play on as the heir; adopt a hound or cat; dice; perform | traits weigh and some refuse; once-a-day limits; house limit 100 and 8 rounds a night; inheritance tax 10% and standing x0.65; notices and residents' remembrance lines | `test_n_family_e2e`, `test_n_family_unit`, `test_n_fix_barrel_dog` (repair: the barrel's hour and bounded tips, a fed pet, E as the prompt says; `reach/fix_barrel_dog.md`) |
| water | Wade's Boats at the millpond jetty (-55,28); Harrow's Stable | hire or buy a skiff, board, row with movement keys, land; swim with stamina and breath; buy saddle, bridle, caparison, barding; fight from a war saddle, couch a lance after a run-up | deposits, opening hours; who drowns is pulled out at a price (`ValleyWater.rescue`); stock saddle keeps the old refusal; deterministic falls on heavy blows | `test_n_water_e2e`, `test_n_water_rules` |
| weave | the finished homestead; anywhere a resident is near; the strip, the pen, the race | the family moves into the finished house (door greeting); residents remark on a catch, harvest, hunt, glut, boat, war gear, shop; eat your own fish, grain, eggs; land work and rowing tire you | once per kind a day, 6 a day, 20 s apart (checked against a planted fault); exertion only for the work's own minutes; the move is told once and saves in the family's records | `test_n_weave_e2e`, `test_n_weave_unit` |

## Still missing (all parts)

- Coastal sailing is headless only (`depth/coastal_voyage.gd`): no coast or harbour in the valley.
- Player sales do not reach the Chronicle's own economy (the discount sits on the valley side of the board price).
  (Closed by weave: residents remark on land work, a glut, a boat, war gear and the shop.)
- (Closed by V118, `reach/home_inside.md`: the finished homestead is walked into.) Children have bodies only inside it; pets, the dice table, the barrel, the boat and
  post are simple meshes never seen on a GPU; no swing animation from the saddle; the rower uses the ride pose.
- (Closed by weave: the spouse lives in the finished homestead, greets at its door; the toast and notices name it.)
- (Closed by V118: the spouse's home is the house's door lot; when the player is in, they stand in the hall.)
- Mining and hunting are card actions, not the voxel dig and stalking sims. The land yields no timber for the builders
  (stone and ore from the quarry face do go into the build, carried from the pack; proven by `test_n_weave_e2e`).
- Fixed by weave: the fishing card's meal never reached the needs (the bus refused `eat` without its `item`).
- Campfires, clothing and washing for warmth; staff hiring for the shop; poaching rules.
- Decisions for the PC lead: `player.needs` defaults to `wet_cold` (the brief's "light"); with permadeath on and no
  heir a fall still lets the player get up.
