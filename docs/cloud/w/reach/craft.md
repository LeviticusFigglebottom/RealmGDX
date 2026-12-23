# Reach: crafting (forging, cooking, alchemy) in the walked world

Cloud W, part `craft`, branch `claude/cloud-w-craft` (based on `claude/trial-stage3`). Item 5: forging, cooking and
alchemy at real stations in the walked town, in simple, standard and deep modes, materials that matter, a bounded
exit into the economy. Everything below was checked headless on Linux (llvmpipe / NOT GPU-verified for any look).

## 1. Audit: what a player could reach from New Journey before this part

Path: Title -> New Journey (`MainMenu.launch_new_world`) -> `scenes/valley/living_valley.tscn` (Belorgard). The
interact key (`interact`, `data/input/actions.json`) goes through `LivingValley.interact_candidates` /
`InteractPick` (`game/scenes/valley/living_valley.gd:2610-2690`) and `use_interact_target` (`:2756`).

| Piece | Where it lives | Reachable in the walked world? |
|---|---|---|
| `forge_item` / `cook_dish` / `brew_potion` (ItemLedger) | `game/crafting/item_ledger.gd:607-735`, router `_handle_item_ledger` (`valley_sim_command_router.gd:471`) | **Panel only.** The Crafting screen (`open_crafting`, `C`; `actions.json:1164`, `player_screens_host.gd:87`) commits a forge spec straight into the ledger anywhere (`crafting_screen.gd:542`), no station, no place; `station_present` defaults to true (`item_ledger.gd:257`). |
| `craft` alias | router `_handle_craft_alias` (`:442`) | Command only (no UI or prop sends it in the valley). |
| `m9_brew`, `m9_exotic_forge` | `game/magic/m9_alchemy_forge.gd:220,445`, router `:505` | **Panel only**: CraftingWorkshopModel (`game/ui/models/crafting_workshop_model.gd:703-715`), behind the Realm Ledger workshop page. `brew_alchemy`'s mode adjustment (temperature fit, timing) changed only the returned profile, never the stored item (`m9_alchemy_forge.gd:303-306`). |
| `forge_start/step/strike/quench`, `cook_start/step/stir/pull` (SimpleCraftSim via CcSession) | `game/crime/simple_craft_sim.gd:149-1060`, router CC_OPS | **Panel only** (Realm Ledger workshop verbs heat / strike / finish, `game/ui/ledger/ledger_specs.gd:594-596`). The finished piece stayed in SimpleCraftSim's own list; it never became an ItemLedger item. |
| `sell_crafted_item` | router `_sell_ledger_item` (`:1065`) | Panel only. Was unbounded (a flat 85 % of a profile value, any number a day); since round 2 an honest sale of a kind a town craft buyer takes (weapon/tool/armour, dish/drink/meal, potion/tonic/remedy) goes to that buyer by `StationCraft.sell_item`, under the same band, glut, day cap and purse. Kinds no craft buyer takes, and fence sales, keep the old rule. |
| The travellers' hearth | `valley_activity_stations.gd:1121-1196` (`brew_pottage`), re-hosted on a roadside campfire (`valley_economy_binding.gd:31`) | Reachable (walk to a campfire, interact), but it cooks CampcraftHearthSim's venison pottage and eats it: no ItemLedger item, no materials from the purse, no sale. |
| The smithy's forge yard | `world.smithy_pos` (`valley_landscape_builder.gd:942`, the forge yard voxel craft `voxel_craft.gd:1269`) | Reachable, but only as **day labour** (`living_valley.gd:2831`) and the farrier card (`royal_stables` re-hosted on the anvil, `valley_economy_binding.gd:30`). No forging. |
| A kitchen / an alchemist's bench | none in the valley | **Missing.** |
| Default mode | knob `crafting.complexity` (`data/config/schema.json`, player scope, default `simple`) read only by M9AlchemyForge | No station or card read it. |

## 2. What is reachable now (this branch)

New code: `game/crafting/station_craft.gd` (StationCraft, the authority), `game/scenes/valley/valley_craft_stations.gd`
(ValleyCraftStations, the card). Small hooks: router (`register_ops` + 5 lines of dispatch), ValleySession (one save
registration line), ValleyEconomyBinding (3 REHOSTS rows, one anchor case, one open case), ValleyGroundedProps (2 SPECS
rows), `tools/ai_props/aip_stations.py` (2 placed assemblies from existing ground models; `data/ai/voxel_props.json`
re-exported).

### The stations (in Belorgard)

| Station | Where | Prompt | Opens |
|---|---|---|---|
| The smithy's forge | the forge yard, on the hearth's west side: `smithy_pos + (1.2, 0, -2.4)` = about (23.2, 13.6) | `[E] Work at the forge` | the crafting card, forge |
| The Flagon's yard kitchen | grounded prop `flagon_kitchen` (table, barrel, crate, bench) east of the Flagon, about (-13.8, -24.2) | `[E] Cook at the yard kitchen` | the crafting card, kitchen |
| The wise-woman's bench | grounded prop `wise_bench` (table, basket of goods, crate, stool) by the north-west cottage, about (-22.0, 15.0) | `[E] Brew at the wise-woman's bench` | the crafting card, bench |

They are ValleyEconomyBinding REHOSTS (kind `craft`), so the prompt and the key use the same InteractPick rule as
every other prop; the farrier card and day labour at the smithy are unchanged (2.6 m apart).

### The card (InteractionCardPresenter, through the WorldHudOrchestrator's one card; Esc closes it)

Every command it sends is a SIM command with the player's slot over the CommandBus
(`ValleySession.submit_sim_command` -> `ValleySimCommandRouter` -> `StationCraft.handle`):

- **Way of working.** `StationCraft.mode_of`: the slot's own choice, else the journey's `crafting.complexity`, else
  `simple`. The card always offers the other two ("Keep it simple", "Choose the recipe and materials", "Work it by
  hand"): `station_mode`.
- **Simple** (one choice): "Forge a knife", "Cook a pot of stew", "Brew a healing draught", with what it takes in the
  hint and the choice off when you are short: `station_craft`.
- **Standard**: cycle the recipe (knife / hatchet / arming blade; stew / bread / pie; draught / decoction), the material
  (plain bloom iron / steeled with charcoal / a pinch of silver; plain with salt / spiced with honey; garden herbs /
  herbs and wood mushroom) and the process (oil / water / brine-and-blue quench; steady / hot fire; gentle / fierce
  flame); timing counts half (`crafting.complexity` doc).
- **Deep**: "Start the work by hand" takes the materials and opens the loop: the forge (bellows / strike / let it sit /
  quench; SimpleCraftSim forge session: billet temperature against the material's working window, the hammer's swing
  gauge, five strikes), the kitchen (cook a while / stir / take it off; SimpleCraftSim pot), the bench (feed / damp the
  flame / stir / decant; M9AlchemyForge deep brew with the measured still temperature and the stirs in the heat as
  timing; a cold still refuses and keeps the herbs). The card's facts show the iron's temperature and working window,
  the swing as a bar, the pot or the still.
- **Materials** come out of the player's own goods: ValleySurfaces `iron`, `timber`, `meat_fish`, `grain`, `luxury`
  (the one purse; ValleyPurse mirrors them into the ledger) and gathered flora (`herbs`, `mushrooms` in SgSession).
  Each keeper sells a lot of their trade from their own store, `SUPPLY` (the smith: a bar of iron and a sack of
  charcoal; the innkeeper: a cut of meat and a measure of grain; the wise-woman: a bunch of herbs), at the town's price
  plus 10 %, 4 / 4 / 3 lots a day: `station_buy`. Luxury (for silver or spice) comes from the Market page.
- **The result** is an ItemModel in the slot's ItemLedger (forge_item / cook_dish / brew_potion through CraftProfile),
  with its quality, stats and `craft_profile.w_station` (station, mode, recipe, material, base cost, fair worth,
  quality, and for deep work the hammer precision / doneness / still temperature). Saved in `LDGR`.
- **Practice**: each piece adds 2 to the station's hand (30 .. 80, bounded), which feeds the process skill.

- *Since the forge game (section 6)*: at the forge, **standard** is worked by hand at the anvil itself; the button that
  made the piece with a fixed `timing` of 0.75 is gone from the forge's card (kitchen and bench keep it).

### What goes in matters (measured in `test_w_craft_live`)

- Silver vs plain bloom iron (standard): value multiplier 0.85 -> 0.91, fair worth 47 -> 151 copper.
- Oil vs water quench: hardness 1.061 -> 1.126, different stats.
- Deep forge, five strikes on the swing in the heat vs five cold, mistimed blows: hammer precision 1.00 vs 0.00,
  quality 0.72 vs 0.57, worth 50 vs 42.
- The still worked in its heat: potency kept on the item (the M9 mode adjustment now lands on the ledger item).

### The bounded exit (VISION 2.1)

`station_sell`: the station's buyer (the smith, the innkeeper, the wise-woman) takes your best piece of their trade.

- **Fair worth** = the inputs at the realm's ordinary prices (`ValleySurfaces.BASE_PRICES`) x (0.35 + 1.25 x quality)
  x the material's value multiplier (forge).
- **Price** = fair x the town's price index for the trade (the Chronicle's living price for tools / meat / luxury,
  clamped to 0.6 .. 1.6) x the buyer's glut factor `1 / (1 + 0.35 glut)`, never under 0.4.
- **Loop back**: each sale adds 1 glut at that town's buyer; glut falls by 2 a day (`_roll_day`).
- **Fixed bounds**: 3 sales a day per slot per buyer (`SALES_PER_DAY`); each buyer has a day purse (240 / 90 / 120
  copper x the town index). Buying a keeper's lot costs the town price + 10 %, so buy-craft-sell is never a free loop,
  and its profit per day is capped by the 3 sales.
- Measured: three knives to the smith in one day 242, 59, 45 copper (glut factor 1.00, 0.74, 0.59), a fourth refused
  ("day cap"); the next day the glut is back down.

### The world answering

- A notice (NoticeFeed.push_notice `event.CraftWork`: on screen and on the town's board) for each piece made ("You made
  a knife at the smithy's forge (sound work, worth about 44 copper).") and each sale ("The smith bought your Iron
  Knife for 59 copper.").
- The buyers' glut is town state (per settlement), saved, and moves what every later sale pays.

### Saves

`valley_craft` (ECON, mixed; `docs/SAVES.md`): section 255 the towns' buyers; each slot its mode, practice, day
counters, keeper lots and any open hands-on loop. The pieces are LDGR items. Quick save -> more crafting -> quick load
gives both back byte-exact (`test_w_craft_live` SAVE).

## 3. Test

`game/scenes/valley/tests/test_w_craft_live.gd` (CI: `run_godot_headless_ci.ps1`, `test_w_craft_live`): 38/38 on Linux.
It boots through the launcher and the MainMenu wizard (`launch_new_world`), then acts only as a player: stands at each
station facing it, presses the `interact` action (`Input.parse_input_event`), presses the card's buttons (by their
`choice_id`), and buys luxury with the Market page's `buy` command for its slot. Gates: BOOT, REACH (3 stations, prompt
and card), MODE (simple default, standard / deep on request, the knob), SIMPLE (short refused with nothing moved, a
keeper's lot, a knife with its quality, the goods leave the purse, practice), STANDARD (keeper's day cap, silver,
quench), DEEP (forge hammer loop good vs bad, kitchen pot loop), BENCH (herbs bought with a day cap, a draught, a cold
still refused, a deep brew), SELL (pays into the purse, glut sags each price, the band, the day cap, next day eases),
FAULT (planted: the day's count wiped behind the bounds' back lets 5 sales through, and the bound check flags it), SAVE,
WORLD (the notices).

## 4. Photograph (PC, GPU; nothing here was rendered)

All in Belorgard on a fresh New Journey (old_empire, seed 11 works; the journey starts at 18:00):

1. The smithy's forge yard from the square, 18:30 (dusk, the hearth's light): stand at about (23.2, 13.6) facing east
   at the hearth; the `[E] Work at the forge` prompt, then the card open (simple: "Forge a knife", the keeper's lot,
   the mode choices). Check the prompt does not fight the farrier card at the anvil 2.6 m away.
2. The same card in deep mode mid-loop (press "Start the work by hand", then the bellows a few times): the iron's
   temperature fact and the swing bar must read clearly at 1080p and 2560x1080.
3. The Flagon's yard kitchen prop at about (-13.8, -24.2), daylight (next morning, 09:00): table, barrel, crate and
   bench should stand on the ground and read as a kitchen work spot; it is made from existing furniture models only
   (no hearth or fire model exists; a fire/hearth model is owed).
4. The wise-woman's bench at about (-22.0, 15.0), 09:00 and 21:00 (it has no lantern of its own: placed parts must be
   ground models): does it read as an apothecary's bench by the cottage?
5. The town's notice board after two sales: the craft and sale lines.

## 5. What remains missing, and why

- **Visual stations**: the kitchen and the bench are furniture assemblies (ground-model rule in `aip_check`); a hearth /
  cook-fire and a still model would make them read; that is PC look work.
- **Exotic forges** (`m9_exotic_forge`: dragon bellows, vent, star-iron kiln) stay panel-only: they need site tags
  (a vent, a guild kiln) that the walked valley does not have.
- **People**: the buyers are named roles (the smith, the innkeeper, the wise-woman), not PersonStore residents; their
  mood and memory of you do not change with trade. A deed for a masterwork or a glut the town talks about is not wired.
- **Chronicle**: crafted goods do not enter the Chronicle's per-good stores; the town's price index moves the sale price
  but the sales do not move the Chronicle's prices (that would be a `chronicle/` change).
- **Materials in the world**: iron and timber come from the smith's lots or the Market page; the old quarry / mining
  output is not connected to the forge's iron.
- The old `sell_crafted_item` op (panel) is bounded for the three crafts' kinds (round 2); kinds no craft buyer takes and fence sales keep the old flat rule.

## 6. The forge game at the anvil, and pieces ordered from the smith (A112, P146, A111, P81)

Branch `claude/cloud-w-forge-game`. Checked headless only; nothing here was seen.

### What E at the forge did before (at fda238712)

| Mode | What it did | Of the forge game |
|---|---|---|
| simple | one press makes a knife (`valley_craft_stations.gd:164-169`, `station_craft.gd:468`) | none |
| standard | recipe, material and quench picked, then one press; the hammer's `timing` was a constant 0.75 (`valley_craft_stations.gd:179, 305-307`, `station_craft.gd:502`) | hidden: the timing that CRAFTING.md 5.2 gives to the player's hammer was never his |
| deep | four card buttons, one step each: bellows (6 s), strike, let it sit (1 s), quench (`valley_craft_stations.gd:147-150`, `station_craft.gd:624, 695`) | all of the model (SimpleCraftSim: billet heat, working window, swing gauge, graded blows), but as a list on a page: time stood still between presses |

The same model also sits behind the Realm Ledger's workshop page (`ledger_specs.gd:646-648`).

### Now

- **Simple** is as it was: one press.
- **Standard** at the forge: pick recipe, material and quench on the card, "Work it at the anvil". The card closes and
  `ValleyAnvil` (`game/scenes/valley/valley_anvil.gd`) takes him to the anvil:
  - hold **block** (right mouse, LT): he steps to the hearth and works the bellows; the billet heats in the fire bed;
  - let go: he steps back to the anvil with the billet in the tongs; it cools as he stands;
  - **attack** (left mouse, RT): a blow. The swing runs to and fro (0.8 s a pass); the blow is best as it crosses the
    middle, on iron between its marks. Five blows and the shape is there; a sixth is not taken, so a miss stays a miss;
  - **interact** (E, X): he takes it to the trough and quenches it; the card comes back with the piece, its worth and
    how many blows rang true. Two hours pass, as for any piece;
  - **pause** (Esc, Start) or menu back (B): he steps back; the work waits, cold, with its blows, and is saved.
  The panel at the foot of the view (`game/ui/hud/anvil_gauge.gd`) reads the keys from the InputMap for keys or pad and
  puts a word beside every bar. A block key set to toggle toggles the bellows.
- **Deep** is as it was. An open work can be taken up in either way.
- **No new craft rule.** The hammer's precision (SimpleCraftSim) is standard's `timing` (half the hand, half the hammer,
  CRAFTING.md 5.2) and the mean heat at the blows is the forge's measured `peak_c`. Heat can only cost: a piece worked
  in its window is worked as before.
- Measured (knife, plain iron, practice 30, materials 157 copper): five clean blows 0.698 "fine work", worth 192; five
  misses on cold iron 0.373 "rough work", worth 128, and still a knife. The one press of simple gives about 0.63. The old
  fixed 0.75 lay between. Costs, lots, the smith's three a day, his purse, the glut and the two hours are untouched.
- **Ordering from the smith**: "Order a piece from the smith" on the same card (both simple and standard): the piece, the
  work (plain and sound, 1 day; good work, 2 days; his best, 4 days), half paid now. It is a commission of the M13 book
  (`EnchantingReservedCrafts.open_commission`), so the ledger page lists it and the save holds it; it is fetched at the
  forge only, the rest paid then, and waits for as long as it takes. At most two at a time; none while he is away with
  the levy (what is done can be fetched). Measured at Belorgard: a knife 245 / 288 / 349 copper, against 175 for the lot
  he makes his own from. The price is never under the piece's fair worth x 1.35, his lot, or what a shop asks, so buying
  to sell loses. Tunables: `data/ai/valley_smith_orders.json`, `data/ai/valley_anvil.json`.

Tests: `test_w_forge_game_live` (keys from New Journey, planted deaf hammer, save and load mid-work, 22 checks),
`test_w_smith_order_live` (planted early hand-over, save and load, 14 checks). `test_w_craft_live` now hammers its standard
pieces at the anvil, because the forge's card has no button that makes them any more; its bounds are unchanged.

### Photograph (PC, GPU)

New Journey, "A Merchant's Life", seed 11; sleep a night at the Flagon; 07:00 to 09:00, and once after dusk (20:00). Forge
yard, stand at about (23.2, 13.6), E, buy a lot, "Choose the recipe and materials", "Work it at the anvil".

1. **At the anvil**, before heating: he stands east of it at (21.74, 15.8) facing west. The hammer in the right hand, the
   tongs from the left hand to the billet's end, the billet flat on the anvil's face (about 1 m up). Do hand, tongs and
   billet join? Does the hammer pass through the anvil, the sleeve or the head as he raises it?
2. **At the hearth** (hold right mouse) at (23.4, 14.3): the poker, the stoking arms, the billet inside the fire bed and
   not inside its stone. Its colour from dull to orange to near white: does it read as heat?
3. **The blow** (left mouse): the head should land on the billet (measured 2 cm off), sparks from it, the ring with it. Is
   the stroke too quick or stiff? The arm goes from half raised down in 0.09 s.
4. **The quench** at the trough (20.4, 18.4): the billet in the right hand's tongs at the water, a puff of steam. The puff is
   plain fading squares; it may want a better one.
5. **The view**: it swings to look north from the yard's open side. Does the roof's edge, a post or the smith's own shop get
   between? In first person it goes to third for the work and back after.
6. **The panel** at 1920x1080 and 2560x1080, keys and pad: readable over the glow, not over his hands.
7. **The smith himself** hammers at the same anvil by day (he is at the inn by 18:00), from its west side. Two at one anvil may
   look like smith and striker, or like a muddle. Not solved here; say which.
8. The order page of the card, and the row with a piece that is ready.

Owner (P146): does he like the forge game: the speed of the swing, five blows, the heat in words only?

### One more craft

Built since: section 7.

## 7. The weaver's loom and the potter's wheel (A112)

Branch `claude/cloud-w-crafts-two`. Checked headless only; the props were looked at in the tool's own flat render, not in
the game.

**Why pottery and not tanning.** The tannery sim works by twelve-month pits, and nothing in the walked valley gives a hide.
Pottery has a full catalogue (clays, glazes, kilns, products) in `EnchantingReservedCrafts`, and its fuel and stone are goods
of the one purse.

| Station | Where (Belorgard, seed 11) | Prompt | Buys and sells |
|---|---|---|---|
| The weaver's loom (`weavers_loom`: loom, bench, yarn basket, dye tub) | east of the market, use point (8.6, -23.6) | `[E] Weave at the loom` | the weaver, Mistress Vela Ashcombe by name on the card: a hank of yarn and a bunch of dye plants, 6 a day |
| The potter's wheel (`potters_yard`: wheel, kiln, drying shelf) | by the south cottage, use point (-5.7, 31.1) | `[E] Work at the potter's wheel` | the potter (a role, no townsperson): three lumps of clay and a sack of charcoal, 5 a day |

- **Simple**: one press, "Weave a cloak (3 hours)", "Throw a pitcher (2 hours)".
- **Standard**: recipe (cloak, tunic, wall hanging; pitcher, storage jar, table bowl), stuff (flax or heavy wool; red clay or clay
  with ground stone) and process (undyed, yellow, blue, red; unglazed, yellow slip, white glaze). A dye or a glaze takes its own
  dye plants, clay or charcoal and half an hour more.
- **By hand**: hold the threads between slack and too tight, or the wheel between slow and too fast, and take five passes; each
  pass slips it. The card says in words where it stands. A crooked pass spoils the work.
- **Goods**: yarn is the purse's `cloth` (the flax strip gives it too), dye plants are gathered or bought `herbs`, clay is ledger
  goods, sold by the potter only.
- **The piece** is minted by `craft_reserved_item` with its fibre, dye, clay or glaze. A cloak or tunic is the wearable `clo.cloak` or
  `clo.tunic` in its own colour (`items.json` cuts `woven_*`), put on off the card; a pitcher is a thing to drink from.
- **Worth**: the stuff at what it cost here, 0.7 to 1.0 of it by the care of the work, and 14 coppers for each hour, by the same care.
  A full shelf takes only from the hours. Measured in three worlds over every recipe, stuff and process (126): careful and
  practised 14.0 an hour for the first piece of a day, 10.8 to 10.9 over three; a careful beginner 10.2 to 10.9; one press on
  the first day 1.5 to 10.9; rough work -29.0 to -0.9.
- **Bounds**: three a day a buyer, a day purse (140 copper at the realm's prices, like the smith's, more in a dear town), the glut. The market's
  keeper pays for them out of the same purse and count.
- **People**: the weaver in the cast (Vela Ashcombe) speaks of her loom when asked about herself; when she is away with the levy a
  neighbour minds it and buys from half a purse.
- Things of these two crafts made on the ledger page (`m13_craft_reserved`) now sell to these buyers, not at the old flat rule.

Tests: `test_w_crafts_two_live` (New Journey, E, card rows, F5/F9; planted: care nobody hears, a buyer who forgets his count and purse),
`test_w_crafts_two_pays` (the hours' pay; planted: hours nobody pays for), and NL5 of `test_w_no_money_loop` covers both buyers.

### Photograph (PC, GPU)

New Journey, "A Merchant's Life", seed 11; sleep a night at the Flagon; 07:00 to 10:00, and once at 21:00.

1. **The loom** from about (6, -20) facing south-east to (8.6, -23.6): do the frame, the hung heddles and the blue cloth read as a loom at
   5 m and at 15 m? Do the bench, basket and tub stand on the ground, clear of the market's stalls?
2. **The wheel, the kiln and the shelf** from about (-6, 27) facing south to (-5.7, 31.1): the kiln's embers at 21:00, and whether the thin
   shaft and flywheel read.
3. **The card** at each, simple, standard and by hand (press "Work it by hand", "Start the work by hand", then "Tighten the threads" twice):
   are the bar and its word clear at 1920x1080 and 2560x1080?
4. **The clothes**: weave a cloak, "Put on the undyed flax cloak", close the card, third person. Then red and blue ones, and a tunic of each: is
   the colour the dye's?
5. Nobody works at the loom or the wheel yet: the player stands beside the card. A weaving and a throwing pose are owed (`game/rig`).

### Not built

Glass, carpentry and tanning have no station. Clay cannot be dug by the player. Vela does not walk to her loom to work
(her day is `data/ai/belorgard_residents.json`'s).

## 8. What a cooked dish does, and mending worn gear (A13, P79, P26)

Branch `claude/cloud-w-table`. Checked headless only; nothing here was seen.

### Before

- "Eat" on the pack's page did nothing at all: the page was never given the body (`gear_host` reached no hub), so the thing was
  gone, with no notice, no health and no hunger met; bread and draughts too, and "Lay down" was missing there. The quick bar
  worked. `ValleyEconomyBinding.hub_ctx` gives it now.
- A dish could be eaten from the quick bar, but its profile's buffs were never read (`_consume_ledger_item` looked for a key `buff`
  that no dish has), it fed half a point of hunger, and it never went off (`condition.freshness` stayed 255). The hatch's hot
  meal wrote a `cooked_buff`, which acted only in a `player.needs = full` journey and was shown nowhere.
- Gear did wear: every blow that lands or is taken costs a hit (`ValleyGear`), and worn, damaged and broken pieces do less.
  But a whetstone (4 copper, never used up) or the Realm Ledger's "Mend" made any wreck whole, anywhere, for nothing, and
  the smith who "must remake" a broken piece had no way to be asked.

### Now: the table

- **What it does** comes from the dish's own profile (`TableRules.effect`, `data/ai/valley_table.json`): how well it was cooked
  and of what gives the stamina's pace and the warmth. A hot, quick fire makes it stronger and shorter, spice changes it,
  an underdone or burnt pot (deep way) weakens or spoils it. A burnt pot is now burnt: it used to come out "done".
- **Where he reads it:** the kitchen's card when it is cooked; the dish's tag in the pack ("Fresh. It will be off in 35 hours.
  Eaten now: stamina comes back 12% faster and the cold bites less for 6 hours."); the notice when he eats it; the HUD's
  condition line under the bars while it lasts ("Well fed and warm (5 hours)"); a notice when it has worn off.
- **What it moves:** the hero's own `vitals.regen_per_s` (at most x1.25) and the insulation of the cold rule. At every needs
  setting; with the needs full, hunger too. One meal at a time: a new one takes the old one's place, the hatch's and the
  towns' inns' too.
- **It goes off** by the days since it was cooked (`CraftProfile.compute_freshness`, a cool pack): a stew in a day and a half,
  a pie or a loaf in more than a week. Stale and turning it does less. Spoilt it feeds nobody and he is queasy for two hours
  (stamina comes back a quarter slower: CRAFTING's "queasy", always and milder instead of by a draw); with the needs full it can give the ague, as before. No keeper buys it.
- **Eat it** in the pack (`Eat`), from the quick bar, or off the kitchen's card ("Eat your stew").

### Now: mending

On the forge's card, "Mend worn gear" (`MendRules`, `data/ai/valley_mend.json`, command `station_mend`):

- **By his own hand:** one slip of iron, two for a badly worn piece (a bar makes eight; what is left is kept), and an hour. It
  comes back to 70% of its make with a beginner's hand, near all of it with the best; never above. His mend shows: the piece
  sells as a worn one. Each mend is a little practice.
- **By the smith:** whole, for coin, always dearer than the iron and dearer than a shop would then pay more for the piece.
  He also remakes a broken one. Not while he is away with the levy.
- **A whetstone** (and the ledger page's "Mend", which now asks for one, and the stone at a camp fire) keeps the edge of a blade
  in good order. A worn one wants the forge.

### Not done

- The other buffs of CRAFTING section 9 (hearty, fortified, clear head, soothing) and palate fatigue: no rule in the walked
  world reads them yet. A dish that has gone stale still sells at its full worth until it is spoilt.
- The tag of a spoilt dish still counts what it would have filled ("Fills you"), above the words that say not to eat it.
- Dishes do not show their state on the pack's picture, only in words.

### Photograph (PC, GPU)

New Journey, "A Merchant's Life", seed 11; sleep a night at the Flagon; 07:00.

1. The Flagon's yard kitchen, about (-13.8, -24.2): E, buy, cook. The card's line after cooking is long: does it fit at 1920x1080
   and 2560x1080?
2. The pack (inventory key), the stew clicked: the two lines on its tag, readable, the Eat button still in view.
3. Eat, close the page: the notice, and the condition line under the bars with the time. Does it crowd "Chilled" or "Soaked"?
4. Two mornings later, 07:00, the second stew's tag ("Spoilt. Do not eat it."); eat it: the notice and "Queasy".
5. The forge, about (23.2, 13.6), 09:00, with worn gear: the card with its new row, then the mending page. With two pieces on
   order the first page has eleven rows: does it scroll well?
6. A piece mended by hand in the pack: "Mended by your own hand; it sells for less".

Tests: `test_w_table_live`, `test_w_mend_live` (planted faults: a meal that does nothing; a smith who forgets to charge).
`test_item_loop` IL2 was changed with the whetstone's rule; the reason stands beside it.
