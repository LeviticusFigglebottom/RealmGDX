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
| The war band's muster and the recruiting serjeant (U enlist) | The muster is the player's own men, at the yard's south rail; the serjeant hires the player out to a realm's host and stands east of the yard at (51, 25.5), nothing else within 4 m. One card at a time: the campaign's cards come first | - | Measured on `cloud-z-next3` |

| A war's decree: X's price and U's war | The host is **U's** `war_levy_estimate`; its price is **X's** `directive_cost`; the card shows that sum and the treasury | - | Done |
| A bed in town | **`TownLife.no_bed`** holds the Flagon's two rules (from dusk; not while the watch is after you) for every inn; the clock is `ValleyOrientation.after_rest` | CT's inns ask before they take the money | Done |
| A place found on foot | **Y's sight** (past thin trunks and passers-by) | SK's scouting lengthens it | Done |
| What a forged piece sells for | **W's** worth and glut | SK's perks multiply it once; no second town factor | Done |
| The fine on a crime | **X's** `fine_for` | SK's perk multiplies it (`bounty_for`) | Done |
| The town's election: the Ledger's page and the hustings | **`ElectionCampaignSim`** holds the one campaign of a seat; the seat is `FactionLedger`'s `chair` of the town | CT's `TownElection` opens it for its day and counts it at its hour; until then the Ledger's "count" is refused | Done |
| A trip's hours | one pace, `ValleyRoadTravel._pace_of`, for the card and the clock | - | Done |
| A fall in a dungeon | **DB** tells the story | **X** draws the fade and passes the hours | Done |
| Somebody runs up with news: the war's man (U) and the town's (MQ) | **`WarMessenger.afoot`** says whether the war's is about; he goes first | `ValleyMatters` sends nobody meanwhile; one of the town already on his way finishes, and the war's man waits (`runner_out`) | Done (VM16, planted) |
| New systems in the first hour | **`ValleyFirstHour.may_meet`** and `data/ui/first_hour.json`; what was met is saved in the guided road's own state (`met`) | Every system that reads the key gives its name to `ValleyKeyGate.yields`; life providers are named in the data | One before Marta's welcome, then one in ten minutes (`test_z_one_on_the_way`) |
| Practice in the town (S12: the pell, the practice lock, the ring, a day with the drill-master) | the hours and the day's bound are **`ValleySkillLessons`** (`practise`, `bound_take`, paid by `ValleySkillsLife`); what a post teaches is **`WeaponSkills`** (a training dummy's limits), the rest **`SkillBook.use`** | the stations' own simulators only play the scene | Done |
| Who waits at the muster | **`WarBand.offers`**: the card and the hiring read the same man | - | Done |
| The map: the interface lane's drawn chart (PC) and U's sheet of what he knows | **The chart** (`ui/map/chart_canvas.gd`, the map key) is the one map; **`MapKnowledge`** is the one store of what he knows, and the chart reads it | U's `known_land_page.gd` drew on the same page; it is in the tree but not bound | Open: what U's sheet has and the chart lacks (his own pins and notes, how he knows a road) is for the lead to take over |
| Whose land it is (CT) and the law in force (U) | **`RealmHere`** says whose ground he walks on and tells the crossing; **`RealmLawBook`** holds the laws and cries a change of them in a town | the border post is U's place (`WarPlaces`), its guard CT's (`BorderDesk`), the toll and what is owed M's (`RealmCollectors`) | Done |
| Notices | **`ValleyFirstHour.tell`** paces them: one new system in ten minutes at first, one paced notice on arriving in a town (CT) | - | Done |

## One purse

`ValleySurfaces` holds the purse. `ValleyPurse` keeps the copies equal to it (ItemLedger coin, PropertyDeeds coin,
M8, the family sim); `ValleySession.reconcile_purses` and `ValleyDeeds.reconcile_purse` keep them in step. Coin held
outside it on purpose: X's house chest (a stash), N's homestead till, W's wages owed and the sellswords' debt, W's
craft buyers' day purses (the town's side). `test_z_long_play` LP3: never negative over 30 days.

## One inventory: routing the lanes' goods through `ItemLedger` (INBOX_Z 23:45 ET)

Done by W on `claude/cloud-w-ledger` (2026-12-22). `ItemLedger` goods stacks hold every lane's goods, in one key
`id|freshness|quality[|stolen][|dated]`, with optional `stolen`, `fresh_tick` and `src` saved only when set. Proved in one
played life by `game/tests/w_ledger/test_w_one_ledger_journey.gd` (buy, steal, gather, fish, chest, sleep, save, sell).

| Store | Lane | Now | Test |
| --- | --- | --- | --- |
| Goods in the pack after a theft, the fence's wares | X law | stacks `stall_wares` marked `stolen` (src `x_law`); an honest stall refuses the mark, the watch holds the rows | `test_w_ledger_law` |
| Goods bartered at the theme's places | T B5 | stacks by the theme's good id (src `t_theme`); a part of a unit waits in `ThemeSitesLedger.fraction` | `test_w_ledger_barter` |
| Herbs and mushrooms | W craft | stacks `herbs`, `herb.*`, ... (src `w_gather`); the glade's satchel keeps potency only (`HerbalismSim.trim_to_ledger`) | `test_w_ledger_herbs` |
| The creel, rod, pick and bow | N land | `meat_fish` stacks with `fresh_tick`; the tools are items; the lease stays with the land (a right, not a thing) | `test_w_ledger_land` |
| Building materials on site | N home | stay with the site | - |
| Goods, money and items in the house chest | X property | the AWAY container `storage_chest_id`; every good and item goes in and out by the card | `test_w_ledger_chest` |

## Open, for the PC and the owner

- Soak: classic 5 of 6 and v2 5 of 6 with `160c803b` (see `docs/WORLD_VITALITY.md` run Z).
- The purse: Belorgard starts with 2000 and gets 160 a day, and that stays (the lead, 22 December); demand for the same goods is to fall instead (N, W).
