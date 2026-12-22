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
3. The Flagon's yard kitchen prop at about (-13.8, -24.2), daylight (next morning, 09:00): since cloud W looks it is
   a stone yard hearth with its fire, crane, pot and smoke hood between a barrel and a crate (docs/cloud/w/LOOKS.md,
   Photograph 7).
4. The wise-woman's bench at about (-22.0, 15.0), 09:00 and 21:00: since cloud W looks the still stands behind it
   (furnace glow, copper in fine cells, steam; docs/cloud/w/LOOKS.md, Photograph 8): does it read as an apothecary's
   bench by the cottage?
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
