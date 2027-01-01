# A siege somebody asks him to help with

Cloud U, 1 January 2027. The lead's one standard for every quest, laid against the siege.

## What was wrong (read in the code, and in the log of `test_siege_seen`)
| The question | Before |
| --- | --- |
| Who asks? | Nobody. The four answers lay on a card at the besiegers' own banner, "Man the walls" beside "Join the besiegers' assault" |
| Why, and why him? | Said nowhere |
| How big, by when? | The day of the siege, never how long the town has |
| What has come of it? | One notice, the same for whoever fought and whoever slept |
| Told how often? | The beginning twice (the siege's notice and the herald's); the end of a fight twice (caption and notice); grain and a truce three times (caption, notice, card). Whoever rode into a town ten days ringed read that the host "lays siege" to it |
| In the journal? | No |

## What he meets now
1. **One notice** that the host is there, from the siege or the herald, whichever comes first.
2. **The serjeant of the watch**, at the town's works, by the key: how many they are and how many lie over there, why the host came (the
   Chronicle's own cause; nothing where it names none), why he asks *him*, and about how many days there are. His card has the town's two answers, the
   wall and the grain. The besiegers' pay and their captain's terms are at their banner, and only there.
3. **His hand given**, the journal and the goal line have it: who, why, a town's matter, the day, and what happens then. Nothing pops up; he has just said yes.
   The day is reckoned from the Chronicle's own siege, so a wall that holds is seen to give days.
4. **The next days** the serjeant speaks of what he did. Holding the wall is worth standing with the town (data `stood_for`), more the first time.
   Whoever went at the walls with the besiegers is sent away.
5. **The end**, told once, by the journal. The serjeant stays at the works three days and thanks him by what he did. In a town that fell he is not there.

Rulers on either side keep their own card at the banner (`SIEGE.md`).

## Where
`game/scenes/valley/siege_watch.gd` (`SiegeWatch`), words `watch.*` in `data/combat/walked_siege.json`. Saved in the slot's part of `valley_siege` (TRVL), whole
numbers with the head `w_`; an older save has none of them and plays on.

Tests: `test_siege_asked` (the book, with planted faults), `test_siege_asked_live` (from New Journey, by the key and the mouse).

## For the eye
The serjeant is the right one of the two spearmen at the town's edge, looking toward the camp. Nobody has looked at a picture of it: does one see whom to speak to?
