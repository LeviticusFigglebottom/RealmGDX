# People with lives (V129, cloud X)

The walked town was a fixed cast: nobody was born and nobody died but by the player's hand. Now the Chronicle's toll
and its births fall on the people one meets: a neighbour dies in the night, the town buries them the next day at noon,
somebody of the house (or a sworn hand) takes the post, and a cradle stands by a door.

## What the player meets

| When | What |
| --- | --- |
| A death | A toast and a journal line: who, of what, and "The burial is tomorrow at noon, by the shrine on the east road." The post stands empty two to four days. |
| Talk | Each neighbour says one line about the dead, by what they thought of them (fond, plain, cold, kin), and before the burial when it is. Ten days, then no more. |
| The burial | From 09:30 the bereaved (up to six: kin, the nearest, the priest) walk out; from 11:00 to 13:30 the key by the grave is "Stand with them at {first}'s grave". Kin think better of him by 6 points of 100, the others by 2, once. Later they say they saw him there. |
| The grave | Stays, with a stone to read (name, trade, month and year, age). Twelve plots; the oldest is used again, a keeper's last. |
| The heir | A new person at the post, in the same house: name, sex, face, nature of their own, half the late keeper's friendships and half of what they thought of the player, and three of the player's deeds at second hand. The first words are about the late keeper, warm or cold by what was told. The healer's prompts, the granary's card and the guild seats say the new name. |
| A child | Spoken of for twenty days before. A cradle by the parent's door by day, two weeks. "Leave 6 coppers for {first}", once; after that "Look in on". A walked parent sits at the door for a week and a neighbour minds the stall. |
| Years | The two at the well leave the games at fourteen; the next child of the town plays there, and one who grew up may take a post. At sixty-two a face grows old. |
| Away | All of it is lived day by day in order at the next sync, and told in one line: "While you were away: ...". |
| The Flagon | A regular who has died does not sit at their table. |

## Whose deaths, and how many

What the Chronicle tells of a town: its head count, food, plague and winter (`get_settlements`), and Birth and Death
events of its *notables* only. The households' own births and deaths are drawn once a year in
`sys_people.cpp intent_demography` and only their sum shows, in the head count. No `chronicle/` change was made: the same
toll by age, with the same hunger (up to 3x) and plague (4x), is laid on the walked people by their own ages, and on the
rest of the head count for the households behind the other doors ("Edony Marsh, Wendel Marsh's cousin"). A town of over
a thousand counts as ninety here (`street`): that is how many the walked people know by name. Births are the
Chronicle's common birth rate plus what the head count grew by in the last year. Each adds up day by day and falls due at one, so the
mean is held and nothing clusters.

Measured (`test_lives_rules`, eight towns, ten years, head count 93): 31 walked deaths (three to five a town, mean age
56), 167 burials in all (two a year), 216 births (nearly three a year); no post empty longer than four days, nineteen posts
kept or eighteen with one empty; a funeral and a birth within the first ninety days in eight towns of eight. In one journey
of New Journey's own (seed 11): the first walked death on day 141. A year is lived in 18 ms.

- **Mean**: the Chronicle's own rates. **Loop back**: the old die first and heirs are twenty to thirty-three, so a town
  that has buried many is young. **Caps**: 45 days between two walked deaths, three in any year (a plague too), one
  burial at a time, never two of the posts one leans on most in a row.
- **Spared**: the Flagon's keeper and the lord of the yard, always (scenes are written round them); the captain while the
  crag stands; a guard with a warrant in hand; whoever marches with the levy; the tie the player came with; whom he
  courts or wed; whoever his open quest, order or keepsake names.
- **Killed otherwise**: a resident who fell with the levy (`RealmWatch.absent_keys` "fell") was gone for good and the post
  with them; now a stone is set and the post is filled. The same road takes anybody whose Person is dead in the store.
  (The walked town has no way to kill a neighbour by hand today: only the crag's bandits and levied men can fall.)

## Where it is

- `game/people/town_lives.gd` (TownLives): the rules, pure, on `PersonStore.lives`. RealmRng by day and purpose.
- `game/scenes/valley/valley_deeds.gd` `live_on`, `lives_ctx`, `spared_now`, `name_councillors`: called from `sync()`.
- `game/scenes/valley/valley_lives_life.gd` (ValleyLivesLife): the ValleyLife provider "lives": keys, props, news, talk.
- `game/ai/resident_schedule_table.gd` `_lives_plan`; `valley_residents.gd` `recast` and the graveside ring.
- The heir takes the resident's **key**. Every rule that asks for `orin_forge` finds whoever keeps the forge.
- `data/ai/town_lives.json`: every number and every word. Props `grave` and `cradle`: `tools/ai_props/aip_places.py`.

## Saves

`CRIM`, valley people: `PersonStore.lives` (docs/SAVES.md). A save without it begins the town's lives on the day it loads.

## Tests

- `game/tests/life/test_lives_rules.gd`: LR1 to LR11, seconds. Planted: heirs who never come, a toll six times over, a
  town that spares nobody.
- `game/tests/life/test_life_births_deaths.gd`: from New Journey, LB0 to LB8. Staged is only which day it is, by the
  rules' own question (`TownLives.next_death`, on a copy); time passes by the valley's one way.

## For the PC to photograph

1. The burying ground, west of the wayside shrine (first plot at about x 82, z -17.5): stones on the slope, noon of a
   burial with the half ring of mourners (pose `mourn`: head bowed, hands folded), and the same at dusk without them.
2. A cradle by a cottage door (cottage_n, cottage_s) in the morning, with the mother beside it; and a walked parent on
   the stool.
3. An heir at a stall: that the new body appears without a blink and does not have the late keeper's face.

## Known gaps

- Text written round the first keepers in quests that name them by hand (the onward threads' "Sister Odile", the crag
  quest's giver) keeps the first name; those people's own talk, prompts and cards do not.
- Other themes keep their own first cast, but heirs are named from the one pool in `town_lives.json` (a theme can layer
  its own).
- The player's own children do not age by this (they are `ValleyFamily`'s).
- Belorgard only: the towns of the country and the away towns keep their cast.

# Plan: a household's house can be struck (P16)

Not built. The player's own house is raided or set alight by somebody who has a reason, and he sees it: as it happens when
he is in town, as a ruin when he comes back. It waits for `claude/prod-burnt` (TownMarks, ValleyTownMarks, ValleyFireAlarm;
read at 894250fb8), which already does the hard half: one saved record of a house burning, burnt or under scaffold, the
house redrawn from it, the town called to a fire, a burnt-out household lodged at the Flagon.

**Who strikes, and why.** Nobody strikes a stranger.
1. A villain with a grudge against the slot (`VillainRoll` slots[slot] grudges: a lair cleared, a plan told to the watch).
2. The free company or a rival band he shamed (`ValleySellswords`, the warband's enemies), once told off.
3. War: a host that sacks the walked town (Chronicle `Sacked`, `ValleySiege`) spares his house no more than another.

**When.** An accumulator per slot, as `TownLives` has: a grudge adds up each day by its size, and falls due at one.
Mean: with one grudge at half strength, once in about 120 days. Caps: one strike in 60 days, never in the first 20 days,
never while a house of his is burnt or under scaffold, never the night he is defeated or in the lock-up. Loop back: a strike
spends the grudge (halves it), and a band beaten off at the door loses men (`VillainRoll` heat). The other way out: pay
them, clear the lair, or hire a watchman (`let_room` to a sellsword: the strike is met at the door).

**Told beforehand.** Two days ahead, one of: a knife in the door, a neighbour's word, the watch's. So he can be there.

**What happens.**
- *He is within 70 m of the house*: at 22:00 to 02:00 two to four of theirs come (the road encounter's own actors,
  `ValleyRoadEncounters`), one with a torch. Beaten: nothing burns. Else `ValleyTownMarks` lights the house, the alarm
  calls the town and the bucket crew, and how much is lost is what the live fire took (`live_fire_out`).
- *He is away or asleep elsewhere*: drawn on RealmRng by their number against his lodger, companions at home and the
  watch: beaten off, robbed, or burnt (`set_burning`, then `burnt_out(town, site, tick, -1)`; nobody of his pays the town).
  He hears of it at the next sync as one line of news, and sees it.
- *Robbed*: at most a third of the money in the chest and one of its goods, never items he made or was given.
  *Burnt*: a third of the money and half the goods are lost; furnishing sets are lost; the deed stays his.

**His house while it is down.** `ValleyHomes.standing_at_door` gains "burnt": the door says what is left. No bed, chest closed
but its contents kept, no upkeep, no rent, the lodger goes to the Flagon, `ValleyWeave.resident_home_lot` gives the Flagon
to his spouse. He pays the rebuilding or waits: the town raises it with the others (TownMarks scaffold, at least 5 + 5
days), or pays 40 coppers a day sooner. Then it stands, bare.

**The answer.** The raid is a deed with an agent he can find: the villain's people as Persons, a warrant from the watch
(`ValleyLaw`), and the lair on the map by a rumour. Killing the leader or having him judged ends the grudge.

**Family.** Spouse and children are never killed by it (`TownLives.spared_now` holds them). They are shaken: an opinion of
minus 20 permille if he was in town and did not come, plus 40 if he stood at the door.

**Files.** New `game/scenes/valley/valley_house_struck.gd` (rules on ValleyHomes' own `PLYR` state: `struck`: {due, last,
by, told, outcome}) and a ValleyLife provider `struck`; data `data/progression/valley_struck.json`. Edits: `valley_homes.gd`
(standing "burnt", upkeep and rent paused), `valley_homes_life.gd` (the door's words), `valley_weave.gd` (one line).
Nothing in `chronicle/`. TownMarks needs one thing it does not have: the two houses for sale and the homestead in its
`set_roll` of the walked town, and never chosen by the town's own fires for a stranger's ruin while he owns them.

**Proof.** `test_life_house_struck` from New Journey: buy Eastgate Cottage, earn a grudge by a cleared lair, the warning,
the night at the door won; F5/F9; a second journey away from home, the ruin seen, the scaffold, the bed again.
`test_struck_rules`: ten years in eight worlds, the mean and the caps; planted: a strike with no grudge, a strike on a
house already down, a chest emptied.

Order: (1) merge prod-burnt; (2) rules and the away case; (3) the night at the door; (4) the answer. About as much as V129.
