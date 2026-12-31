# Lane N: the heirs at a death, the hound over a load, the pen by his own house

Branch `claude/cloud-n-heirs`. Linux headless; NOT GPU-verified. Ledger rows A41, A47, A10.

## What a player can do now

| | Before | Now |
| --- | --- | --- |
| **Heirs** (Ironman saves on) | a death handed the road to the named child, or the eldest grown; no choice | With two or more children grown a card asks **who takes up the road** |
| **Hound** | followed after a load; told to stay, it sat beside him after Continue wherever he had left it | it follows on, and one told to stay is where it was told to |
| **Pen** | hens and goats only at the farm's pen | a pen of his own by his finished homestead |

### The heirs
1. He falls. The hours pass as before, and the card stands before the Flagon's door: how he died, the custom of the family's town, who is too small yet, the purse less the
   tenth, the houses and land. One row for each grown child: name, which child, how many days old, and the claim. Keys **1** to **9**, or the arrows and Enter.
2. The **custom** is the people's own, from `data/cultures/*.json` (`law.succession_bias`), within the journey's rule `politics.succession_laws`: *eldest* (Hearthfolk, Imperial,
   Forgefolk) or *named* (the other peoples: whoever the parent named by "Name ... as heir" comes first, then the eldest). It orders the card and says who has the claim. He may take any.
3. Whoever had the claim and is **passed over** is cold to him: says so when he speaks to them (E), and has one row, "Pay ... the share of ...": a fifth of the purse he took over, 10 to 400 copper.
   Paid, it is forgiven. Nothing worse comes of it.
4. **One grown child**: no question. The last card says that there is no other child, or who is too small.
5. **F5** at the card says that the journey keeps itself, **F9** that the card comes first, **Esc** brings the card back. The death is written down with the question open: leaving to the title
   and Continue finds the same question. Purse, house, estate, horse and standing pass as before (`ValleyFamily.hand_on`).

### The hound
Adopt (E beside the stray before the Flagon, key 1), walk, F5, F9: it is at his heel and follows on. Told to stay (E, key 2), it is on its spot after F9 and after Continue; H calls it.

### The pen
1. When the homestead stands: E at the level spot beside it, "Put up a pen" (2 timber from his goods, 90 minutes).
2. At the farm's pen: buy as before, then "Drive your animals home to your own pen" (45 minutes). At his own pen the same the other way.
3. Feed them there (a measure of his own grain a day), collect eggs and milk in baskets, eat. The rules and numbers are the farm pen's own (`land.json` "pen"). The most he may keep (4 hens, 2 goats) is
   counted over both pens, so that a second pen is no second income. No fodder is sold there: the farmer is not there.
4. **Raid**: while the captain of the crag lives, or a host is about the town, men may look his pen over (the odds of the hired hands' shed, `valley_hands.json`). He is told, and the pen's card says so. On the
   next day they may come, and one beast is gone. Driven back to the farm they are safe.

## How it is kept
`FamilyHeirs` (custom, order, card, share), `ValleyJourneysEnd` (the question, `journey.heir_wait`), `HomePen` (a second record in `ValleyLand`'s own pen rules). Words: `valley_household.json` "heirs",
`land.json` "home_pen". Saves: `docs/SAVES.md` (all optional; older saves open unchanged).

`test_life_permadeath` PH1 has two children of age, so it is now asked and answers with key 2 before the last card; its old checks stand unchanged.

## Proof (31 December, on the join with batch 11)

| Test | What | Result |
| --- | --- | --- |
| `test_n_heirs` | the custom of each people, the order, the share, the words | 5 of 5; planted `bookish` red |
| `test_n_heirs_e2e` | seed 12, an Ironman journey: card, keys, F5, F9, Esc, Continue, choice, share, the next death | 9 of 9; planted `deaf` (HE3, HE5, HE6), `tame` (HE5), `once` (HE2) red |
| `test_n_hound_e2e` | seed 11: at heel, F9, told to stay, the whistle, the title and Continue | 6 of 6; planted `circles` and `lost` red (HO3, HO4) |
| `test_n_home_pen_e2e` | seed 11: built, driven, a week of feeding, kept over F9 and Continue, the raid | 7 of 7; planted `barren` (HP3), `forgets` (HP4), `guarded` (HP5) red |
| `test_life_permadeath` | the death by the outlaws' blades, the choice by key 2, the title and Continue, a fall left by the menu | 17 of 17; planted `beside` red (PH2, PH3) |

**The choice was lost** when he chose within a second or two and left for the title: it was to be saved beside the death's own save, which was still being written, and a save asked for beside one in
flight is put off. That one is brought to its end first now (`ValleyJourneysEnd._choose`).

HARNESS: he is wed and has his children by the valley's own functions within a minute, their days of birth are set back; purse, grain and timber are filled; the builders' days are worked by code; the
raid's day is set.

**The hound could not be reached** because its place at heel was counted before him and not behind him (his front is +z). Cured on `claude/cloud-n-p4`, for the build before this one.

## Left out
- No court case over a will: the share and the coldness are all.
- Fire does not take the animals, and no raider is seen at the pen: it is news on the day.
- A hired hand tends the farm's pen, not the one by the house.
- How long a childhood lasts is untouched (a lead's decision).
- Brothers and sisters still stand in the family's book as the heir's own children (as before this branch).

## For the PC to photograph
1. The card of the heirs with three rows, at 16:9 and at the largest text; behind it nobody stands before the Flagon's door.
2. The pen beside a finished cottage, by day: rails and beasts on open ground, clear of the house? Two hens and a goat, do they stand inside the rails?
