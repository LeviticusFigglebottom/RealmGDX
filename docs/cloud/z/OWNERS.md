# One owner, one source of truth (cloud Z, 2026-12-22)

Where two lanes built the same kind of thing for Belorgard, this is who owns it on `claude/cloud-z-all`, what the
other side does now, and what is still open. Checked by `game/tests/z/test_z_belorgard_fit.gd` (where things stand
and who answers the interact key) and `game/tests/z/test_z_long_play.gd` (30 days of play with every system on).

## The pairs

| Pair | Owner and source of truth | The other side | State |
| --- | --- | --- | --- |
| Road encounters: Y (wild director) and W (road travel) | **Y chooses** who is met on a trip and on a walk (`WildEncounters`, `data/surfacing/wild_encounters.json`); **W stages** the scene on arrival for the kinds it has scenes for (`director_stage` in `data/travel/road_travel_live.json`) | The old Wave 8 `ValleyRoadEncounters` (salt caravan, road patrol, minstrel) is only reached through its rehost props; the ferry meets nobody (W) | Done. Open: W's road party and a Y walk-in encounter do not check each other (a walk-in can be drawn while W's party stands, if the arrival point is outside the town's 85 m); a road party is not restored from a save |
| War band (W) and companions (X) | **`WarBand`** holds who follows the player; a recruited companion is a band member with the same id; `CompanionParty` (4) is a cap inside the band's (6-20) | N's pets follow by their own whistle and are not band members (by design) | Done |
| House (X) and homestead (N) | Sleeping has **one path**: `ValleySurfaces.rest_at_home`, then `ValleyOrientation.after_rest` (the clock to first light, eight hours by day), then `ValleyNeeds.after_sleep`; X owns bought houses (deed, hearth, chest, upkeep, lodger), N owns plots built from plans (stages, furniture slots, the shop) | X's house used to move the clock by its own code and the needs never heard of the night (fixed, `7ae2e014`) | Open: N's homestead bed does not bind the hearth (`PropertyDeeds.set_hearth_home` is for deeds only); an X cottage is not a family home for N's family (`ValleyFamily._home_node` reads N only); two furnishing models |
| Crafting (W), land and livelihoods (N), the forge shift (X) | The town's **price board** (`surfaces.market.price_mult_bp`) is the one market: N's produce buyer writes its glut there; W's craft buyers read it (`StationCraft.town_factor`) and keep their own day caps and purses | X's forge shift is the day labour at the smithy; W's forge station stands 2.6 m from it; the key goes to the nearer (`legacy_key_action`, the PC's `forge_first`) | Open: smithing skill is counted twice (`StationCraft.skill_by_slot` and X's `TradeSkills`) |
| Taverns (N) and talk (P), companions (X) at the Flagon | **`ValleyTalk`** is the one way to talk to a resident (N's courtship decorates it); a companion's card has its own lines | The interact key: systems that read it themselves yield to a nearer thing of the valley's (`ValleyKeyGate`) | Done |
| Courts: X's assize and W's court | Two roles, kept: **X** judges the player (the watch's arrest, the assize 3.5 m from the assize waystone), **W** lets a lord judge the town's people (the bench by the same waystone, 12 m away) | - | Kept as two; a photo should show they read as two places |
| The interact key | **`LivingValley.interact_candidates()`** and its pick; eight systems that still read the key themselves (W muster, siege lines, sellswords, muster field; N family, homestead, boats; horses) yield to a nearer pick (`ValleyKeyGate`); the old Flagon/smithy/barrow uses are one rule, `legacy_key_action`, and the HUD names what it does (FIT8) | - | Done. Open (PC lane HUD): the old uses act 6-8 m out while their prompt shows at 3 m (E rests, descends or works with no words on the HUD at 208/108/36 grid spots) |
| Toasts | **`ValleyHUD.show_toast`**: a toast that comes before the last one could be read stacks above it (three lines, newest first) | - | Done (0 of 198 erased in 30 days) |
| Theme dialogue | **`data/themes/<theme>/dialogue`** (T's B5 data theme) | P's pack folder `game/themes/<theme>/data/dialogue` is gone; its town talk moved | Done |
| The war band's muster and the drill-master | The muster stands at the training yard's south rail, level with Ser Aldric's post; the drill-master keeps the ground west of the drill ring | - | Done (INBOX_Z item 6) |

## One purse

`ValleySurfaces` holds the purse. `ValleyPurse` keeps the copies equal to it (ItemLedger coin, PropertyDeeds coin,
M8, the family sim); `ValleySession.reconcile_purses` and `ValleyDeeds.reconcile_purse` keep them in step. Coin held
outside it on purpose: X's house chest (a stash), N's homestead till, W's wages owed and the sellswords' debt, W's
craft buyers' day purses (the town's side). `test_z_long_play` LP3: never negative over 30 days.

## One inventory: routing the lanes' goods through `ItemLedger` (INBOX_Z 23:45 ET)

The items lane owns the inventory (`ItemLedger`; the K sheet's `CharacterInventoryModel` reads it). Its one-inventory
change ("one ItemLedger inventory, gear by who you are") is being gated now, so the routing below is written against
it and is the next Z step once it lands. Today these stores are outside it and not on the K sheet:

| Store | Lane | Where | Route |
| --- | --- | --- | --- |
| Goods in the pack after a theft, the fence's wares | X law | `CcSession.underworld.items_by_slot` (`ValleyLaw.pack_goods`, `offer_to_stall`) | ItemLedger items with a `stolen` flag; the honest stall reads the flag |
| Goods bartered at the theme's places | T B5 | `ThemeSitesLedger.inventory` (PLYR `theme_sites`) | ItemLedger commodity stacks by good id |
| Herbs and mushrooms for brewing | W craft | taken from the gather sim's records (`StationCraft._take`) | ItemLedger stacks, gathered into it at the gather |
| The creel (fish and its freshness), rod, tools, the pen's lease | N land | `FarmingFishingSim`, `valley_land` | ItemLedger items (freshness is already an ItemLedger notion: `compute_item_freshness`) |
| Building materials on site | N home | `valley_homestead` | stay with the site (they are the building, not the pack); shown on the site's card |
| Goods in the house chest | X property | `PropertyDeeds` stash | a container in ItemLedger owned by the house (moving goods is a transfer, not a copy) |

## Open, for the PC and the owner

- Soak: classic 5 of 6 and v2 5 of 6 with `160c803b` (see `docs/WORLD_VITALITY.md` run Z).
- `test_walked_valley_soak` (P) needs recalibrating on the fixed clock (it was tuned on a Chronicle that ran twice a day).
- Memory: a night's autosave keeps about 3 MB in the walked scene (`STATUS_Z.md`).
