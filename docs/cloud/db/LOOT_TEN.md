# Cloud DB play, item 4: loot over ten dungeons

A New Journey hero clears ten site dungeons in a row through the live loot path, and the run is judged by the gear's
own numbers against his kit, the smith and the towns' prices. Code: `game/world/dungeons/db/tools/site_loot_ten.gd`
(`SiteLootTen`); test: `game/world/dungeons/db/tests/test_db_loot_ten.gd` (registered in
`tools/ci/run_godot_headless_ci.ps1`, ~12 s, headless, no scene).

## How it is measured

- **The hero**: `CreatorRules.finalize` of a discipline (blade, bow, staff, hybrid), `StartGear.plan_creator` granted by
  `StartGear.grant_into` into a real `ItemLedger` (steel arming sword and heater shield, recurve bow, spell staff, a
  rondel dagger, gambeson or leather jack: what New Journey gives). Start coin 130 cp is not counted as found.
- **The ten dungeons**: real plans (`SiteDungeonPlanner.plan`) of a kind mix in a size (tiers 1-2 "small", 3-5
  "large"), plus a long road (tiers 1 to 6, ten kinds) and a dragon road (ends at `dragon_roost`). 12 runs x 3 world
  seeds = 36 runs. Every reward room is opened and every boss slain through `SiteLoot.after_progress` (the same call
  `ValleySession.record_site_dungeon_progress` makes): the `SiteLootRoller` manifest, granted by the ledger command
  `add_site_find`, with the world's memory (`SiteLootBook`). The session is a stand-in holding the real ledger and
  `SiteDungeonSave` (as `test_db_loot_roller` does).
- **What each find is to him** (`SiteLootTen._judge`):
  - *wanted and used*: a weapon with more damage a minute (GearCatalog.stat_rows damage x blows a minute) than his best
    of its family, by 3%; a shield that turns more; armour that raises his protection (`PlayerGear.turned` over head,
    torso, arms, legs x cut, pierce, crush, set ward included) or fills an empty place. He wears it at once.
  - *opens play*: a tool, a chart, a keepsake to give back, a book that teaches a boss. *read*: a book with no boss.
  - *sold*: gear worse than his kit the smith pays 20 cp or more for (`ItemTrade.SHOP_PAYS` x `GearCatalog.price_cp`).
  - *thrown*: gear worse than his kit that sells for under 20 cp.
  - *no buyer*: relics and curio uniques: `ItemTrade.refuses` turns every curio away, so they are trophies only.
- **The smith** (W's side, read, not changed): every weapon, shield and armour find beside the best of 24 pieces of
  the same base the city smith's rack makes (`GearMaker` at "rich", the wealth `ItemTrade` stocks a city at), and the
  best weapon found beside the best weapon on that rack (a steel stiletto, 3629 damage a minute). The station forge's
  best (`StationCraft`'s arming blade, steeled, brine and blue temper, skill 80) is computed too (2462, fine).
- **The town's prices** (read from their owners): a horse 150 cp (`data/ai/mounts.json`, Harrow's Stable), the deeds
  (`ManorEstateSim.ESTATE_TIERS`: cottage 240, Town Merchant House 620, manor 1450), good armour 951 cp (the smith's
  ask for a hauberk and an open helm), the smithy's day 72 cp (two shifts of `ValleySurfaces.WORKPLACES.smithy` 24 cp
  + `TradeSkills.MAX_SHIFT_BONUS_CP`). Goods are valued at the market's buying price (75% of `BASE_PRICES`); goods with
  no market (hides, bones, grave dust, pearls, shards, glimmer, smuggled casks, drake scales) are crafting stacks, not
  counted as coin.

## The bands (test_db_loot_ten, all pass)

| id | band | measured (36 runs) |
|---|---|---|
| LT1 | he takes up at least 3 finds at once | 4..17 |
| LT2 | at most 3 thrown; at most 8 of no use (thrown + no buyer) | thrown 0..2; no use 0..8 (8: the dragon road) |
| LT3 | no find past 1.02x the city smith's best of its base; best weapon found at most 1.02x the rack's best | 1.00x; 1.00x |
| LT4 | coin + market goods of ten ordinary dungeons: at least a horse (150), under a house in town (620); the dragon road under the manor (1450) | 160..604; dragon 1050..1330 |
| LT5 | the same seed gives the same run | yes |
| LT6 | planted fault: uniques made gilt masterwork (a `tier` on the row) must fail LT3 | caught, 1.11x |
| LT7 | planted fault: coin and goods x10 must fail LT4 | 3 of 3 caught (2620 cp) |

`godot --headless --path game --script res://world/dungeons/db/tests/test_db_loot_ten.gd -- --table` prints the table
below.

## The table (after the changes)

"found" = coin + market goods; "with gear sold" adds what the smith pays for the gear he does not use; "strongest find
vs smith" = the highest ratio of a find to the city smith's best of its base; "buys" = what "found" buys in town.

| run | seed | hero | tiers | finds | wanted and used | opens play | read | sold (cp) | thrown | no buyer | coin | goods | found | with gear sold | strongest find vs smith | best weapon found | buys |
| tombs_small | 1 | blade | 1-2 | 13 | 5 | 5 | 0 | 2 (499) | 0 | 1 | 166 | 96 | 262 | 761 | 1.00 | The Seventh Knife 2573 (0.71 of wpn.short.stiletto) | horse, cottage |
| tombs_small | 2 | blade | 1-2 | 17 | 5 | 7 | 0 | 2 (423) | 0 | 3 | 161 | 0 | 161 | 584 | 1.00 | Sorrowmere 2600 (0.72 of wpn.short.stiletto) | horse |
| tombs_small | 3 | blade | 1-2 | 12 | 6 | 3 | 0 | 1 (225) | 0 | 2 | 161 | 60 | 221 | 446 | 1.00 | Sorrowmere 2600 (0.72 of wpn.short.stiletto) | horse |
| tombs_large | 1 | staff | 3-5 | 23 | 7 | 12 | 0 | 1 (304) | 0 | 3 | 276 | 156 | 432 | 736 | 1.00 | The Seventh Knife 2573 (0.71 of wpn.short.stiletto) | horse, cottage |
| tombs_large | 2 | staff | 3-5 | 22 | 7 | 9 | 0 | 1 (304) | 0 | 5 | 276 | 156 | 432 | 736 | 1.00 | Sorrowmere 2600 (0.72 of wpn.short.stiletto) | horse, cottage |
| tombs_large | 3 | staff | 3-5 | 21 | 6 | 10 | 0 | 2 (423) | 0 | 3 | 257 | 180 | 437 | 860 | 1.00 | Sorrowmere 2362 (0.65 of wpn.short.stiletto) | horse, cottage |
| beasts_small | 1 | bow | 1-2 | 12 | 5 | 4 | 0 | 2 (130) | 1 | 0 | 106 | 54 | 160 | 290 | 1.00 | Huntmaster Corve's Spear 2543 (0.70 of wpn.short.stiletto) | horse |
| beasts_small | 2 | bow | 1-2 | 12 | 8 | 3 | 0 | 1 (108) | 0 | 0 | 107 | 168 | 275 | 383 | 1.00 | Huntmaster Corve's Spear 2543 (0.70 of wpn.short.stiletto) | horse, cottage |
| beasts_small | 3 | bow | 1-2 | 15 | 8 | 6 | 0 | 1 (108) | 0 | 0 | 102 | 234 | 336 | 444 | 1.00 | Huntmaster Corve's Spear 2543 (0.70 of wpn.short.stiletto) | horse, cottage |
| beasts_large | 1 | blade | 3-5 | 17 | 6 | 8 | 0 | 3 (472) | 0 | 0 | 192 | 252 | 444 | 916 | 1.00 | Huntmaster Corve's Spear 2799 (0.77 of wpn.short.stiletto) | horse, cottage |
| beasts_large | 2 | blade | 3-5 | 23 | 6 | 13 | 0 | 3 (491) | 0 | 1 | 224 | 348 | 572 | 1063 | 1.00 | Huntmaster Corve's Spear 2799 (0.77 of wpn.short.stiletto) | horse, cottage |
| beasts_large | 3 | blade | 3-5 | 18 | 6 | 9 | 0 | 3 (508) | 0 | 0 | 189 | 228 | 417 | 925 | 1.00 | Huntmaster Corve's Spear 2799 (0.77 of wpn.short.stiletto) | horse, cottage |
| delvers_small | 1 | hybrid | 1-2 | 11 | 4 | 5 | 0 | 1 (86) | 0 | 1 | 178 | 219 | 397 | 483 | 1.00 | Coalbiter 1780 (0.49 of wpn.short.stiletto) | horse, cottage |
| delvers_small | 2 | hybrid | 1-2 | 12 | 4 | 6 | 0 | 1 (100) | 0 | 1 | 150 | 240 | 390 | 490 | 1.00 | Coalbiter 1958 (0.54 of wpn.short.stiletto) | horse, cottage |
| delvers_small | 3 | hybrid | 1-2 | 13 | 4 | 6 | 0 | 1 (86) | 0 | 2 | 154 | 225 | 379 | 465 | 1.00 | Coalbiter 1780 (0.49 of wpn.short.stiletto) | horse, cottage |
| delvers_large | 1 | bow | 3-5 | 19 | 5 | 9 | 1 | 1 (86) | 0 | 3 | 251 | 177 | 428 | 514 | 1.00 | Emberheart 2225 (0.61 of wpn.short.stiletto) | horse, cottage |
| delvers_large | 2 | bow | 3-5 | 17 | 5 | 8 | 1 | 1 (86) | 0 | 2 | 259 | 249 | 508 | 594 | 1.00 | Emberheart 2225 (0.61 of wpn.short.stiletto) | horse, cottage |
| delvers_large | 3 | bow | 3-5 | 17 | 5 | 7 | 1 | 1 (100) | 0 | 3 | 245 | 267 | 512 | 612 | 1.00 | Emberheart 2025 (0.56 of wpn.short.stiletto) | horse, cottage |
| water_small | 1 | staff | 1-2 | 12 | 8 | 4 | 0 | 0 (0) | 0 | 0 | 148 | 54 | 202 | 202 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse |
| water_small | 2 | staff | 1-2 | 12 | 8 | 2 | 0 | 2 (217) | 0 | 0 | 174 | 78 | 252 | 469 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| water_small | 3 | staff | 1-2 | 14 | 10 | 3 | 1 | 0 (0) | 0 | 0 | 169 | 36 | 205 | 205 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse |
| water_large | 1 | hybrid | 3-5 | 26 | 9 | 14 | 0 | 0 (0) | 0 | 3 | 260 | 180 | 440 | 440 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| water_large | 2 | hybrid | 3-5 | 23 | 9 | 13 | 0 | 1 (138) | 0 | 0 | 265 | 126 | 391 | 529 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| water_large | 3 | hybrid | 3-5 | 27 | 8 | 16 | 0 | 1 (138) | 0 | 2 | 239 | 156 | 395 | 533 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| vaults_small | 1 | bow | 1-2 | 15 | 6 | 4 | 1 | 3 (347) | 0 | 1 | 158 | 108 | 266 | 613 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| vaults_small | 2 | bow | 1-2 | 18 | 7 | 6 | 1 | 2 (209) | 0 | 2 | 144 | 183 | 327 | 536 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| vaults_small | 3 | bow | 1-2 | 14 | 7 | 3 | 0 | 2 (209) | 0 | 2 | 156 | 150 | 306 | 515 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| vaults_large | 1 | blade | 3-5 | 26 | 9 | 12 | 1 | 1 (79) | 0 | 3 | 232 | 342 | 574 | 653 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| vaults_large | 2 | blade | 3-5 | 29 | 9 | 15 | 2 | 1 (79) | 0 | 2 | 214 | 267 | 481 | 560 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| vaults_large | 3 | blade | 3-5 | 28 | 9 | 14 | 2 | 1 (79) | 0 | 2 | 241 | 363 | 604 | 683 | 1.00 | The Gutter-King's Knife 3305 (0.91 of wpn.short.stiletto) | horse, cottage |
| long_road | 1 | hybrid | 1-6 | 39 | 15 | 17 | 1 | 3 (306) | 1 | 2 | 228 | 282 | 510 | 816 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| long_road | 2 | hybrid | 1-6 | 41 | 17 | 13 | 1 | 5 (649) | 2 | 3 | 209 | 282 | 491 | 1140 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| long_road | 3 | hybrid | 1-6 | 40 | 17 | 15 | 1 | 3 (322) | 1 | 3 | 202 | 150 | 352 | 674 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage |
| dragon | 1 | blade | 2-5 | 37 | 13 | 11 | 1 | 4 (512) | 1 | 7 | 686 | 573 | 1259 | 1771 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage, town house |
| dragon | 2 | blade | 2-5 | 35 | 15 | 10 | 3 | 2 (354) | 1 | 4 | 657 | 393 | 1050 | 1404 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage, town house |
| dragon | 3 | blade | 2-5 | 32 | 14 | 10 | 2 | 2 (354) | 0 | 4 | 709 | 621 | 1330 | 1684 | 1.00 | The Gutter-King's Knife 3629 (1.00 of wpn.short.stiletto) | horse, cottage, town house |

## Before (shipped READY data, a8d88b7b, seed 1)

| run | used | no buyer | coin | goods | with gear sold |
|---|---|---|---|---|---|
| tombs_small | 3 | 13 | 1462 | 414 | 2101 |
| tombs_large | 5 | 20 | 4695 | 1572 | 6816 |
| beasts_small | 7 | 2 | 720 | 294 | 1122 |
| delvers_large | 5 | 12 | 4196 | 2064 | 6360 |
| water_large | 8 | 10 | 5726 | 1848 | 7574 |
| long_road | 17 | 11 | 4340 | 2103 | 6641 |
| dragon | 14 | 13 | 5588 | 3231 | 9281 |

Every run bought the manor (1450) several times over; a tomb run gave 13 to 20 relics no one buys (and the same
saint's finger-bone again and again). No find outclassed the smith even then (uniques at "noble" reached the same best
as the rich rack in these samples, but sold at masterwork prices).

## Changes (DB's loot data and code only)

`data/dungeons/db/loot_rules.json`
- room coin `room_cp` [[3,7],[3,8],[4,10],[5,12],[6,14],[7,16]] (was [[6,24]..[55,170]]); a site's rooms `site_cp`
  [9,11,12,13,14,15] (was [60..800]); `boss_cp_max` 70 (700); `boss_tier_mult` [0.9,0.95,1,1,1.05,1.1] (flatter:
  small sites pay a little more, deep ones less); the dragon's ceilings `ceiling_hoard_cp` 800 (2400),
  `ceiling_site_cp` 900 (3200); `keepsake_reward_max` 40 (200).
- rooms: a hoard gives no goods stack and no relic (coin and meant things); a cache's goods stack is there 15 times in
  100 (`goods_pct`, new, read by `SiteLootRoller._room_slice`); a relic room draws unique 1, relic 1, keepsake 2, set 2,
  lore 2, none 3 (was unique 3, relic 4, ...).

`data/themes/fantasy/dungeons/loot.json`
- boss hoards' coin about a tenth (barrow [10,19] .. smugglers [13,26]; beasts' dens [6,12]..[7,14]); one goods stack
  each (dragon two); the dragon's hoard [400,700] (was [1500,2300]).
- goods counts 1..2 of market goods (iron, stone, cloth, tools 1), fine goods (luxury, 80 cp) the rarest row of each
  dweller (weight 1 of 6..8); the dragon's fine goods [1,2] (x2 in the grand hoard).
- keepsake thanks 12..28 cp (were 30..70).
- `wealth.unique` "rich" (was "noble"): a unique is as good as the best the city smith makes, never better.
- beasts' coin x0.5 (was 0.3), so a den is not worth less than a horse over ten.

Code (DB's files): `SiteLootRoller._room_slice` (`goods_pct`), `SiteLootRoller._boss_slice` (the boss's things after
its unique: set, book, then relic), `SiteLoot._grant` (a relic already in the pack is not given again, as books),
`SiteLootGrant.make` (a row may name a material `tier`: the uniques' power knob, and the planted fault's lever).
`test_db_loot_roller` LG5 reads the locket's thanks from the row instead of the old literal 45.

## Not measured / open (for the lead)

- **The town's bounty was the money. Changed on 25 December 2026** (QA, AUDIT_10 row 9: one hold worth twelve trading days). It paid
  250 cp for any place, and the old boss engine (`BossEncounterSim.claim_relic`) paid 240 to 340 more for every lord with a name, told
  to nobody. Now the bounty goes by size (`loot_rules.json` `caps.bounty`: den 50, hold 90, delve 160, deep delve 250) and the engine
  pays nothing for a lord slain in the flesh. In all, rooms and hoard and bounty: a den 63, a hold 106, a delve 183 on the mean of
  every kind (before: a named lord's den about 350); a trading day clears 2 to 41, a good errand 75. `test_db_purse` counts it place
  by place and tells any coin nobody named. The dragon's hoard is as it was. What he sells afterwards is not counted here.
- **Relics and curios have no buyer** (`ItemTrade.refuses`: "I would not know what to give you for it"): their catalogue
  `value` is never realised. A jeweller or the fence buying curios (Items lane) would turn them from trophies into
  money; then their value bands should be checked against the house as here.
- Gear the hero does not use sells for 0..649 cp at the smith (fine-band rich pieces: a mail shirt ~196 cp); "with gear
  sold" passes the house in some large runs. Not a band yet: it is the merchants' own price.
- The hero's choice is by numbers only (damage a minute, protection); he does not weigh a shield given up for a
  two-handed weapon, nor his discipline's style.
- Not played live (no scene): the path is the live call, but rooms are opened in plan order without fights.
- `test_db_loot_reach` (live): DL0-DL4 pass, DL5/DL6 fail: the reward point on level 1 of the second site gave no
  result at all (empty toast, so the room was never used: the stair or the point, not the loot data). Not checked
  whether it fails on a8d88b7b too.
