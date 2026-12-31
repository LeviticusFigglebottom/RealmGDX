# A thief's day in the country (cloud X, 25 December 2026)

The lead's order: one whole story of crime in a country town, by keys, on three seeds; fun to do, fair to lose, never a card out of nowhere. The story is
`test_life_thief_country` (nine gates; it prints every line he is told, with the hour: read it). Seeds 1 to 3, Old Empire, the near country.

## What happens now

| He | The town, at once | A day later | A week | A season |
| --- | --- | --- | --- | --- |
| steals by day, seen | cries by name; a guard within the cry comes, else the word reaches the watch within the hour; the card names the charge | keepers refuse, ask half as much again or warn | the bounty has worn off; whom he robbed serves him with an eye on his hands | the one he robbed still counts his change |
| pays, or sits | the matter is closed, the keepers serve him; the one robbed is square with him, and says so | the next town has nothing to tell | | |
| resists and runs | on the sheet; the watchman gives up at the town's edge, sooner in fog, rain and dark | asked for again when he comes back; elsewhere only in the same realm | as above | |
| gets away | | the next place and people on the road speak of a thief in that town, without a name, for twenty days | | |
| forces a back door (once a shutter; a lock now, stealth.md), unseen | "Nobody saw you" | from the morning on the town talks of it, by nobody's name | "They never found who was at the Long Store" | |
| the same, caught | one cry, both charges | the watch | as by day | |
| is out in a curfew | a door opens, a lantern, "Who's that?", then the card: fine, bribe, reason, lock-up, or his heels | | | |

## What was wrong (seen in the first telling, on batch 9 c667554d1)

1. **By night every stall at a shop's door had its 20 coppers lying there** with its keeper in bed, and sold as well. It is packed up now (`SettlementServices.shut_line`, 20:00 to 6:00
   unless the keeper is in that house and awake).
2. **An unseen theft was no loss to anybody:** "They will find the shutter in the morning", and nobody spoke of it. Now they do, five hours later at the earliest.
3. **A week off and all was forgotten,** by the man he had robbed too, and a witness said "You have answered for it" though he never had.
4. **The next town and the road never heard of it.**
5. **A curfew was one for the world:** proclaimed for the country town he was in and kept only in Belorgard's streets. It belongs to its town now (`curfew.sid`), whose own watch keeps it.
6. A shutter that screams told him twice of one cry. The first of eight witnesses could be forgotten for the eighth: "someone saw you".

## Where it is

`TownMemory` (kinds `robbed`, `loss`, `crime`; saved with the rest, docs/SAVES.md), `ValleyLawTowns._kept_in_mind` and `manner`, `ValleyNightLife._seen_in_town` and `_comes_out`,
the words in `voices.json` (`remember`, `sore`, `unanswered`) and `night_live.json` (`comes_out`, `word_town`).

## Left as it is, on purpose or for later

- Outside a curfew a village had nobody of the watch abroad by night (0 of 88 out of doors at 23:00, seed 2). N's lantern (`cloud-n-lantern`, batch 10) goes from door to door there now; its bearer sees like anybody.
- The bounty wears off 6 coppers a day (law.md): four days for a stall's theft. Not touched.

## With it: four rows of QA's AUDIT_10

- **Row 2:** a night is no ware behind "Buy" any more; an inn's first page has "A bed for the night" (`TownLife._beds`): how many and from what price, shut by day with the hour, "Every bed is taken tonight"; behind it the beds and nothing else.
- **Row 3:** after the night the card is gone and he wakes with a line of the house and the sky over it. The bells are those of the place he is in or just outside (`TownRhythm.in_earshot`, 250 m); out in the country none, and none that rang more than two and a half hours ago.
- **Row 5:** a change of the laws is told one law a person, in their own words, each once in the place, for twelve days (`RealmLawBook.folk_say`, `folk_says` in `law_words.json`). What pops up is its first sentence; the whole list hangs on the board and stands in the journal.
- **Row 7:** when a keeper stands at their own door the house's card begins with "A word with ..." (`TownLife.keeper_by`).
