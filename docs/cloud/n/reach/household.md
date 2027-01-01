# Lane N: the household (wedding guests, children, hours, a death)

Branch `claude/cloud-n-household`. In Belorgard and in a village of the country alike. Linux headless; NOT GPU-verified.

## What was there, what was missing

| | Before | Now |
| --- | --- | --- |
| Wedding | a card on the green, one remark | neighbours walk there and stand round the two |
| Child | a row in the book; in his own homestead a body in the hall that never grew | one of the town's people, by day and night, who grows |
| Hours | husband or wife kept their trade's day and slept in his house | supper together, days away are counted |
| Death | Belorgard's burials, graves, heirs of a post: **overtaken by** `TownLives` (docs/cloud/x/lives.md); a village's mourning for the Chronicle's dead: **overtaken by** `VillageDay` "sorrow". Husband or wife never died | an illness that is foretold and can be nursed; he may be widowed; both of those are used |

## What a player meets

1. **The wedding.** From nine to two on the first three mornings after the yes, six to twelve people come: the bride's or groom's house, who knows him,
   then neighbours. Who thinks ill of him stays away; in a siege, a plague or a fire nobody comes. The card names them. "Say your vows, and ale for
   everybody after" costs 40 and is remembered. Three call out by name. They go to the inn for some hours. On the next two days each says one thing of this
   very pair (kin, the ale, the presents), once.
2. **A child.** Three days a cradle by the door, by day ("Look in on Wren"). Then small, before the door; then it runs about the middle of the place; from
   the fourteenth day a youth who lends a hand (by nature: the yard, the shrine, the granary; in a village the field and the parent's work); at twenty grown,
   as before. Same face, older. It speaks for itself, alone, by age; he can play with it once a day and ask what it did. How fond it is of him falls by one a
   day and rises with play and supper.
3. **The hours.** Husband or wife and child are at home from six to eight. "Sit down to supper with them" (45 minutes, a meal, once a day). Three days without
   a word are counted in the first sentence; from seven on it cools them, and suppers warm them again. "Our family" says where each child is.
4. **The room.** In a house he bought in a village they stand in the room when the hour has them at home, and are spoken with there.
5. **Illness and death.** Not in the first thirty days of marriage and at most once in ninety. It lasts six days (nine for the old): kept at home, two hours a day
   before the door. "Sit with ..." once a day, "Send for the healer" (20). Uncared for three in ten of the grown die, nursed nobody; of the old six in ten, nursed
   one in ten at least. Then a burial the day after: in Belorgard by the shrine with a stone; in a village they stand together from ten to twelve, and he with
   them. He is left some savings and a keepsake. Neighbours say one sentence each, the child mourns. For ten days nobody is to be courted, then he may wed again.
   Whoever else kills husband or wife (a blade, the war) widows him the same way.

## How it is kept

`HouseholdDay` (rules, pure), `ValleyHousehold` (the scene, ticked by `ValleyFamily`), words and numbers `data/ai/valley_household.json`. The family's day is
handed to the town's own people: `ResidentScheduleTable.bidden` and `SettlementCrowd.bid`; the town's matters, a siege, a burial go before it. Children are of the
crowd: `ValleyResidents.take_in`, `SettlementCrowd.take_in` (last in the cast, so nobody else's hours move). Saves: `docs/SAVES.md`, `family_heir_pets.gd`.

## Proof

| Test | What | Result (30 December) |
| --- | --- | --- |
| `test_n_household` | the rules, no scene | 8 of 8; planted `hopeless` red (HR4) |
| `test_n_household_page` | what the Household page may read | 6 of 6; planted `blabs` red (HP5) |
| `test_n_household_e2e` | a village (Belabrook), seed 1, from New Journey, some five weeks by keys with F5 and F9 | 15 of 15 |
| `test_n_household_home_e2e` | the same in Belorgard with Orin Hartley, seed 1 | 13 of 13 (run as `where=home`) |

Planted in the walked test, each red: `alone` (HW1 to HW3), `unborn` (HC1, HC2, then the test ends), `no_hours` (HH1, HH2), `behind` (HR1), `undying` (HD2, HD3).
HARNESS: he is set down beside people, the days go by, whom he courts thinks well of him, the illness is sent, the purse for the house is filled. Seed 1 only.

## For the page

`ValleyHousehold.household(session, slot)` -> `{people, wedding, away_days}`, `{}` until he has courted somebody; the shape is INTERFACE's. It reads only. `habit` comes from
custom (the table's plain day, the village's plain hours, the family's supper), never from where a body stands. News of an illness or a death reaches him at once
within 160 m of the town's middle, else after two days; until then neither notice, purse nor page says it.

**An older save** shows husband or wife and children whole. `since_tick` of somebody only courted is 0 (the day was not kept), and those courted before are counted to
the first generation: after a succession the parent's are not the heir's. Until now no save forgot a dead husband or wife, for they could not die in his keeping; one
who was killed stood in the book as living and is widowed at the first look, with the day of the death from the people's store. The husband or wife of a parent whose
road he took up is kept (`lineage_history.spouse_id`) and is not on the page: that marriage was not his.

## Not done

- Children of the house never die, nor fall ill. A raid has no scene of its own: whoever is killed in one is mourned.
- A child has no body of its own below the size of a child: the small one is the child's figure at 78 in a hundred.
- The retired parent of a grown heir is still not met in the world.
- The Flagon has no family room: whoever has no house has the cradle before the Flagon's door.

## For the PC to photograph

1. A wedding on the green at Belorgard, ten in the morning, and one before a village's well: does the ring stand clear, do they look at the two?
2. The cradle by the door at ten; the small child before the door; the child at the well beside the town's own; the youth. Is the small one's size believable?
3. The room of a village house at half past seven with husband or wife and child: do they stand clear of table and hearth?
4. The one who is ill on the stool before the door at half past ten; a village standing together on the morning after.
