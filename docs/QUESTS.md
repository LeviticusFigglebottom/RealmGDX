# REALM: Quests and Situations (`QUESTS.md`)

*Status: draft v1, 2026-12-10. Implements GAME_PLAN §4.8 (P2: "the world hands you problems, not a quest board") on the
SIM_CONTRACT §6.11 Situation and Quest rows. Data: `data/quests/` (core: tags, roles, predicates) and
`data/themes/fantasy/quests/` (all nouns and text). Every random choice names its stream and knob (§11).*

---

## 1. The model in one paragraph

The Chronicle produces **Situations** as a by-product of its systems: a shortage when stock falls, a feud when two
households hate each other, a threat when a lair grows hungry. A Situation is a real problem with a **visible clock**.
If someone gives it to the player, it becomes a **QuestInstance**: the Situation, a giver, a **goal predicate** (a
change in world state), suggested approaches, stakes, a beat template that gives it a story shape, and sometimes a
twist. **Success is checked by the predicate**, so any method counts. If someone else satisfies the predicate first,
the quest goes **moot** and the player hears about it as a rumour. Every outcome writes Events and Deeds into the
Chronicle, so the world remembers it in prices, buildings, dialogue, books and ballads.

```
Chronicle system ──emits──► Situation {kind, wanting[3], subjects[3], place, urgency, due, stakes, causes[2], state, predicate}
     ▲                           │ detector (QST_Detect) / job source / giver approaches player
     │                           ▼
  Events, Deeds,         QuestInstance {situation, giver, player, beat, twist, approach_stakes[4], state}
  commands  ◄── consequence row ◄── outcome ◄── predicate flips (by anyone) ◄── approaches (any)
```

## 2. Files

| File | What it holds |
|---|---|
| `data/quests/_index.json` | File list, conventions (time units, slots, traits, gore rule), counts |
| `data/quests/predicates.json` | Predicate fields, ops, combinators, slot-fill filter terms |
| `data/quests/situation_kinds.json` | 12 v1 kinds + contract-owned `fire`: emitters, detector, clock, stage effects, at-due, resolve predicate, moot, complications, POIs |
| `data/quests/clocks.json` | 4 clock ladders, urgency maths, giver stances, moot rules |
| `data/quests/approaches.json` | 22 approaches → Deed kinds, predicate fields moved, skills, fame/infamy, judgement flags, `live_from` milestone (judged via the canonical deed table) |
| `data/quests/quest_kinds_m4.json` | The 6 M4 quest kinds, fully specified |
| `data/quests/story_templates.json` | <!-- count: quests.templates.story -->31<!-- /count --> beat templates |
| `data/quests/dark_templates.json` | <!-- count: quests.templates.dark -->9<!-- /count --> dark-fantasy templates (executions, plague, grave-robbing, cults, witch hunts, ...) |
| `data/quests/consequences.json` | 74 outcome rows → Events/Deeds, commands, Info, opinion, fame, surfaces with ETAs, callbacks |
| `data/quests/job_sources.json` | Notice board, guild, temple, noble, bounty, desperate stranger, player's home; defeat-as-Situation |
| `data/quests/director.json` | Situation density director nudges |
| `data/themes/fantasy/quests/nouns.json` | Goods, roles, occupants, curses, cult doctrines, tokens, clock words |
| `data/themes/fantasy/quests/text_kinds.json` | Rumours by stage, notices, proclamations, giver offers by stance, moot lines, journal formats |
| `data/themes/fantasy/quests/text_templates.json` | Beat lines; dark lines with `off/low/full` variants |
| `data/themes/fantasy/quests/text_consequences.json` | Chronicle lines with chronicler-bias variants, ballads |

**Theme boundary.** Core files refer to `food`, `role.official`, `bld.granary`, `site.lair`, never "grain", "reeve" or
"barn". The words a player reads come from the theme pack through the text grammar, keyed by the same ids. Core
files contain English `doc` strings for designers, which the game never shows.

## 3. Situations

The 13 kinds (`situation_kinds.json`) each declare:

- **emitted_by**: the systems that open it. Situations are never spawned for the player's sake. The director (§9) can
  only make the sim produce one sooner.
- **detector**: the predicate the on-demand scan (`QST_Detect`, scale `quests.density`) checks when the player enters a
  region.
- **wanting / subjects / place**: roles filled from real entities.
- **stakes**: an `fx` formula, from 0 to 1.
- **ladder + base_days**: which clock it runs (§4) and how long.
- **stage_effects / at_due**: what changes in the world as it worsens. These are real sim effects, not flavour: thin
  faces, migration and new walls.
- **resolves_when**: the goal predicate.
- **moot_by**: who else can solve it.
- **complications**: Situations it can open, so quests chain. A shortage breeds a feud with the hoarder; a feud
  breeds a debt to hire muscle; the muscle stays on as bandits.
- **pois**: the biome POIs (`data/biomes/_pois.json`) that seed it. They match the POI catalogue's `situations` field.

Fire is the contract-owned 13th kind (SIM_CONTRACT §12). It is the fastest clock in the game, and the quest layer adds
the follow-ups to it: *find the arsonist* (through the blame table) and the *rebuild drive*.

## 4. Clocks you can see

The clock is the heart of P2. Its length is `base_days / quests.clock_speed`, jittered once at open with `QST_Moot`
(±20 %) and never redrawn, so a posted deadline is honest. Ladders:

| Ladder | Used by | Stages |
|---|---|---|
| `standard` | shortage, debt, missing, caravan, siege, lost item | simmer → boil (0.4) → crisis (0.75) → due |
| `hostage` | executions, ransoms, fire | named deadline → crisis (0.6) → due |
| `slow_burn` | plots, heresy, succession, ambitions | hidden → simmer → boil → crisis → due |
| `recurring` | threat, feud | strike, reset, stakes +0.15; after 3 strikes it escalates (threat → siege or abandoned farms; feud → killing) |

Each stage switches on **surfaces**: rumour severity, the giver's stance, voxel stage dressing, a proclamation or
notice, and a pulsing map marker when hints are on. The giver's stance (guarded, calm, pleading, desperate, angry,
bitter) is a pure function of the stage and their traits. Desperate givers offer an heirloom. A giver whose quest you
accepted and then ignored says "You said you'd come", and remembers it.

Time scale check: 1 game day ≈ 30 real minutes, and a session of about 2 hours ≈ 4 game days. Typical clocks of 4–10
days therefore resolve within **1–3 sessions**, which is the M4 proof window. Hostage clocks (1–3 days) are never
seeded farther than a day's travel from the player.

## 5. Approaches: any method counts

`approaches.json` lists 22 families: fight, duel, ambush, elemental (MatterSim), sanctify, persuade, bribe, threaten,
deceive, pay, deliver, labour, steal, sabotage, expose, recruit, relocate, rescue, heal, mediate, inform and
side_with_other. Each one names the **Deed kinds** it produces and the **predicate fields** it can move.

The quest never asks *how*. It checks the predicate. Afterwards, the approach is read from the causal chain: the
first Deed by the player or a companion within 6 hops of the deciding Event. That approach picks the consequence row
and the judgement. If no player Deed is in the chain, the outcome is **moot**. If the player moved the predicate at
least 50 % of the way, it is **shared**.

So a shortage (`settlement.stock[food] >= 8 days`) can be fixed by hauling grain, exposing the hoarder, clearing the
road so caravans return, stealing from the hoarder, repairing the mill, thawing the river for barges, or leading the
hungriest households to another town (demand falls). Each path is a different story with different consequences.

**Judgement.** There are no approach-specific weights (reconciled 2026-12-10). Each witness or informed person judges
every Deed in the approach's chain through the **one canonical table**, `data/dialogue/deed_surfacing.json → judgement`
(`J = base + Σ pole weight · strength/100 + victim, beneficiary and flag terms`); opinion moves by
`J · people.opinion_volatility / 4`, and what they *say* comes from the same J, so words and deeds always agree. The
same J drives companion approval. A Kind priest and a Greedy fence judge the same theft differently, and the player
can predict this from their visible quirks. Approaches only add flags (`dishonour`, `false_accusation`,
`aiding_fugitive`). Consequence rows' `opinion[].temper` is how the *affected* person feels about the outcome, never a
judgement of the deed. **Shared credit** and approach attribution get an explicit journal line ("You share the credit
with Ser X"; "They say it was your fire that did it").

**Approaches by milestone.** So "any method counts" is tested in play and not on paper, each approach carries
`live_from` (see `approaches.json`): M4 has fight, ambush, persuade, bribe, threaten, deceive, pay, deliver, labour,
steal, rescue and side_with_other live (2 weapon families, 3 bolts); elemental and sabotage-by-fire go live with the M4
bolts only for heat; expose, inform, mediate, heal, sanctify, relocate and recruit arrive with M5–M7 verbs.

## 6. The six M4 quest kinds

Full specs are in `quest_kinds_m4.json`. Each kind lists eligible givers with voices, the goal predicate (or its
variants), four suggested approaches with visible stakes (`Quest.approach_stakes[4]`), "also counts" paths,
outcome → consequence mapping, compatible templates, clock and rewards.

| Kind | Situation | Goal predicate | M4 proof it carries |
|---|---|---|---|
| `relieve_shortage` | shortage | `settlement.stock[tag] >= 8 days` | **Deliver grain during a famine** → price board falls, soup line gone, ballad |
| `clear_threat` | threat | `site.threat < 0.2` | **Kill the bandit captain** → raids stop, caravans return, his sword gains history, widow curses you |
| `recover_caravan` | caravan_missing | party at goal, or ≥ 60 % cargo, or cargo items with the giver | **The visible moot clock**: notice with a date, price ticking up daily, a hired rival who rides out as a real Party and can win |
| `end_feud` | feud | variants `peace` / `win_for_A` / `win_for_B` | **The rivalry that escalates to raids**; the sabotage path is the M4 "burn the granary" |
| `settle_debt` | debt | variants `collect` / `free` | A house you can see change: the loom stays or is carted out |
| `find_missing` | missing_person | at home, or kin informed of fate | The empty chair at the table is filled |

The threat maths make a slain leader matter without making it the only answer: `leader_factor` drops to 0.45 and the
band scatters, unless a Loyal lieutenant is promoted (0.8). Recruit and relocate set the occupant to 0. Starving them
works when hunger exceeds 0.9.

Mediation is a visible contest. Speech + Presence + 20 per shared quirk − |Hot|/4 must beat half the opinion gap. A bad
failure is a public scene that advances the strike counter.

## 7. Beat templates (~30)

Generation picks one **frame** template per quest (`QST_Beat`, scale `quests.density`). Its weight is boosted for
strong personalities (|trait| ≥ 60) and cut to ×0.25 if the same template was used in the same settlement within 30
days (P4). With chance `quests.twist_rate` (`QST_Twist`), a second compatible template is applied as a **twist**.
Slots are filled from real entities. A commoner is promoted (a journaled `Promote` command) only where a template
needs a face that does not exist yet, such as the children in a sympathetic camp.

**Story templates (<!-- count: quests.templates.story -->31<!-- /count -->):** lying_giver, sympathetic_target, third_party_opposes, cursed_item, trap_reward,
doesnt_want_found, double_hire, hidden_culprit, wrong_monster, inside_man, ticking_hostage, rival_adventurer,
too_late_already, the_proud_refuse, old_debt_old_wound, love_across_lines, false_accusation, the_price_of_mercy,
weather_turns, the_bigger_fish, ambition_ladder, the_informant, the_last_heir, siege_supply, relic_chain,
named_beast_bounty, contest_champion, contest, treasure_rumour, misrule_crime_wave, bargain_night_vanishing.

Every beat names its trigger (accept, a dialogue topic, entering a place, a clock stage, an Event) and what the player
perceives. Liars have a visible tell (a quirk or a fidget idle), so suspicion can come before proof. Mercy has delayed
callbacks: gratitude, relapse or vengeance, weighted by the spared person's traits, 10–40 days later. Weather twists
open MatterSim answers: freeze the flood into a bridge, or soak the smouldering peat.

## 8. Dark-fantasy templates and `content.gore`

There are <!-- count: quests.templates.dark -->nine<!-- /count -->: **dawn_execution, plague_house, grave_robbers, the_quiet_cult, body_snatcher, witch_hunt,
gibbet_debt, scapegoat, battlefield_scavengers.** Their rules:

1. **Selection** weight × `content.dark_events` (a sim knob; 0 disables them). `content.gore` **never** affects
   selection, outcome, clock or hash (SIM_CONTRACT §14.4).
2. Events are recorded plainly (Execution, Massacre, Desecrate, Burial, Purge) with the `GORE` flag. Each beat that
   shows remains has `off/low/full` surfacing variants that follow STYLE_RULES §7.2 exactly. At `low` (the default):
   hooded, sacked silhouettes cut down within a day, shrouds, bone and rag, the camera cut at the drop. At `off`: the
   empty rope and the chronicle line.
3. **Never:** gore on children or child-sized figures (cult offerings are adults or livestock), faces on the hanged,
   or gore in cosy interiors except as an event that NPCs clean up (`content.gore_decay_days`).
4. **Contrast (STYLE C2):** every dark beat carries one warm detail. A pie-seller haggles with a goose at the hanging.
   The witch has named her chickens after saints. A grave robber apologises to each skull. The burial detail sings.
5. **Every dark template has a mercy path and a pragmatic path.** None requires the player to do the dark thing; all
   of them let the player see it, stop it or be complicit.
6. Guilt is world state, not a die roll. The condemned is innocent if the Event chain says so (FABRICATED,
   false_accusation). Only when no chain exists is a share drawn (`QST_Beat`, × `content.dark_events`). The witch is a
   real witch only if a quirk or spell Event says so.
7. **Witch hunts have one source** (reconciled 2026-12-10): `MAG_WitchHunt` (`magic.witch_hunts`) opens the heresy
   Situation `witch_trial` (data/magic/guilds.json), either from a witnessed spell under a feared/banned law or as a
   scapegoating after misfortune. The `witch_hunt` template is only the quest frame laid on it and is never drawn alone.

## 9. Consequences into the Chronicle

`consequences.json` has 74 rows. Each row carries:

- the Events and Deeds it emits (the quest-level Event plus non-physical Deeds such as Pardon, Accuse and Mediate;
  physical Deeds already came from the Bubble);
- the commands (journaled world changes);
- Info seeding (who learns, at what confidence; then normal `PPL_Rumour` spread);
- trait-weighted opinion;
- faction standing and fame/infamy;
- **surfaces with ETAs in game days**;
- delayed **callbacks**, each with a stream;
- a chronicle key.

Every row also emits `SituationClosed` with `causes[0]` set to the deciding Event and `causes[1]` set to the
quest-accept Event, so the Worldline ("this war exists because you spared Ser Odo") always reaches the player's
choices.

The surfaces deliver P3. For each M4 proof deed you can name what the player sees, and when:

| Deed | 0–1 day | 1–4 days | 4–12 days |
|---|---|---|---|
| Deliver grain | price board falls; stalls restock | baker greets you by name | thin faces recover; ballad verse |
| Kill bandit captain | camp smoke gone; ruin Site | open shutters; widow curses you; his sword with a history line | caravans back; prices ease; ballad |
| Burn the granary | charred frame; food price doubles | guards ask questions; hostility | scaffolding and rebuild crew |

The theme's `text_consequences.json` writes each row as a chronicle line. **Bias variants** are chosen by the
chronicler's traits, so the Kind chronicler writes "a hungry thief was hanged" where the Cruel one writes "justice was
done". **Discovered** variants cover lies that come out later.

## 10. Job sources, defeat, director

- **Job sources** (`job_sources.json`): the notice board (papers yellow as the clock runs), guild contracts (rank 3
  unlocks contracts on members), temple duties (the dark templates live here), noble commissions, bounty posts (where
  your past comes back), desperate strangers and your own home. Every job is Situation-backed. An empty source says
  "quiet week" in character.
- **Defeat is a Situation** (owner decision 5; `TRV_Defeat`, `combat.defeat_outcomes`): robbed → lost_item,
  debt → debt to the healer, captured → missing_person *for you* (companions really come), rescued → an owed
  favour (a life-debt Bond plus a guaranteed callback), none → nothing (brawls). The outcome table itself lives
  only in `data/combat/defeat.json` (canonical since the 2026-12-10 reconciliation); `job_sources.json` points at it.
- **Director** (`director.json`, `QST_Director`, `quests.director_strength`): it checks every 6 game hours. After two
  quiet checks within 10 real minutes of travel, it chooses one nudge: ripen an ambition, route a caravan or raid,
  advance an injector, surface a dormant Situation, stir a lair, or schedule a public dark event. Every nudge has a
  visible herald. It never spawns things inside the player's view, and it is capped per game day.
- **Arrival mode** (reconciled 2026-12-10, fun review "nobody owns the first two hours"): for the first
  `quests.arrival_director_days` game days (requested, default 2) the director checks every 2 game hours and acts after
  one quiet check, and at world start a **start picker** chooses the start settlement and date so that within ~10 real
  minutes the player meets: a notable with a loud quirk, a Situation already boiling with a visible clock, a dark POI in
  sight, a physics toy (thatch, a well, ice, a stream), and one personal tie from the background (kin, a debt, a rival,
  or a stolen heirloom that is already a `lost_item`). Knob `quests.opening_hook` (requested). See
  `director.json → arrival`. A dedicated `docs/OPENING.md` owner is recommended (DESIGN_DATA_INDEX).

## 10b. Cross-area hooks (reconciled 2026-12-10)

Quests now listen to the other systems. `situation_kinds.json` lists magic, monster, combat and culture emitters in
every kind's `emitted_by`, and `cross_area_subkinds` registers the Situations other areas open (magic guild politics,
lair threats, duel grudges, defeat outcomes) with the frames that suit them. Five new templates tie quests to the
world: `named_beast_bounty` (a monster notable with its own epithet), `contest_champion` (holiday and observance
contests), `treasure_rumour` (a half-map document to a real Chronicle hoard), `misrule_crime_wave` and
`bargain_night_vanishing` (holiday twists). A requested 14th kind, **`opportunity`** (treasure rumour, contest,
unexplored ruin, pilgrimage, bounty), adds wonder and greed alongside chores; until the contract adds it, each subkind
maps onto an existing kind. **Every consequence row that names a person now schedules a callback** (70 of 74 rows) on
the requested stream `QST_Callback` (`quests.callback_rate`), so the people you helped or wronged come back within
2–20 game days.

## 10c. Errands (the small favours of the home town)

`data/quests/errands.json`: ten authored errands (order V88), each for a named resident of the walked town, done with what
exists there: look, ask, carry, buy, gather, make, keep a watch, tell the truth or not. Each has one choice whose price is on
the button, and days later somebody who speaks of it, or asks something more. The format is in docs/MODDING.md 8.4.

| Part | File | What it does |
| --- | --- | --- |
| Rules and memory | `game/quests/errand_shelf.gd` (`ErrandShelf`) | what is on offer each day, how far each slot is, what the endings hold a price at; the validator; saved per slot |
| Doing | `game/quests/valley_errands.gd` (`ValleyErrands`) | what a person has for him (`with`), a place (`places`), the deed itself (`do`): purse, goods in the one ledger, minds, standing, price; plain pack rows as before |
| Seeing | `game/world/errands/valley_errand_life.gd` (`ValleyErrandLife`) | rows in a resident's talk, a card at a stall, places and watches, pins, the compass, a call in passing |
| Board | `ValleyQuestBoard` | unchanged: it lists what `ValleyErrands.open_for` gives it |

- **How many.** The first evening: one, a quiet one, on the board. After that two at a time, at least one on the board while one
  is left, the other may be asked in talk. Offered and taken together at most three. An offer stands two or three days; three
  different ones can be met within three days. The world's seed decides the order (`QST_Detect`), a lapsed offer goes to the back.
- **Only true ones.** `when` names what must hold (a price band, war or peace); an errand is not offered in a siege or while one of
  its people marches with the levy, and one already taken is let go then. All are done inside the closed home valley; none is
  offered in another town.
- **Honest costs.** A button says what it costs and brings from the same numbers the deed uses. One way is always open to a player
  with nothing.
- **Lying about.** Six days after it was taken an errand lapses, and the giver minds a little.
- Not the town's quarrels (docs/cloud/mq/DRAWN_IN.md) and not the threads on the road (docs/cloud/y/ONWARD.md).

## 11. RNG streams and knobs used

| Choice | Stream | Knob (bound scale) |
|---|---|---|
| On-demand detection | `QST_Detect` | `quests.density` |
| Giver, frame template, slot fill, motive/doctrine | `QST_Beat` | `quests.density` |
| Delayed callbacks (requested) | `QST_Callback` | `quests.callback_rate` |
| Arrival start picker and arrival nudges | `QST_Director` (key 0) | `quests.opening_hook`, `quests.arrival_director_days` |
| Twist pick, curse kind, trap variant, wrong-monster variant, mercy callback delay | `QST_Twist` | `quests.twist_rate` |
| Clock jitter, moot rival progress | `QST_Moot` | `quests.clock_speed` (+ `quests.moot_enabled`) |
| Director nudges | `QST_Director` | `quests.director_strength` |
| Reward item draw | `QST_Reward` | `dungeon.loot_richness` |
| Informant/giver lies, lie discovery | `PPL_Lie` | `people.deceit_rate` |
| Double-hire exposure, truth surfacing | `PPL_Rumour` | `people.rumor_speed` |
| Defeat outcome | `TRV_Defeat` | `combat.defeat_outcomes` |
| Dark template weight | (multiplier on `QST_Beat`) | `content.dark_events` (except `witch_hunt`, opened only by `MAG_WitchHunt`) |
| Gore surfacing | none (display only) | `content.gore` (live) |
| Line choice, barks | `LocalRng` (`bubble.local`) | n/a |

## 12. Requests to other owners (not added here)

**Config/schema** (`data/config/schema.json`, CONFIG_SCHEMA):
1. `quests.reward_scale` (float, 0.25–3.0, default 1.0, advanced, read_by `chronicle.quests`). `QST_Reward` is bound
   to `dungeon.loot_richness`, which is a dungeon knob. Add this knob to the `content.loot` registry entry, or split
   `QST_Reward` into its own registry entry `quests.rewards`.
2. `quests.complication_rate` (float, 0.0–2.0, default 1.0, advanced) to scale complication spawning, with a new
   stream `QST_Complication` (0x0A07) under a new registry entry `quests.complications`. Today complications would
   have to share `QST_Beat`; SIM_CONTRACT §4.4 asks for a separate stream for an independent sub-decision.
3. ~~`QST_Fill`~~ withdrawn (no data uses it). **`QST_Callback` (0x0A08)** under a new registry entry `quests.callbacks`,
   knob `quests.callback_rate`: delayed consequence callbacks, separate from `QST_Beat` so callbacks never shift frame draws.
4. Add `content.dark_events` to the `read_by` list as `chronicle.quests` (dark template weighting).

**SIM_CONTRACT** (append-only lists):
5. Deed kinds: `Accuse`, `Recruit`, `Escort`, `Mediate`, `Inform`, `Betray`. (All judged in the canonical table, `data/dialogue/deed_surfacing.json`.)
5b. Situation kind 14 `opportunity` (core_index 13), with subkinds treasure_rumour, contest, unexplored_ruin, pilgrimage, bounty.
5c. Knobs `quests.callback_rate`, `quests.lure_rate`, `quests.opening_hook`, `quests.arrival_director_days`; stream `QST_Callback`. The consolidated numbering for all requested constants is in `docs/DESIGN_DATA_INDEX.md`.
6. Event kinds: `SituationClosed` (payload outcome and approach), `SiteCleared`, `Seizure`, `Famine`,
   `ThreatEscalated`, `CaravanRecovered`, `CaravanLost`, `Reconciled`, `Judgement`, `FeudEscalated`, `DebtForgiven`,
   `DebtCollected`, `MissingPresumedDead`, `Pardon`, `Massacre`, `Riot`, `PlagueEnded`, `FactionDissolved`, `Purge`,
   `Rite`, `Burial`, `Expulsion`. Some could fold into `Deed` subkinds if the list must stay short.
7. Predicate fields beyond the existing columns: `settlement.stock` in days of demand (derived), an abstract per-Site
   `sanctity` value (`fx`), `debt.balance` as a debt-bond payload, and `event.exists` as a query op. The Situation
   row's single `predicate` holds only the head row; compound goals need a small `QuestPredicate[≤4]` side list on
   the Quest row.
8. Situation row: a `strikes: u8` field for the `recurring` ladder, and a `ladder: u8`.
9. Quest row: `beat` (the frame template) and `twist` exist; add `variant: u8` (goal variant) and `credit: u8`
   (ambition_ladder).

**Content/biomes**: the POI `situations` lists already match these kinds. `gibbet_cage` and `hanging_tree` could add
`debt` and `heresy` respectively.

## 13. Lint (proposed, for `tools/config_lint.py`)

- Every `consequence` reference resolves to a row; every row has a theme chronicle line.
- Every template referenced by a quest kind exists and has theme text.
- Every `stream` is a registered constant and every `knob` exists in the schema.
- Every dark template beat that shows remains has `off`, `low` and `full` variants.

All four checks pass today; the script used is described in the hand-off report.
