# Cloud U: the realm's plot, as people

Branch `claude/cloud-u-plot`. Spec G080 ("plots are prime quest material: find, join, betray or expose them") and P13 (start a plot,
take the seat, rule next morning). Headless Linux, no GPU: nothing here judges the look. **`chronicle/` is changed** (below): the
Windows DLL has to be rebuilt.

## Reach

| | Before | Now |
| --- | --- | --- |
| Where a plot is met | a page of the map table, under "Plots against the ruler" | somebody of the plot walks up to the player |
| A newcomer (standing 1) | could do nothing: "You have heard nothing of a plot", always | hears of it, joins it, or gives it up |
| A member who does not lead | stuck: the leader never struck while a player was sworn, and the player could not | gives the word after dark, or the leader's own hour comes |
| A player who rules | was offered "Tell yourself of the plot", always refused | is warned by a person, and decides what becomes of the leader |
| What came after | a notice | somebody brings it; the board, the journal's rumours, and "What has gone wrong here, and why?" in a talk |
| A noble's own plot | the seat needs standing 3, a noble one can take over has 2.0 to 2.55 | also when half of the court has sworn |

**How often there is a plot at all** (the Chronicle's own rules, untouched). On the base this branch now stands on (a hundred years before
a journey, `history.epoch_years`), New Journey's own world made 40 times over (The Old Empire, seeds 1 to 40): the realm the journey
begins in has a plot in **4 of 40** (seeds 4, 8, 22, 23), and one of the other realms in one more. On the older base (five years) it was 6 of 40,
and one more or two within the first year; Shattered Provinces 1 of 40, the other four presets none of 24 each.

None is made up for the player. In a content realm nobody comes, and that is right: a war, hunger, high taxes and a contested
succession lower a realm's cohesion, and then there are plotters. Letting every noble of the player's realm plot, not only its
governors, was tried and changed nothing (8 realms of 144 within a year, either way): it is contentment that holds them, not office.
Whether one journey in ten is enough is the lead's to say; the lever would be cohesion, not the approach. A plot whose leader had died
or left the realm (seed 23) used to stand for ever with nobody at its head: in a player's realm another takes it up now, or it ends.

## What the player meets

1. **The offer.** On a later day than the first, by daylight, one of the plot comes up the road and finds the player: not the leader
   when there is another, one who lives in the town first. `[@interact] Hear what ... has to say`. The card: against whom; why (the
   two heaviest things the leader holds against the ruler out of the Chronicle's own memory, the leader's temper, a contested
   right, a realm that falls apart); what is asked; what may be gained; the price for somebody of this standing (gallows, a year in
   prison, or banishment and a price); how many are sworn, the odds tonight, and how many such plots come out in a month.
   - **I am with you**: in the plot. **Give me time**: the same person is back tomorrow, once. **No. But I heard nothing**: over; the
     plot goes on. **Call the watch**: the plot is out.
   - Closing the card is "give me time", then "no". Not heard for three hours: comes again another day, three times at most.
2. **Somebody to win.** The likeliest yes for the least danger stands by the notice board by day. Go there, talk: plainly, or with
   half the purse in the hand (50 to 500), at the odds on the card. A no may go straight to the ruler.
   At the map table asking anybody (persuading, a gift, a claimant) takes an hour, one try a person a day, and nobody from 23 to 6.
3. **After dark**, by the wayfarers' stone, up to three of them wait, the leader first: tonight, one more first, I am out, or the watch.
   A leader strikes on the player's word with a tenth of a chance (the bold less, the timid more), else asks for more people. (The
   night's bell applies: where curfew stands the guard may stop who walks there.)
4. **The blow** falls two hours after midnight. **Won:** one of the plot brings the news, a sum from the treasury and the new ruler's
   thanks (fame 0.3, regard 400). **Lost,** or found out on any other day while the player is sworn: the watch comes, and the
   Chronicle's sentence is carried out on the one who walks:
   - see "Sentences".
5. **Given up:** the leader hangs or is driven out by the ruler's temper; next day somebody brings the reward (50 to 200 times ten
   copper by standing, a tenth of the treasury at most) and the thanks. Those sold do not forget (regard -400).
6. **A ruler** is warned by the plotter whose heart is not in it, else by one at court who would tell anyway; by nobody when nobody
   would. Hang the leader, drive the leader out, or have them watched (told again in a week). From then on the table's page can take
   them too; before, it says nothing.

## Sentences (the lead, 2026-12-23)

Told before: the offer's card, and the hint of "start", "join", "strike" and "raise a rising" at the map table, say what a failure is for
somebody of this standing, and for the gallows that a day is left with ways out. When it comes, the watch's card, then the lock-up
(lane X's cell, guard, card and release). The guard's card has the sentence, its end, and the ways out with the Chronicle's own odds and prices:

| | Who | Ends by | Ways out |
| --- | --- | --- | --- |
| Prison, a year; half of what he owns | standing 2 to 3 | two days in the cell; a new ruler | **ransom** 150 copper a point of standing; **a friend** who thinks well of him (regard 200 or more) speaks to the ruler: 40 of a hundred, more by what the ruler thinks of the friend and the friend of him, three at most, each costs good will; **the bars** once: 40 of a hundred and 10 a point: out, he is banished and the watch keeps his pack; caught, half his purse and twelve hours |
| The gallows; half of what he owns | below 2, or the leader under a cruel ruler | the first midnight after a whole day; a new ruler | **plead** once, for everything he owns: 45 of a hundred by the ruler's kindness and regard: prison instead; **a friend** as above, 15 less; **the bars** once: 30 and 10 a point; caught, it is this midnight. If all fails: he wakes by the road as nobody (never a dead save; with "Ironman saves" and an heir, the heir) |
| Banishment; half of what he owns, 150 a point on his head | from 3; whoever breaks out | the year; a new ruler; **a pardon** bought from the guard who stops him, 500 copper a point | put out of the town; in it a guard who sees his face within 7 m acts on sight: out again and a tenth of the purse, or the pardon. A hood hides him, as from any warrant. Free again, he is of the realm and the bounty is lifted |

State: the Chronicle's (the closed plot's row: who, until when, what was tried), and lane X's sentence. F5/F9 anywhere.

## Bounds

No plot, no thread. Never in the first 18 hours. By day only. One chance a day (35 of a hundred for a stranger, up to 80 for a lord).
A plot comes to a player once; then 30 days' rest. Never over a card, in a fight, below ground, in a ringed town, in a cell, with a
herald, messenger or host waiting, on the march, or with the drum beaten; five quiet seconds first. Four people to win at most. At
most four bodies. The Chronicle is read once an hour of its clock. One draw of its own (POL_Plot, by slot, plot and day).

## QA of 2026-12-23, 12:20 UTC

1. "Thrown into the prison for a year", and he stood free on the green: every sentence, also one earned at the map table, now ends in
   the watch's card and happens (above; `test_plot_cell`).
2. The whole court asked in ten minutes: an hour each, one try a person a day. The odds are the Chronicle's as before.
3. "Plots against you" opened on the blow with no plot: the page says there is none and offers nothing else.

## Where P13 stopped, and what was changed

`start` (standing 2, so a noble or official taken over in New Journey), win the court, `strike`. It stopped at the last step for
everybody one can begin as: `standing`, 3 needed to sit oneself, 2.0 to 2.55 at hand (64 lives tried in four presets). A claimant could be seated, never
oneself. Now (`acclaimed`) the seat is also open from standing 2 when at least four are sworn and they are half or more of the
realm's officers, or nobody is left to stand up for the ruler (the strike's odds at 1). In a great empire (30 to 50 officers) that is a long campaign; in a realm of one to four towns a few days. A nobody
cannot start one at all: he must first have a name (deeds) or an office. The odds are the strike's own.

## chronicle/

`OP_P_PLOT` only, or a player's membership; no player, no change. Appended: `PlotAction hear` 10, `served` 11, `ransom` 12, `friend` 13, `escape` 14, `plead` 15, `pardon` 16, `PlotReject not_ready` 16, `not_held` 17, `tried` 18, `PlotSentence gallows` 2 and `exile` 3,
`PlotReveal ruler` 4. New rules: a member's word, `leader_dares`, `acclaimed`, a coup's thanks, an informer's enemies, a ruler's
`expose`. `OP_STRIKE` comes also with a player among the members (never when he leads). `plot_leak` was moved into a function (same
draw, same order). Reads: more of `plot_state`, `plot_people`. SIM_CONTRACT 20.12. Goldens 6/6 and 18/18 as they were.

## Files

New: `game/world/realm/plot_thread.gd` (rules, state), `plot_life.gd` (bodies, cards), `data/themes/fantasy/realm/plot_words.json`.
Changed: `plot_desk.gd`, `town_reasons.gd`; one line each in `game/scenes/valley/valley_session.gd` (register) and `valley_life.gd`
(provider), `valley_activity_stations.gd` (`_exec_plot`, `_living_valley`, the ruler's page in the card), `war_messenger.gd` (`afoot`, `_next`), `game/core/shipped_cache.gd` (the words file is no part of the caches' key), `game/ui/strings/en_ui.json` (`plot.*`).
Bodies walk in by `WarMessenger`'s way and are drawn by `RoadLifeView`. One messenger at a time, both ways round
(`WarMessenger.afoot`, `ValleyMatters.runner_out`, `PlotLife.afoot`).

State: GameSession subsystem `plot_thread` (PLYR), `docs/SAVES.md`.

## Tests and faults

RESULTS

## Not done

- The strike is not seen: it falls in the realm's capital, mostly another town, and is told.
- A plot that breaks a land away (`revolt`) is told in one line; the player is not asked for it.
- Another player's plot in the same realm (co-op) shares the Chronicle's rules but nobody speaks for it.
- The town's own people do not know the plotters: a member who lives in the walked town comes as a body of their own, not as the
  resident of that name.
- The banished are stopped in the walked town only; other towns of the realm do not know them.
- A fellow plotter speaks only if he thinks well of the prisoner (those he won do, a little: 100 each).

## Missing bodies

- The one who comes, the people to win and the plotters by the stone are road people in the clothes of their role; no cloak, no hood.
- No gallows are set up, no guard walks in with the sentence: a card.
- The ruler's purse is brought by nobody in livery.

## To photograph on the PC

1. The plotter walking up from the road, then face to face, with the prompt.
2. The offer's card at 1080p: six facts and four answers must fit without scrolling over the answers.
3. The one to be won by the notice board, beside the board's own readers.
4. The plotters by the wayfarers' stone at 22:00 without a light: can they be seen at all?
5. The watch's card, and waking by the road.
6. A ruler being warned in the square.
