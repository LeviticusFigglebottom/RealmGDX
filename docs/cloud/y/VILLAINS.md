# Villains with a life (cloud Y, part 2)

Bandit chiefs, robber barons, cult leaders, usurpers and tyrants are now real people of the Chronicle. Each one has a
goal, followers, a lair, a rival, a rise and a fall, and a grudge for each player slot. The player meets them in the
walked valley from New Journey and can expose, pay off, join, seize and ransom, overthrow or kill them.

Code: `game/world/wild/villains/villain_roll.gd` (`VillainRoll`, the pure model and the `LAIR` save) and
`game/world/wild/villains/valley_villains.gd` (`ValleyVillains`, the ValleyLife provider "villains"). Words:
`data/surfacing/villains.json` (registered in `data/packs/registries.json` as `surfacing.villains`; its sections are
`hold` and `haunt` rather than "lair", which datalint R108 reserves for lair tokens). Tests: `game/tests/wild/test_villain_roll.gd` (unit, 18 checks) and
`game/tests/wild/test_villains_journey.gd` (from New Journey, by player commands).

## Who is cast (fixed rules, named in code)

`ValleyVillains.snapshot(session)` reads the live Chronicle each day: `get_settlements`, `get_realms`,
`get_notables(0)` and `get_sites("lair")`, plus the valley's settlement and realm. `VillainRoll.candidate` casts
from that snapshot alone. Traits are `Person.traits` in `core_tokens.h` order (bold, kind, honest, greedy, pious,
ambitious, loyal, hot). Each is an i8 near the culture's mean, with a spread of about 18.

| Kind | Who | Lair | Rival |
| --- | --- | --- | --- |
| tyrant | the ruler of the realm that holds the valley, when they are cruel (`kind <= CRUEL_AT` -12), greedy (`greedy >= GREEDY_AT` 14), or rule a town whose unrest is at least `UNREST_AT` 0.4 | the realm's capital | the crisis claimant, else the heir |
| usurper | the realm's public crisis claimant (`crisis_claimant`), else the realm's noble with ambition minus loyalty of at least `USURP_MARGIN` 30 | their residence | the ruler |
| bandit chief / robber baron | the realm's "hard man": the notable with the highest bold - kind - honest, scoring +50 for a `criminal` and +20 for living by the lair. Rulers, heirs, children, priests and office holders are left out. A greedy noble (`ROBBER_GREED` 5) becomes a robber baron | the Chronicle lair nearest the valley whose occupant is `raider_hold`, or unnamed | the ruler |
| cult leader | the priest with the highest pious - honest + ambitious | the nearest `sect_sanctum`, else the next free unnamed lair | the ruler |

| syndic | the same person as the tyrant, where the realm's row says `free_city` or `council` (`TRADE_RULES`): a chair lent, and sold. The tyrant's places and mechanics (patrol, contact, fear, rising) in his own words; his men are met as `toll_clerk` | as the tyrant | as the tyrant |
| guild master (`monopolist`) | in the same realms, in the usurper's slot: the realm's merchant, artisan or noble with the highest greedy + ambitious - honest, +60 for a merchant, +60 for living in the valley's town | a table on the green (`COUNTER_POS`): talk, pay, join, seize; no duel | the ruler |

The guild master makes `goods` (villains.json) up to `DEAR_BP` dearer at the stall with his power
(`ValleyVillains.apply_market`), so his fall is a lower price. A kind may bring its own words for a shared line
(`kinds.<kind>.words`, `VillainRoll.word`). An older save keeps the villains it had.

Role slots are filled in the order tyrant, usurper, outlaw, cult, with at most `MAX_ACTIVE` = 3 live villains. Old
empire seed 13 casts Frey of Corumund as a greedy tyrant, Katla of Evifell as a plotting usurper and Isolde of
Uliwyn as a bandit chief at lair 504403159339237393. Seed 11 has a kind ruler, so it casts no tyrant.

**Found while building this:** in old_empire, every Chronicle lair reports `occupant: ""`. The fixed rule
`OUTLAW_OCCUPANTS = ["raider_hold", ""]` treats an unnamed lair as one held by men. When the Chronicle names
occupants, bandits will take only raider holds and cults only sect sanctums.

## The life: mean, loop, bounds (VISION 2.1)

- **Growth (ignored villains grow).** Followers `f` grow logistically toward the kind's cap (`CAP`: tyrant 80,
  usurper 60, robber baron 45, cult 40, bandit 30): `growth = 0.05 f (1 - f/cap)`.
- **Response (the loop back).** Heat builds with power `p = f/cap` and fades on its own:
  `h' = h + 0.02 p - 0.01 h`. Heat bites into the band: `loss = 0.04 h f`. For a tyrant, the town's resistance
  (`support`) adds to the heat.
- **Mean.** `growth = loss` at `p* = 0.05 / (0.05 + 0.04 * 0.02 / 0.01) ~ 0.385` (`MEAN_POWER`). An ignored band
  rises from a fifth of its cap, peaks above `PEAK_AT` 0.33 and settles near the mean. In the unit test the tail mean
  over days 300 to 400 is 0.351.
- **Disruptions.** Some are causes:
  - A failed raid is a keyed `RealmRng` draw (`STREAM_MON_RAID`, person, day) with chance `0.02 h` that costs 30% of
    the band.
  - Exposing a villain adds 1.5 heat. The realm hunts them, and they fall in about three weeks (22 days in the
    test).
  - Paying them off feeds the band.
  - A fight won on the road costs them 2 men.
  - A captured chief's band bleeds 3% a day.
- **Fall.** A villain falls when followers drop below 10% of the cap, when the person dies in the Chronicle, when a
  tyrant loses the seat, when a captive is handed over, or when a rising succeeds (state `overthrown`).
- **Vacuum.** After a fall, nobody new rises anywhere for `VACUUM_DAYS` (45). Then the empty role slot is cast
  again from the Chronicle and a different person rises (the test's second chief rises on day 108, 45 days after the
  first fell).
- **Bounds.** At most 3 live villains, 8 fallen ones kept, 32 spent people who never rise again, grudges between 0
  and 5 that fade one step every 20 days, followers clamped to `[0, cap]`, and at most 400 days stepped per catch-up.

States: `rising`, `peak`, `waning`, `fallen`, `slain`, `captured`, `overthrown`. `exposed` is a flag on the villain.
Joined, evidence, grudges, bounties, the levy week and a captive are per slot.

## In the walked valley (ValleyLife provider "villains")

| Where (valley metres) | What | Choices |
| --- | --- | --- |
| Wanted post `(9.5, -22.5)`, 3 m east of the notice board | the live villains in turn | expose (needs evidence; an accuse deed), take up the bounty (a map pin), hand over a captive (bounty money; accuse deed), ransom a captive back (money, a grudge; free deed), next, leave |
| Chief's lookout `(-66, 156)` on `south_watchtower_switchback`, 29 m from the watchtower camp and outside its 22 m aggro ring | bandit chief or robber baron | talk (evidence), pay off (50 copper; bribe deed), join or leave the band (recruit deed; the watch records a crime and a bounty), seize when weak (power under 0.25; imprison deed), challenge (a real EncounterActor fight) |
| Quarry hollow `(12, -148)` on `north_quarry_road` | cult leader | as the lookout |
| Patrol `(46, -5)` on `east_caravan_highroad` | the tyrant's men | pay the week's levy (30 copper), refuse (a grudge), walk on |
| Resistance contact `(-30, 3.5)` on `west_bridge_mill` | those who would see the tyrant fall | hear them (evidence, support), give (40 copper, support +0.15), plot (session R's PlotDesk, when bound), rise (needs evidence; odds `0.1 + support - power/2` in `[0.05, 0.9]`; a keyed `STREAM_POL_PLOT` draw; won: `overthrown` and a defeat deed; lost: a grudge and a bounty) |

- **What the player hears.** Each rise, exposure, fall, kill, capture and overthrow is posted on the notice
  board's proclamations, becomes a notice (`event.Villain`) and is recorded as a journal rumour.
- **Fear.** While a tyrant is live, `VillainRoll.fear_of(home)` (power less half the support, +0.25) enters
  `TownPressure` as the reason `tyrant` (`W_TYRANT` -20 at full fear) through `ValleyDeeds.update_town_pressure`.
- **The fight.** The chief is `ValleyCombatEncounters.spawn_battle_fighter` with kind `chief` (90 hp,
  `bandit_cleaver` brain), so the camp's bandit kill hook does not fire twice. When the fighter falls,
  `QuestDirector.deed_kill_bandit_captain(chronicle, slot, home, person)` submits `DEED_KILL_BANDIT_CAPTAIN` with
  the villain as target, and the Chronicle kills that person (players.cpp:566).
- **Encounter contract** (COMMON.md):
  - `encounter_hooks(lv, pos)` gives `highwaymen` for a chief (none for a slot that joined the band), `cultists`
    for a cult and `patrol` for a tyrant, with weight `0.8 p + 0.5 grudge` (at most 3) and facts `{chief, band,
    grudge, kind, followers}`.
  - `on_encounter_outcome`: `fight` won costs the band `killed` (default 2) men and adds a grudge and evidence. A lost
    fight feeds them, `pay` feeds them and eases the grudge, `rob` adds a grudge, `join` joins and `talk` gives
    evidence.

## What the villains hear (2026-12-23)

Code: `game/world/wild/villains/villain_ears.gd` (`VillainEars`, pure, over a `VillainRoll`) and `ValleyVillains._on_deed`,
`_ears`, `_answer`. Words: section `word` of `data/surfacing/villains.json`. Tests: `test_villain_ears` (unit) and
`test_villains_hear_journey` (New Journey, seed 13, by keys).

`ValleyVillains` listens to `ValleyDeeds.deed_recorded`. A theft or a fire of the player's sets out for the villains it
concerns; nobody hears of it at once, and an honest player's slot holds nothing at all.

| How it was seen | Reaches an ear | After about |
| --- | --- | --- |
| named: somebody can put a face to it (a robbed keeper always can, unless you were hooded) | always | 4 to 7 hours |
| a hood: seen, not known | 7 in 10 | 10 to 16 hours |
| unseen | 7 in 20; each earlier unnamed crime adds 3 in 20, to 9 in 10 | 20 to 30 hours |

A strong villain has more ears and hears sooner. The tyrant always learns of the *loss* (the levy is counted), not of the
face. The draws are keyed (`STREAM_PPL_RUMOUR`: person, tick, slot).

**Who comes, and what they want.** One person at a time stands behind the wanted post `(12.6, -24.6)`. The player alone is
told, once, on screen and in the journal; never on the notice board. At most two villains move over one deed.

| Villain | Over | The answers, and what they carry into |
| --- | --- | --- |
| Outlaw (a loafer): the market is his to rob | theft | **share** (4 to 12 coppers): grudge down, left alone ten days. **sell** the lifted goods (10 each, by day): evidence, which opens *expose* at the board. **job**: another stall within three days pays 35 and may bring you into the band without the watch hearing; not done, a grudge. **refuse**: a grudge, so his people look for you on the road |
| Tyrant (a sergeant): the robbed keeper is short with the levy | theft, fire | **pay** the keeper's fine: the keeper thinks better of you. **own up**: a price on your head, the keeper let alone. **blame** the outlaw's band: patrols go up after them, and they learn who sent them (grudge 2). **silent**: the keeper is fined out of their own till, the resistance grows |
| Cult (a woman in grey): they take in the hunted | theft or fire, only while the watch wants you | **hood**: a disguise, and three days later she asks a favour back (20 coppers, or a grudge). **ask**: evidence. **inform**: exposed, a grudge. **refuse** |
| Usurper (a gentleman in good boots): a use for somebody the crown wants | fire | **retainer** (40): you stand with the claimant, and a tyrant's resistance grows. **proof**: a letter, evidence. **sell out** (30): exposed, a grudge. **refuse** |

**Later.** From the next day a townsperson brings the answer up in an ordinary talk (once a day, three times at most, for
six days; the robbed keeper first-hand), and the villain remembers it on their own card at home.

**Bounds.** One messenger; 36 quiet hours between two; word older than five days is dropped; a messenger waits three days
and then takes silence for an answer (outlaw: half a grudge; tyrant: the keeper pays; cult, over a favour: a grudge).
Nobody comes while the player is in the lock-up or away from the home town.

## The brief's promises, one by one (2026-12-23)

"By keys" names the test that walks there and presses the card. "Unit" means the rule is proved but no key test meets it.

| Promise | Where a player meets it | State |
| --- | --- | --- |
| Real people of the Chronicle, with goals, followers, a lair | wanted post (all kinds) | by keys (`test_villains_journey` VJ1, VJ2) |
| Bandit chief, robber baron at home | lookout on the south switchback | by keys (VJ3, VJ7) |
| Cult leader at home | quarry hollow | walkable, same card as the chief; unit only, no key test of a cult seed |
| Usurper at home | **was only a row on the wanted post**; now a camp on the west road past the bridge `(-150, 38.5)` | by keys (`test_villains_hear_journey` VH9). The camp is people and a banner, no built place |
| Tyrant felt in the town: levy, fear | patrol on the east road; `TownPressure` | by keys (VJ5) |
| Tyrant: resistance | contact on the west road | by keys (VJ6) |
| Tyrant: makes an example of a robbed keeper | the sergeant | by keys (VH6) |
| Grow if ignored | followers and state on the cards; a rumour at each turn | unit (VR2). The player reads it, and sees no more men at the camp than before: **half** |
| Bargain | pay at the lookout; the messengers' offers | by keys (VJ3, VH4) |
| Hold grudges | more ambushes on the road (`encounter_hooks`), cards | weights unit (VR7, VE4); an ambush laid *because* of a grudge has no key test |
| Exposed | wanted post, with evidence | by keys (VJ4, VH8). The fall that follows takes about three weeks: unit (VR4) |
| Joined | lookout, hollow, west road, or through the runner | the button and its deed; **half**: a member is left alone on the road and may leave, but is given no work beyond the runner's one job |
| Ransomed | seize a weak chief, then the wanted post | unit only: needs a band under a quarter of its strength |
| Overthrown | the resistance's rising | by keys (VJ6). Without session R's desk it does not change the seat in the Chronicle: **half** |
| Slain | challenge at the lookout | by keys (VJ7), and the Chronicle person dies |
| Rivals | **was only a name on a card**; now rivals come to blows (about once a month at full strength), a fallen band's stragglers go over to the rival, and with evidence on one you can tell the other where their people will be | by keys (VH9), unit (VE8) |
| Rise | a claimant who takes the seat in the Chronicle becomes its tyrant | unit (VE8e): needs a succession, so no key test |
| After a fall, a new one rises | 45 days later | unit (VR5) |

The widest gaps left, in order: a band's life for one who joined it; growth that can be *seen* at the camp; a rising that
moves the Chronicle's own seat.

**Rivals** (`VillainRoll.rival_of`): the villain whose person is one's rival, else whoever names one as theirs, else outlaw
and cult, who live in the same holes. Each day a pair comes to blows with chance `0.1 x the weaker one's power`; the larger
band is likelier to win; the loser gives up 15% of its men and the winner 5%, so quarrels hold bands a little under the
mean and never end one that is healthy (VE8b: 400 days).

## Save

`LAIR`, mixed, subsystem `villains`, registered in `ValleySession._register_session_subsystems`. Section 255 holds
the villains (person ids as `$i64`), vacuum days, spent people and the notices already told. Each slot's section
holds its grudges, evidence, band membership, bounties, levy day and captive. Both rows are in `docs/SAVES.md`
section 5. The slot's section also holds `ear`
(what is on its way to whom, the messenger waiting, the job or favour owed, the last four answers) once there has been a
crime; a save without it loads as before. The journey test saves with `save_valley`, loads into a fresh `ValleySession` and compares digests.

## Knobs read

None from the journey's knob table yet. Every number above is a named constant in `villain_roll.gd`, with its
reason. Candidates for `data/presets` knobs, if the owner wants them: `MAX_ACTIVE`, `VACUUM_DAYS`,
`GROWTH_PER_DAY` and `EXPOSE_HEAT`.

## Photo list (visuals on; placeholder bodies only, the PC judges the look)

1. The wanted post: Belorgard square, beside the notice board at `(9.5, -22.5)`, noon, after New Journey. A grey
   board-sized box. Press E to open the wanted card.
2. The chief at the lookout: `south_watchtower_switchback` at `(-66, 156)`, late afternoon, looking north-east
   toward the watchtower camp. A capsule stands there; press E to parley.
3. The fight: from the lookout card, choose "Challenge". The chief comes in the outlaw kit (a real RigActor); take a
   shot mid-swing.
4. The tyrant's patrol: `east_caravan_highroad` at `(46, -5)`, morning, looking east out of town. A capsule on the
   road.
5. The resistance contact: `west_bridge_mill` road at `(-30, 3.5)`, dusk.
6. The cult hollow: `north_quarry_road` at `(12, -148)`, night. This needs a seed with a cult cast (seed 11 casts a
   cult: there is no tyrant, so the cult takes the third slot).

7. The messenger: behind the wanted post `(12.6, -24.6)`, some hours after lifting from a stall (seed 13: the loafer or
   the sergeant; seed 11, while wanted: the woman in grey). Does the stand-in clear the tree ring and the post?
8. The usurper's camp: `west_bridge_mill` at `(-150, 38.5)`, seed 13, afternoon, from the bridge side.

## REACH "after" rows (section 2)

| What | After | Where |
| --- | --- | --- |
| Bandit chief, robber baron, cult leader, usurper, tyrant as Chronicle people | W | `VillainRoll` casts them from `get_notables`/`get_realms`/`get_sites("lair")`; met at the wanted post, the lookout, the hollow, the patrol and the resistance contact |
| A villain grows if ignored, bargains, holds a grudge; exposed, joined, ransomed, overthrown, slain | W | the cards above; test_villains_journey VJ2-VJ7 |
| A tyrant felt in the town (taxes, patrols, fear, resistance) | W | patrol levy from the purse, `TownPressure` "tyrant", resistance contact (VJ5, VJ6) |
| Killing a bandit captain | W | the lookout fight submits `DEED_KILL_BANDIT_CAPTAIN` with the villain as target (VJ7) |
| Lairs | W (one) | the nearest Chronicle lair is the chief's; the walked place is the lookout by the watchtower camp |
| Claimants and revolts | W (abstract) / R | the resistance's rising, or R's PlotDesk "plot" choice when `session.plot_desk()` exists |

## What R, W and P should know

- **R (politics).** Overthrow defers to your lever: when `ValleySession.plot_desk()` exists (your
  `origin/claude/cloud-r-plot`), the resistance card offers "Plot against <ruler>". It issues the first open act
  among `revolt`, `strike`, `join` and `start` through `PlotDesk.issue`, and a `coup` or `revolt` outcome marks the
  tyrant overthrown. Without it, the rising is a bounded abstract one. It records a `DK_DEFEAT` deed against the
  ruler and does not change the seat in the Chronicle. When your plots land on trial-stage3, a successful coup
  makes the tyrant fall by rule (`lost_seat`), with no extra wiring. The usurper is cast from your
  `crisis_claimant` first.
- **W (battles/sieges).** The chief fight reuses `spawn_battle_fighter` (side `b`, kind `chief`). If you change that
  API, `ValleyVillains.start_fight` is the only caller outside your files.
- **P (town talk).** The town reason token `tyrant` (TownPressure) and the notice key `event.Villain` are new. Barks
  can name the tyrant from `VillainRoll.of(session).live_of("tyrant")`, and the chief from `live_of("outlaw")`.
- **Wild (part 1).** Read hooks through `ValleyLife.of(lv).provider("villains").encounter_hooks(lv, pos)` and
  report back with `on_encounter_outcome(lv, hook, choice, {won, killed, slot})`.
