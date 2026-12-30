# Lane N: the heirs at a death, the hound over a load, the pen by his own house

Branch `claude/cloud-n-heirs`. Linux headless; NOT GPU-verified. Ledger rows A41, A47, A10.

## What a player can do now

| | Before | Now |
| --- | --- | --- |
| **Heirs** (Ironman saves on) | a death handed the road to the named child, or the eldest grown; no choice | With two or more children grown a card asks **who takes up the road** |
| **Hound** | followed after a load; told to stay, it sat beside him after Continue wherever he had left it | it follows on (proved); one told to stay is to be where it was told to (red, see below) |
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
Adopt (E beside the stray before the Flagon, key 1), walk, F5, F9: it is at his heel and follows on. Meant, and not proved yet: told to stay (E, key 2), it is on its spot after F9 and after Continue; H calls it.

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

## Proof, as it stands (WIP, stopped by the lead's order on 30 December)

| Test | What | Result |
| --- | --- | --- |
| `test_n_heirs` | the custom of each people, the order, the share, the words | 5 of 5 |
| `test_n_heirs_e2e` | seed 12, an Ironman journey: card, keys, F5, F9, Esc, Continue, choice, share, the next death | 9 of 9 |
| `test_n_hound_e2e` | seed 11: follows on after F5 and F9 (HO2) | 4 of 6: **HO3 and HO4 red** (below) |
| `test_n_home_pen_e2e` | seed 11: built, driven, kept over F9 and Continue (HP1, HP2, HP4) | 5 of 7: **HP3 and HP5 red**: the test's own clock did not pass a day; mended, not run again |
| `test_every_script_loads` | | green, before the last edits of two tests |

HARNESS: he is wed and has his children by the valley's own functions within a minute, their days of birth are set back; purse, grain and timber are filled; the builders' days are worked by code.

**Not run**: every planted fault (`N_HEIRS_PLANT` bookish, deaf, tame, once; `N_HOUND_PLANT` lost, circles; `N_PEN_PLANT` barren, forgets, guarded); `test_life_permadeath` with its new key step;
`test_n_family_e2e`, `test_n_family_unit`, `test_n_fix_barrel_dog`, `test_n_land_unit`, `test_n_land_e2e`, `test_w_no_money_loop` on this branch. The feeding, the week's goods and the raid at his own pen are therefore not proved.

**HO3, HO4**: the hound at heel goes before whoever walks up to it and stops 1.9 m off, just out of the key's reach (1.8 m), so "stay" cannot be told by simply stepping up to it. Standing still it no longer circles
(`PET_REST_M`), which is not enough: it must also rest while he comes toward it. The keeping of its spot (`pets[id].at`) is written but not proved.

## Left out
- No court case over a will: the share and the coldness are all.
- Fire does not take the animals, and no raider is seen at the pen: it is news on the day.
- A hired hand tends the farm's pen, not the one by the house.
- How long a childhood lasts is untouched (a lead's decision).
- Brothers and sisters still stand in the family's book as the heir's own children (as before this branch).

## For the PC to photograph
1. The card of the heirs with three rows, at 16:9 and at the largest text; behind it nobody stands before the Flagon's door.
2. The pen beside a finished cottage, by day: rails and beasts on open ground, clear of the house? Two hens and a goat, do they stand inside the rails?
