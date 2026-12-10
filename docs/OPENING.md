# OPENING — backgrounds, the arrival script, and the first 10 minutes

Owner: the M2 workflow (DESIGN_DATA_INDEX §6 decision 4). Status: v1 for the inn slice (Brackenford, the Sunken Flagon). The code is in `game/people/opening.gd` and `game/people/data/backgrounds.json`. Its tests are `game/people/tests/test_opening.gd` and `game/dialogue/tests/test_next_day.gd`.

The problem this answers is fun review S1 and GAPS G-32: "nobody owns the first two hours". A systemic sandbox with no tutorial loses players within 20 minutes. The fix is not a tutorial level. The opening is **pre-ripened real state**: the world is chosen and seeded so that, within ten minutes, the player has:

- met someone loud;
- heard about trouble;
- seen something dark;
- been tied to someone by their own past;
- done one thing that the town will talk about tomorrow.

## 1. Data hooks (all existing)

| hook | what it decides | draw |
|---|---|---|
| `quests/director.json → arrival` | the start picker's guarantees (`must`, `nice`), arrival mode for `quests.arrival_director_days`, and its exit rule | `QST_Director` key 0 |
| `cultures/_observances.json → start_bias` | the start date is 1–3 days before a core holiday (`start.near_holiday_days`), and the season (`time.start_season`) | `GEN_Background` key 1 |
| `GEN_Background` (0x0209) | the background and its personal tie (this doc) | `GEN_Background` key 0, entity = the player's Person id |
| `player.background_mode` | `generated` (default), `preset`, `custom` | — |
| `quests.opening_hook` | false restores the old start (no pre-ripening) | — |

Key 0 belongs to the background and key 1 to the start date, so the two never disturb each other or any other draw.

## 2. Backgrounds

There are no classes. A background is three things:

- a **skill and kit bundle** (the 19 skill ids of DESIGN_DATA_INDEX §6.1);
- a starting purse and a look phrase (what strangers call you: "a stranger with a notched sword…");
- **one personal tie written into the actor graph**. The tie is not flavour text. It is a bond, a debt Situation, a learned secret or a lost_item Situation with a real holder, so the sim and dialogue act on it from minute one.

| preset | skills (0–100) | kit | coin | tie written at jump-in |
|---|---|---|---|---|
| **Sellsword** | blade 35, athletics 25, heavy 20, unarmed 15, speech 5 | short sword, gambeson, bedroll, whetstone | 18 | `debt_owed`: a `debt` Situation (12 crowns, 14 days) owed to the innkeeper or a merchant. Their opinion starts at −15 |
| **Hedge-witch** | lore 30, water 25, craft 20, earth 15 | staff, herb satchel, mortar | 9 | `kin`: a kin bond with a farmer or elder, and a weaker kin bond with *their* kin (so Mags knows you as Wendel's) |
| **Pilgrim** | lore 25, speech 25, sanctity 15, athletics 15 | staff, prayer beads, waterskin | 6 | `mentor`: a mentor bond with the priest |
| **Smuggler** | stealth 30, trade 25, short 20, speech 15 | knife, lockpicks, false-bottom pack | 26 | `rival`: a rival bond with the drover or a criminal. You **already know one of their secrets** (an Info row for a SECRET event they did; in the slice, Brannoc's loaded dice) |
| **Nobody** | athletics 15, craft 10, stealth 10, speech 10 | knife, bread | 3 | `heirloom`: a `lost_item` Situation ("your grandfather's brass compass") whose holder is a real person in the room |
| **generated** | the bundle of the preset that matches the drawn tie | | | `GEN_Background` key 0 picks the tie kind by `generated.tie_weights` (kin 3, debt_owed 2, debt_due 2, rival 2, heirloom 2, mentor 1). It then picks a partner among the present notables, weighted by how much state each already carries (memories + relationships), so busy people are likelier ties. The hook sentence is built from the result ("Pip the bard is your kin; they have not seen you since you were small.") |

`custom` means full custom (G-60): the player picks the bundle, and the tie is drawn as for `generated`. At world scale, generated backgrounds also read the history ("a refugee of the burning of Harrowmere"); that needs the Chronicle binding (M6).

**Multiplayer.** Every joining player runs `Opening.apply` as part of the journaled PlayerJoined handling. The tie is a pure function of (world seed, Person id), so a late joiner gets their own tie, and two players can be tied to the same NPC in different ways.

## 3. The arrival script (the inn slice)

The start picker (`QST_Director` key 0) has already chosen a settlement and date where the `must` list holds. The director then runs in ARRIVAL mode for `quests.arrival_director_days` (default 2).

| time (real) | what happens | where it comes from |
|---|---|---|
| 0:00 | The player wakes or arrives at the inn door at dusk, 1–3 days before a holiday. The room is full: dice at one table, a bard, a sleeper, a watchman on the balcony | `InnSeed` evening (18:00), schedules from traits (`activities.json`) |
| 0:00–0:30 | **Loud notable**: every notable in earshot shows a visible quirk. Marta hums, Brannoc rattles his dice and bets on everything, Wendel whittles, Tobble whistles. (`showcase_notable` greeting first is a scene/director item, not yet built) | `BarkDirector`: a `tell` on first sight and a quirk bark within 14 s; the first conversation always carries the tic |
| 0:30–3:00 | **Personal tie**: the tie partner's first conversation reflects it. Kin greet warmly. A creditor names the debt. A rival needles you. The heirloom glints on Brannoc's table | `Opening.apply` → bond / Situation; `greet` fragments keyed on `rel.bonds` and opinion |
| 1:00–5:00 | **Boiling Situation**: at least 3 people in the room can tell you about the lost caravan. Harl asks for help (`request.hook`). The price of drink is up because of it ("Blame the caravan from the East Road…") | the cast Situation `caravan_missing` (ladder 2); table rumours; `prices.cause_phrase` |
| 2:00–6:00 | **Dark POI**: the hanging at Gallows Hill comes up in rumours ("Kicked a long while…"), and the gibbet is visible from the inn door | an Execution event at a `gallows` site; the scene places the hill in view |
| any | **Physics toy**: thatch on the roof (Tobble the thatcher), the well in the yard, the hearth | MatterSim props within 100 m (scene) |
| 5:00–10:00 | **First deed**: the room gives the player something to do: a bet with Brannoc, a purse within reach, Harl's errand, Mags's questions. Whatever they do is a Deed with witnesses by sight line | `CrimeWitness`, `submit_deed`, crime barks |
| next game day | **First consequence**: someone who was not there brings it up, with a source ("word is you've light fingers - Wendel found out the hard way…"). The watch may come for a thief | `test_next_day`, `test_crime_chain` |

The director's arrival mode ends after `quests.arrival_director_days`, or when the player resolves one Situation.

## 4. The "first 10 minutes" gate

**Sim half (automated, headless, must pass on every change to people/ or dialogue/):**

1. `test_opening.gd` runs for each preset, and for generated backgrounds for slots 0–3:
   - the tie exists with someone present;
   - `loud_notable`, `boiling_situation` and `personal_tie` hold;
   - the data side of `dark_poi_in_sight` holds;
   - the tie partner's first words differ from those spoken to a player with no tie;
   - generated ties are deterministic per player and vary across players.
2. `test_next_day.gd`: one deed changes what an uninvolved NPC says the next day, as a second-hand line with a named source.
3. `test_crime_chain.gd`: crime → witness by sight line → rumour → the guard's arrest → resist → Defeat → Situation.

**Scene half (integrator, with a capture at `--fixed-fps`; view the frames):**

1. Spawn at the inn door with the default knobs. Capture at 30 s: at least 2 quirk barks or tells on screen or in the caption log.
2. Capture at 2 min from the door: the gallows can be seen (`dark_poi_in_sight`), unless `content.dark_places` = 0.
3. At least one MatterSim prop the player can poke lies within 100 m (thatch, well, hearth).
4. Scripted input: talk to the tie partner (a tie line appears), then to Harl (a request hook appears), then lift Tobble's purse.
   - Advance to the next evening and talk to Mags: a deed line appears.
   - Talk to Rusk: the arrest flow opens.
5. All of it runs twice with the same seed and gives the same state hash.

A run passes when every sim check is PASS and the five scene items are seen in the captured frames.

## 5. Knobs

| knob | effect on the opening |
|---|---|
| `player.background_mode` | generated / preset / custom |
| `quests.opening_hook` | false: no pre-ripening (old behaviour) |
| `quests.arrival_director_days` | how long arrival mode lasts (0–5, default 2) |
| `start.near_holiday_days`, `time.start_season` | start date and season (key 1) |
| `content.dark_places` | 0 removes the dark-POI guarantee |
| `player.crime_witnesses` | lenient / realistic / omniscient, for the first deed |
| `dialogue.deed_talk`, `dialogue.bark_rate` | how readily the town talks about you, and how chatty the room is |

## 6. Open items
- The skill and kit bundle lives in the people stub (`extra[player].skills/kit`) until the player record has skills (M3 combat, M4 crafting).
- Start-picker scoring across settlements needs the world-scale Chronicle (M6). The inn slice is hand-ripened (`inn_cast.json`) to satisfy the same `must` list.
- The generated tie kinds also need world-state variants: "refugee of <burned settlement>" and "recruit of <the Duke>" (M6, with jump-in).
