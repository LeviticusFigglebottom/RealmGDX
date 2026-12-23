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

Measured (`test_lives_rules`, eight towns, ten years, head count 93): RESULTS_HERE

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

