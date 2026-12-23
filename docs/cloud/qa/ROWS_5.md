# ROWS 5: the second setting, a mod, The Crown again, a league and a plot

QA, the fourth session, 2026-12-23, 12:20 UTC. **Trees:** `cloud-z-next3` ae3aa30aa; T's tree `cloud-t-one` adeb9f3ab where it says so. Drivers `claude/cloud-qa-modular` eb6456a95. Country off, headless, one run each unless said. Missing things first.

| Row | Tree | Grade | Why |
| --- | --- | --- | --- |
| 14 Modular | next3 | **D** (stays) | Both other settings are buttons, not worlds. New and good: a pack installs, its quest plays to the end, a broken pack is explained and harms nothing |
| 14 Modular | **cloud-t-one** | **B-** | A real small world, well written, with a choice that counts. A corner still: one story, over on the second morning |
| 8 Quests | next3 | **B-** (stays) | The Crown ends "crowned" again; its goal line never names it. 7 of 41 endings seen |
| 9 Politics and war | next3 | **B** (stays) | A league: good. A plot: good until it fails |

## The three worst
1. **"You are thrown into the prison at Selomar for a year", and he stands on the green, free.** (U) A noble's plot failed; the books call him captive; in the same minute he reads the map table, walks on, and Marta asks him for grain. F5 and F9 change nothing. `plot_desk.gd` passes the verdict on as words; nothing in `scenes/valley` acts on it. Exile and the gallows were not played: please look at both.
2. **Prehistoric and Steampunk are false on next3, and Steampunk is worse than Fantasy:** people lose their answers (asked about Gorm Ironhand, Torwald says nothing at all). (T, Z) `cloud-t-one` takes Steampunk off the list and gives Prehistoric its camp.
3. **"Turn on" on the Mods page does nothing by Enter.** (T has a cure, 768211c5c; Z should take it. The cure was not replayed.) By mouse it works.

## The second setting
- **Prehistoric on next3** has its own moon, some names, a Speaking Stone, and beside them the steel sword, 150 coppers, the Flagon, the Empire, a slate with iron at 112. The prompt says "Talk to Torwald Reed", the card "Bodo First-Spear".
- **The camp on `cloud-t-one`** (seed 9, three nights, real keys only from the title): barter, work at the weir, a child fed instead of the clan's racks, a tent raised; next day four people speak of it; F5, title, Continue hold. 334 texts read, no fantasy word in the camp.
- **What the camp lacks (T):** on days two and three everybody says the same sentence, word for word ("There are two more bowls at the long hearth since you came..."). "People were loud about it for a day" is said six hours after the deed. Ukko says "Bring something to hang" to a man with three baskets in hand, and has no such choice. New Journey still offers "Rule a Realm" there: Yvain of Keliford, who has "walked alone since the thaw" and has no realm.
- **For Z:** adeb9f3ab lacks some of next3's work. Merge it, do not put it in place of.

## A mod, as the guide tells it (`heathland_kit`, next3)
| Quest | Item | Spell | Biome, culture, building |
| --- | --- | --- | --- |
| **met**, taken from the board, done, holds after F9 | **met** | not seen; not tried with a staff in hand | **not met**: they need the country, and the guide does not say a player cannot turn it on |

- The guide never says where the mods folder lies on his disk, and no button opens it. The example errand is a loss: timber for 95, reward 12.
- **Four broken packs at once:** the game starts, 0 errors, the Mods page gives each its reason. The title says nothing. An errand for a good that does not exist passes both the lint and the game. (T)

## The Crown
- 5 meetings, "crowned" on day 7, the echo on day 14; F5 and F9 hold; Brana speaks to him at the hall a week later, well written.
- **The goal line never names the next meeting:** "Rest the night at the Sunken Flagon", then twelve days of "Buy at the market, and read the notice board". The map's mark knows. (MQ, Z)
- 21 nights and waits for 5 meetings; on the last day 14 hours, one at a time, "after dark". A key to wait until dark would mend it. The climax is a card, read at the mill. (MQ)
- "Plots are hanging business": the Chronicle refused both steps, so he was never in a plot. (MQ, U)
- A second ending was not reached; the test player stuck inside the Flagon, probably its own fault.

## A league and a plot
- **League:** offered on the map table with its price (75, and "will hold it against you") and the men it brings. Seed 6: 40 men became 246 against 247, and the battle was won. Seed 11: the others had leagued before him, 160 against 183, lost. F5 and F9 hold. **SP: V102 yes.** (U's own player, 28 of 28.)
- **Plot,** as Thora of Bramilmere: a claimant found, four won over in two days, each with two chances shown first (would join, would tell). Asking is free, so a whole court can be asked in ten minutes. (U)
- A ruler's "Plots against you" opens on "The blow: strike, rise, or walk away"; the true answer, that none has reached his ears, is filed behind it. (U)
