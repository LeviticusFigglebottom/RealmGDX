# Town life: what happens inside a town's buildings (cloud CT)

The owner's bar: at least thirty kinds of building that fully work, with staff, hours, stock and something fun to do,
reached in the walked world by walking to the door and pressing interact. This file is the contract every part of
the lane writes against.

## 1. Files

| file | what |
|---|---|
| `data/themes/fantasy/towns/town_life.json` | shared tunables and words: `kinds_order`, tiers (`kinds_max` per tier), friendship, the restock loop, the price band, crisis order, Belorgard's places, card words |
| `data/themes/fantasy/towns/kinds/<id>.json` | one kind of business (section 3); one file each so parallel work never touches the same file |
| `game/world/townlife/town_catalog.gd` | `TownCatalog`: loads the theme's files, `validate()` (C01..C10, the twin of `tools/town_life/town_lint.py`) |
| `game/world/townlife/town_model.gd` | `TownModel`: pure rules. `plan_town` (which businesses a town has, and why), `hours_of` / `is_open`, `rows_of` / `stock_mean` / `restock` (the loop back), `price_of` (inside the band), `greeting`, `acts_for`, `resolve` (an act's outcome, seeded) |
| `game/world/townlife/town_life_log.gd` | `TownLifeLog`: per-slot save, PLYR `town_life` (shelves as left, friendship, acts done today, buffs, fame per town, bag, and `parts` for each part's own record) |
| `game/world/townlife/town_life.gd` | `TownLife`: the ValleyLife provider `townlife`. Places businesses in the world (Belorgard's landmarks; the region's settlement records by building type), the prompt, the card (main, buy, sell, acts), the effects through the one purse, the needs, the rest, the law |
| `game/world/townlife/tests/test_town_model.gd` | model test (headless, no world) |
| `game/tests/townlife/test_town_life_journey.gd` | end to end from New Journey with player commands only |
| `game/tests/townlife/test_town_joins_a.gd` | the joined old sims (Royal Mint, Craft Guilds, Market Auctions, Plague Medicine, Academy and Universities) as acts at the changer, guildhall, market hall, hospital and academy, pressed from New Journey by player commands |
| `game/tests/townlife/test_town_joins_b.gd` | the joined acts of the library, theatre, arena, bathhouse and brewery (from the Library Press, Travelling Troupes, Grand Tournament and Festival Tourneys, Thermal Bathhouse and Culinary Brewing sims), from New Journey with player commands only |

Core code names no kind, no good and no place: every noun is in the theme's data (theme_lint).

## 2. How it is reached

Title -> New Journey -> Belorgard. Walk to a business's door (Belorgard: `valley.places`, at its landmarks), face it:
the HUD says `[E] Shop at Hobb's Sundries` (or `(shut: opens at 08:00)`). Interact opens the card: the keeper's
greeting (a crisis line while one is on), hours, keeper, what they think of you, your purse; Buy, Sell, the kind's
acts, the thief's act, the lord's act (rank 3+ in the home realm), the friend's favour (friendship 50+), Leave.

## 3. A kind file

```
{
 "id": "<same as file name>",
 "doc": "...",
 "from": "...",                           optional: the realm-house sim whose rules a kind's acts were joined from (its file, and which act came from which rule); the sim's code stays as it is
 "types": [structure type ids from data/structures that can host it],
 "frontage": true,                        default true: may take a free frontage building (top.frontage_types) when no building of its own type is free; false for kinds that need their own structure (a tower, a wharf)
 "over_cap": false,                       true for a trade kept only in its own house: it does not count against the tier's kinds_max, so it takes no place from a shop
 "look_role": "merchant",                 how the keeper is dressed where he is drawn (NpcAssembler role; HomeVisits, the trade houses)
 "tier_min": "hamlet|village|town|city|metropolis|capital",
 "rarity": 0.0,                           optional: a seeded share of towns that could have it and do not
 "needs": {"wealth_min": 0, "trades_any": [..], "facts": [..]},   the Chronicle's reasons
 "why": "{town} ...",                      optional: why it is here, words
 "words": {"noun", "verb" (the prompt's verb), "names" [forms with {owner} {town}], "greet" [..],
           "crisis": {crisis id: line}},
 "staff": [{"role", "shift": "day|night|evening|always", "n": int or [lo, hi]}],   the first is the keeper
 "hours": {"open": 0..24, "close": 0..24},  open == close or 0..24 = always; close < open runs past midnight
 "stock": [{"id", "words", "price", "qty": [lo, hi], "use": {effect key: value, ...}}],
 "buys": [market good ids], "buy_bp": 9000,  what the keeper buys from you, at buy_bp of the market's price
 "till": [poor, common, well_off, rich],   the keeper's coin
 "from": "...",                           optional: which old realm-house simulation's rules an act or row came from (words, not read by code)
 "acts": [act, act, ...],                 at least two, each fun by itself
 "thief": act (gone while the door is barred, unless open_only is false; then `break_in` of town_life.json stands instead), "lord": act (rank_min), "friend": act (min_friend),
 "wealth": [4 rows: {"price_bp", "stock_bp", "add": [stock rows], "drop": [row ids]}],
 "culture": {culture id or style family (anglo, norse, latin, fey, mixed): {"add", "drop", "price_bp", "stock_bp", "words": {"greet": [..]}}},
 "crisis": {siege|fire|plague|famine|war|unrest: {"price_bp", "stock_bp", "drop", "hours"}}
}
```

An act: `{"id", "label", "hint", "cost" (copper, paid first), "once_per_day", "open_only" (default true except the
thief's), "crises" (optional [crisis ids]: the act is offered only while one of them is on in the town, e.g. a watch on
the plague cordon; lint C09 checks the ids), "effects": [..]}` or with `"chance": {"p", "friend_bp" (per friendship point), "busy_bp" (at busy hours),
"win": [..], "lose": [..], "win_text", "lose_text"}`, or `"handler": "<part>"` (a part's code does it: arena, bank,
own). Effects are one-key objects:

| key | value | what |
|---|---|---|
| `coin` | int | copper into (+) or out of (-) the one purse |
| `good` | [market good id, n] | market goods (grain, meat_fish, timber, stone, iron, tools_weapons, cloth, luxury) |
| `keep` | id | a small thing in the slot's bag (rope, a charm) |
| `eat` | {nutrition, buff?: {id, label, hours, stamina, warmth}} | a meal (needs_consume food, with a cooked buff) |
| `drink` | amount | a drink (needs_consume drink) |
| `tire` | minutes | an hour's work wears you (ValleyNeeds.note_work) |
| `sleep` | true | sleep until morning (ValleyOrientation.sleep_until_morning) |
| `cure` | remedy id | cure_disease |
| `heal` | 0..1 | a share of the player's health back |
| `buff` | {id, label, hours} | a timed state other kinds read (`haggled` cuts prices a tenth) |
| `bless` | blessing kind | the day's blessing (section 8): one a day at whichever shrine |
| `friend` | int | the keeper's friendship (clamped) |
| `fame` | int | the slot's name in this town |
| `debt` | int | owed to this business: the card offers "Settle what you owe"; no act that gives credit while any is owed (test_town_credit) |
| `till_take` | 0..1 | a share of the till into the purse (the lord's levy) |
| `steal` | n | the first row in stock goes to you, unpaid |
| `standing` | deed kind | the realm's standing (ProgressionWorld.dispatch_deed) |
| `law` | deed kind | a deed in the town's book (ValleyDeeds.record: theft, assault...) |
| `rumour` | true | the rumours provider tells one |
| `toast` | text | a line on the HUD |

**How long an act takes** (QA AUDIT_4: "an hour's carrying" took none). `minutes` (0..720): the valley's one clock moves by that when it is done
(`ValleyOrientation.pass_minutes`), and from half an hour on the button says it. A night's work names `from_hour` and `until_hour` instead: on offer
between them, and it lasts until the second. Named by neither: `act_minutes` in town_life.json (10). An act that is a night's sleep has the sleep's
hours; a part's page (`handler`) moves no time unless its act names `minutes`. The keeper likes an act once a day, however often it is done. Lint: C14, an
act whose words name a length and whose data do not; C15, a game that can be played all day and pays on average.

**Who comes on market day.** `visitors/<id>.json` has a kind's shape (and `stand`, its props), but no house: it is not in `kinds_order`, no town plans it, and `town_life.json`
`visitors` says how many stand on Belorgard's square on the seventh day, where, and from when they are spoken of (TownVisitors). Lint: V01 to V03.

**Work one person gives** (SP G136). `themes/<theme>/quests/giver_work.json`: errand rows with a `giver`, asked for, taken and handed in by talk (ValleyTalk), kept by
`ValleyErrands` as journal entries, never on the notice board. Goals: goods brought to the giver, or word carried (`tell`) to a person by speaking with them. Belorgard has a
temple but no guild hall and no manor: the guild's work is given by its clerk, the lord's by the knight who rules there, where their day has them.

## 4. Parts (handlers)

A part registers `TownLife.add_handler(name, obj)`; `obj.handle(tl, lv, biz, act, ctx) -> {ok, text, effects}` runs
an act with `"handler": name`; `obj.choose(tl, lv, biz, id)` answers card choices whose id starts with `name:`
(the part shows its own page with `tl.show_page`). A part keeps its per-slot record in
`TownLifeLog.part(slot, name)`; world-shared state (a bank's vault, the arena's champion) is derived from the seed and
the day, or kept in the same record. `rhythm` answers `rhythm_at(tl, lv, sid) -> {hours: {kind: {open, close}},
market_day, feast, curfew, bells}`.

## 5. The loop and the bounds (VISION 2.1)

- Shelves and till: mean from the kind's rows, wealth, culture, crisis; each day `restock.toward_mean_per_day` of the
  gap back. Selling to a keeper empties the till; it refills by the same loop.
- Prices: row price x wealth x culture x crisis price_bp, less friendship and haggling, inside `price_band`.
- Friendship: -100..100; custom raises it a little, theft and a lord's levy drop it; below `banned_below` the door is
  shut to you (it rises back only through a friend's word or time: future).
- A crisis is read from the walked town's reasons (TownPressure) and the fever; a region town's from its Chronicle row
  through the same TownPressure, again each hour of the Chronicle, plus its province's plague (`TownSizes.live_crises`,
  `sizes.json` `crisis_of_reason`; `test_town_crises`: a real siege begins and ends with no replan). It lasts as long as
  its cause.

## 6. Parts in the lane (registered in `town_parts.gd`)

| part | file | data | what |
|---|---|---|---|
| `arena` | `parts/town_arena.gd` | `kinds/arena.json` (`arena` object) | the day's bill (classes, team fights, beasts, unarmed nights, title nights), odds with a margin, bets, a round-by-round duel, prizes, sponsor, the named champion |
| `bank` | `parts/town_bank.gd` | `kinds/bank.json`, `kinds/money_changer.json` (`bank` objects) | accounts per town with interest, the guarantee, loans and default, letters of credit, ventures, vault robberies (likelier in unrest and war), marks between towns, the weighing game |
| `brew` | `parts/town_brew.gd` | `kinds/alchemist.json` (an act's `brew` block) | rent the alchemist's bench and brew through StationCraft (simple mode); the item lands in ItemLedger |
| `blessing` | `parts/town_blessing.gd` | `blessings.json` | what a prayer gives (section 8) |
| `penance` | `parts/town_penance.gd` | `penance.json` | confession in the temple, and three ways to make a bad name lighter (section 10) |
| `own` | `parts/town_own.gd` | `own.json` | buy or found a business, markup, staff with traits, the rival, the levy, weekly takings (the first week counts from the day it began), a buyer after a bad run. In Belorgard a founded one stands by the market cross (`found.valley_frontage`, kept free by market day's traders) with the goods of `found.stand`; whoever is hired stands behind it in the kind's hours (`look`). Lint O01, O02 |
| `rhythm` | `parts/town_rhythm.gd` | `rhythm.json` | market days, rest days, feasts (the culture's calendar), curfew, bells, the watch's shifts; hours overrides; feast and market-stall choices |
| (sizes) | `town_sizes.gd` | `sizes.json` | a settlement record and its Chronicle row as a town record with facts (water, coast, walls, temple, garrison, war, unrest, prosperity); synthetic towns for tests |

## 7. How a town gets its businesses (`TownModel.plan_town`)

1. Fixed places first (Belorgard's `valley.places`).
2. The kinds the town may have: tier, wealth, trades, facts (the world's reasons), then a seeded rarity draw scaled by
   the tier (`tiers.rarity_scale`: a city lacks few kinds, a village many).
3. Past the tier's cap (`tiers.kinds_max`), the always-kinds first, then the rest by order plus a seeded lot.
4. Three passes over the buildings: a kind at a building of its first-named type, then any of its types, then a free
   frontage (`frontage_types`, preferring its `districts`).

A house raised for a kind (a building of its first-named type, in a generated town) is a reason by itself: it is kept
whatever the trade or the rarity draw says (`TownModel.built_for`).

5. In a generated town no workplace stands dark, past the cap too (`_keep_the_rest`): each house of `work_roles` still free goes
   to a kind the town has not yet, else to a second house of a kind it has (`second_houses`; its id is `<town>:<kind>:2`, its
   people and name its own), else to any kind of that house's type. What is left is no house of a trade (a gallows, an aqueduct).
   Twelve kinds live only in their own house (`frontage` false): mill, sawmill, charcoal burner, quarry, saltworks, tannery,
   potter, glassblower, cooper, goldsmith, churchyard, lighthouse.

Towns come from Belorgard and the region's settlement records (`REALM_REGION=1`), nothing else.

## 8. The ordinary homes (P50, `game/world/townlife/home_visits.gd`)

Belorgard's four lived-in cottages and every ordinary house of the country's towns answer the interact key.
- **Who is in** comes from the residents' day (Belorgard) or the settlement's cast and hours (`SettlementDoors.open_for`).
  By night, on people asleep, going in is a Trespass, once a night; by day a sleeper lets one in.
- **What stands inside** in Belorgard follows `towns/homes.json` (wealth, trades, natures; checked against the residents'
  file) and is grown by CottageInterior; `ValleyWorld.home_inside(site)` gives the door and the pieces. The outside of a
  house never follows it. The country's houses are shared shapes: of them only their wealth and household are told.
- **Words** are `towns/home_words.json`. A line about a piece that does not stand in that house fails the journey test.
Another house: a row in both files, and its people's `home` in `data/ai/belorgard_residents.json`.

**The trade houses (V45)** are rows of `trades` in the same words file and rows with `"trade"` in `homes.json`: shop
(cottage_flagon), bakery (cottage_sw), chapel (cottage_back_nw), watch house (cottage_back_ne), smithy, stable
(farmstead_barn). The door goes by the business's hours; while it is open its keeper stands at the room's `keeper` look
and opens the same card as at the spot outside. The Flagon keeps its own scene.

## 9. What a prayer gives (`blessing`, ledger row A48)

Kneeling at a shrine gives one small blessing by the shrine's kind, with an end that is named, **one a day for each player at whichever shrine**
(`data/themes/fantasy/towns/blessings.json`). It adds to a number the player already lives by, and to nothing else:

| kind | where | what | for |
|---|---|---|---|
| `road` | the wayside shrine, the country's little shrines, pilgrims kneeling by the road | the wind comes back 15 % faster (`stamina_bp`, read by `ValleyNeeds._apply_effects` in every needs mode) | 12 hours |
| `altar` | a town's temple | the towns' keepers ask 10 % less (`price_bp`, a part's price hook, inside the price band) | 12 hours |
| `frost`, `dream` | the ice shrine, the spore shrine | wind 10 % for 20 hours, 20 % for 6 | |

It shows on the shrine's card and on every business's card, and as words in the HUD's condition line until its end. A second prayer that day still says its
words; the blessing is refused, the button says so, and the temple takes no copper. The next day's takes the place of what is left. Saved in `town_life`
(buff `day_blessing`, part `blessing`). Lint B01-B03. Proof: `test_town_blessing` (pure), `test_town_blessing_live` (one quick save, played without a prayer and with each).
The temple's other timed words ("A candle burns for you", "Warded") are still words only.

## 10. The council's chamber (V91, A52; `game/world/townlife/council_hall.gd`, provider `council_hall`)

Under the hall's own door (`cottage_ne`; the hall card has "Go down to the council chamber") lies the room the council sits in.
- **The room** (`council_room.gd`, CouncilRoom) follows the agreed floor (`game/ai/assembly_floor.gd`, "council", 7.8 x 7.8 m clear). No house of Belorgard is
  that wide inside (the cottages are 7 x 6 m outside, the Flagon's hall is its own scene), and a new or wider house changes the voxel world: every shipped
  cache and the hamlet's goldens. So it is a vault 12 m under that door, wider than the house over it, with its own walls: no voxel of the world, no
  seed and no site changes. `ValleyWorld.rooms_below` tells the fall net that who stands in it is not lost; `ValleyLife.room_of` keeps the street above out of reach of the key.
- **When.** The council still votes every seventh day (ValleyCouncil). It *sits* the evening before that day turns, 17:00 to 22:00; a vote taken while a player is in the room (at 22:00 at the latest) is
  that sitting (`sat_for`), and the turn of the day takes only what is left. `sits_when()` says it everywhere; the notice board says it on the day.
- **What is before it.** A member's motions as before (`propose`). With none, the town's own business (`next_item`), put by the councillor who wants it most, but only once somebody has come down
  to hear it: unheard, it waits a week. So a town nobody listens to changes as little as it did before (soak, `test_life_factions`).
- **The vote** is one rule for all of it: `FactionLedger.council_ballots`, read by the room and counted by `resolve_council_vote`.
- **A word.** Anyone, once a motion: it wins at most one vote (two for a Sworn member), the least sure first, nobody further than `speech.reach` from it. The button names whom. It
  *counted* when the same vote without it goes the other way. A Councillor casts his ballot by the old verb.
- **The chosen councillor** (section 11) sits here at the next sitting: a resident at a speaker's place in their own looks (and not at their bench that evening), for the motion they were
  chosen on (`pledge`, FactionLedger.PLEDGE_SCORE) unless talked out of it; a player who holds the chair has a ballot whatever their rank (`has_ballot`). What a promise gives already the town does
  not bring to a vote. A quarrel over a motion (MQ, `valley_matters.gd`) is the same motion: spoken of at the door, decided below.
- **Data** `towns/council_hall.json`; lint H01-H05. Proof: `game/tests/townlife/test_town_council_hall.gd` (the journey), `game/world/townlife/tests/test_town_council_session.gd` (a session without a world).

## 11. The election day (`election`, ledger rows A51 and G159)

Every fourteenth day (`cycle`, `data/themes/fantasy/towns/election.json`; midweek, never a market day, its eve or the council's sitting) Belorgard chooses its
councillor on the square. `parts/town_election.gd` (TownElection) owns the day and the hustings and nothing else:

| what | owner |
|---|---|
| the vote, who leans to whom, a speech, a bought vote, a ballot | `ElectionCampaignSim` (session `election_sim`): one campaign of the town's seat, `held` until the count's hour; the same campaign the Ledger's page shows. Every act is its op (`election_speech`, `election_bribe`, `election_vote`, `election_stand`, `election_tally`) |
| the chair | `FactionLedger.set_town_chair`: the winner takes one of the five places on the council of the realm that rules the town, the last of the realm's own gives way; kept through the daily refresh and a load. A player who wins is raised to Elder (`ValleyCausalRipples`, the rule from before) and the chair is theirs |
| the promise | `ValleyCouncil.enact_pledge`: lower dues (the stalls' relief) or a paid watch (a shift's pay), at the motion's own peak, fading until the next choosing. It is no enactment: an Elder may still put the motion, a passed one takes its place, and one in force is left alone: then the town's keepers ask a twentieth less instead (`already_bp`, TownLife's price hook) until the next choosing |
| a bribe that is told | `ValleyCausalRipples`: a crime with the watch |

- **The evening before**, from 16:00: every keeper's card, the dusk bell and the notice board name the two, what each promises and the hour.
- **08:00 to 16:00**: a table with the clerk, and a candidate on a crate either side (`stands`: the first clear row of `at` round the cross). The two are people of the
  town (`people`, with `stands`), away from their day's work (`ResidentScheduleTable.posted`); from 09:00 the seven who vote are on the square.
- **By the interact key**: hear a candidate; speak for or against them (once in an election, half an hour; three pleas, the button says how many of the seven each moves; ill
  chosen words harm); buy a vote (two at most; the honest ask more and tell sooner; told, the candidate is shamed and the watch has the player's name); vote (a rank with the
  realm, a house or a business in town); at the table: who votes and how they lean, stand (rank Sworn, the sim's `min_stand_rank`), wait for the count.
- **16:00**: the count, wherever the player is: a line on the HUD, the table's card and the keepers' cards say who won, by how much, and what the player's words and money did to it
  (`TownElection.swing`: the same count without this slot). At 18:00 all is packed up.
- Under siege or in a plague the day is put off to the next.

Lint E01-E07. Proof: `test_town_election` (pure, 200 elections), `test_town_election_day` (from New Journey by player commands).

## 12. The fair (`fair`, ledger row A110)

Once in each season Belorgard's market day nearest that season's feast is a fair (`parts/town_fair.gd`, words and numbers `towns/fair.json`). The day is no
calendar of its own: the culture's holidays (`TownRhythm`, `data/cultures`) give the feast and the name ("the Harvest Home Fair"), the market day is TownRhythm's; a
season without a feast of its own has its fair at its middle. It keeps to what the feast does (`TownFair.as_kept`, by `TownFeast.trouble`): none in hunger, fire or
siege; where the nights are hungry it goes by the season's own name and is told as a thing of the day (FA11).

- **Told**: from three days before by the keepers and the notice board, the evening before with the traders' names and the games (cards and the dusk bell).
- **The traders**: four instead of three, each with the one rare thing of his file (`rare` in `visitors/<id>.json`), one of it, on no market's table (`TownModel.rows_of`).
- **The butts** (08:00 to 17:00, 5 coppers, one try): three arrows, each at the white (3), the gold (6) or the peg (10); the button tells the chance, by the archer's own
  level and the wind; once he may wait for the wind. To beat: what the town's best has shot, by the same rules.
- **The ring** (5 coppers, one try): a bout of the arena's own rules (`TownArena.duel_round`, `kinds/arena.json`) with one of the town, whose habit is told; the card says how
  often such a bout is won by who reads the man and by who does not (bouts fought out by the same rules).
- **Prizes**: 40 coppers, a keepsake and a name in town for each; what he does not win, one of the town wins, and at 17:00 it is told who.
- **Its neighbours in the week**: a fair is a market day, so never an election day or its eve; the council sits on every market day's evening, from 17:00, when the games are over.
  The dusk bell says one line: the election's eve before the market's, and a fair is told in the market's (`TownRhythm.EVES`). A keeper leaves the fair unsaid on the day and the eve of an election.
- Not under siege or in a plague (the traders' `stay_away`). Every draw is of the seed and the day: a load finds the same wind and the same arrows.

Lint F01-F06. Proof: `test_town_fair` (pure), `test_town_fair_day` (from New Journey by player commands; the weeks between pass on the valley's clock as scaffolding).

## 10. Confession (`penance`, ledger row A48)

Who has a bad name in the town's book finds "Confess to ..." on the temple's card. While a charge stands or a sentence runs it is shut and
says so; an honest man never sees it. The priest names three penances, the easiest counting for least: coin for the bread line, three hours on
the steps, or going to the last person of the town he harmed and saying so in that person's own talk (seven days to do it; who thinks very ill
of him gives him less for it). The book's owner is `ValleyLaw.atone` (cloud X): at most 0.10 of 1.0, once in seven days, never a charge, a
bounty or a sentence. In a tree whose law knows no `atone` the row does not exist. Proof: `test_town_penance`.

## 14. The board of a country square, and what sells where (`board`; the whole account: `NEAR_PLACES.md`)
`parts/town_board.gd`, words and rules `towns/board.json` (registry `themes.towns.board`). The part's candidates are the `notice_board` pieces of
`settlement_recs[].centre_pieces`; its two pages, `board:find` and `board:trade`, hang on every country keeper's "Ask about" too, and the second on Belorgard's shop.
- **find**: `find[]` = {id, label, `duty` (TownDuties' own order) or `kinds`}. A press sets the slot's one map pin (`ChartSource.set_pin`). None here: shut, with the nearest town that has it.
- **trade**: `TownBoard.prices` is the one reader: a country town by its own market, Belorgard by its board when he stands in it and by `price_board` with season and glut from elsewhere (as the waystone).
- Prices of the country: `LandWorth` (`game/world/settlement/land_worth.gd`, numbers `land_worth` in `settlement_rules.json`). `TownLife` binds the country to the session (`place_lands`) whenever it is laid anew. Nothing is saved.
- Lint B01, B02. Proof: `test_land_worth` (pure), `test_town_near_places` (New Journey, by keys).

