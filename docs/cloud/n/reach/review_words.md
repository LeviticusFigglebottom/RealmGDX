# Lane N review, part "words": the gossip, where a thief stands, the verdict, the plots page

Branch `claude/cloud-n-rv-words` (from `origin/claude/cloud-z-all` 8ad22a4b). The play review of 2026-12-22 03:00 ET
(`docs/cloud/INBOX_Z.md` on `claude/cloud-hub`), items 17, 18, 28 and 25.
Tests: `game/scenes/valley/n/tests/test_n_rv_words_e2e.gd` (CI `test_n_rv_words_e2e`, ~5 min) for 17, 18, 28 and
`game/scenes/valley/n/tests/test_n_rv_plots_e2e.gd` (CI `test_n_rv_plots_e2e`, ~4 min) for 25. Both start from New
Journey in the real wizard and use the player's input only (E and the move key through `Input.parse_input_event`, the
talk panel's and the cards' buttons through their `pressed` signal; LifeJourney's stepping only where the keys stuck,
logged as "STEP"). The tests only read state.

None of the four was cured on this tree before (each reproduced red, below).

## 17. "Tell me about someone": the gossip comes

What was wrong: the topic answered with the intro ("I don't gossip. But since you asked...") and a menu of the people
the speaker holds a relationship edge to. A resident with none (the baker, the night watch: the generated residents)
had an empty menu, so only Court (lane N's row) and Farewell were left, and no gossip ever came.

Now (`game/dialogue/dialogue_service.gd`, `_choose` "people" branch; new `_people_known`; `_people_menu` and
`_topic_person` widened):
- the intro is followed at once by one line about a real person: the first of `_people_known` (the speaker's edges,
  strongest and best known first; when fewer than 3, the town's others, the most talked-about nature first, i.e. the
  strongest trait, a seeded tie-break). With no edge to that person the line is the town's talk of their nature
  (`people.trait_gossip`: "Everyone knows Odile is an odd one."), not "Can't say I know them well";
- the menu names up to 5 others to ask about, then "Ask about something else." (`topic:menu`, back to the topics, no
  new words) and Farewell. Bounded: 2 lines, at most 7 rows (+ Court).
- asking about someone with no edge also uses the trait gossip; with an edge, as before (bond, likes, dislikes).

## 18. A theft says where the player stands

What was wrong: the toast after a theft was "<Name> saw you." only when a bystander saw; otherwise only the keeper's
own shout, with no word of the rule. The rule (CrimeWitness): the keeper, as the victim, is not a witness (the card
says "while he looks away"), but he knows the face across the stall and the watch acts on his word once it reaches a
guard through the town's talk (`ValleyLaw.charge_known`); a bystander's cry reaches a guard within `HUE_M` 40 m at
once. So two thefts under the keeper's nose with nobody else about brought no watch, and nothing said why.

Now (`valley_deeds_presenter.gd`, new `where_you_stand`, called from `_done`): after a crime the toast says, from the
deed's own record:
- "Nobody else saw you, but Maelis knows your face. Word will reach the watch through the town's talk." (no bystander;
  the victim holds the deed in memory), or "Nobody saw you. Nobody can name you to the watch.";
- "Wendel saw you. The cry reaches Warden Lyra Fenwick of the watch, who will come for you." (a guard took the hue and
  cry), or "... No guard was near enough to hear the cry; word will reach the watch through the town's talk.";
- "Wendel saw someone, but under the hood nobody knows your face." (disguised, not seen through).
And the court hears the keeper's word: `ValleyLawLife.open_court` calls `ValleyLaw.charge_known` first (before, a
theft only the keeper knew was "The clerk finds no charge against you" at the assize until the watch had acted).

## 28. The verdict on the court's card; stale shouts

What was wrong: pleading closed the card; the verdict went to the feedback line, where the crowd's queued shouts
("Maelis: Thief! Stop, thief!", "Wendel: Guards! GUARDS!") replaced it within a second or two (a crime bark is due
0.4-1.6 s after the deed and waits up to its 12-14 s ttl while the speaker is busy, and every one was toasted
wherever the player stood).

Now:
- `valley_law_life.gd` `_on_choice` "court" and new `open_verdict`: after the plea (and after paying what is posted)
  the court's card stays up with the verdict in its notice ("The verdict: You confess to theft before Ser Aldric of
  Belorgard. Verdict: guilty, a fine and two hours in the stocks. You pay 22 coppers."), the bounty and purse in its
  facts, and one button: "Leave the court" (or "Go with the guard" when sentenced). The toast is still said too.
- `valley_deeds_presenter.gd` `tick` and new `crime_shout_heard`: a crime shout reaches the toast only when its
  speaker stands within the barks' hearing (`BarkDirector.hearing`, 14 m) of the player and no law card (court,
  verdict, cell) is open. A shout at the stall stays at the stall.

## 25. The plots page in pages; one claimant

What was wrong: the map-table's plots page listed every act at once (start/join, four "Back X for the seat", four
"Win over X", four gifts, strike, rising, leave, expose, back: 17-18 rows), and the four "Back X" rows stayed after a
claimant had agreed.

Now (`valley_activity_stations.gd`, the plot branch of `_refresh_modal`, the page buttons in `_on_card_choice`, new
member `_plot_page` (presentation, not saved), const `PLOTS_PAGE`):
- three pages: **the claimant** (start / join, "Back X for the seat"), **the court** (win over, gifts), **the blow**
  (strike, rising, leave, expose); the page opens on the claimant; buttons to the other non-empty pages and "Back to
  the map-table". Each page at most 9 rows.
- once the plot has a claimant (`PlotDesk.state().claimant`), no "Back X" is offered; the claimant's page says
  "Katla of X stands for the seat" (disabled row, hint "has agreed. The plot needs no other claimant.").
- words: `game/ui/strings/en_ui.json` `plot.page.claimant|court|blow[.hint]`, `plot.page.claimant_stands[.hint]`.
`PlotDesk.options` (lane R/W) is unchanged.

## Shared-file edits (function-scoped)

| file (owner) | functions |
|---|---|
| `game/dialogue/dialogue_service.gd` (dialogue) | `_choose` ("people" branch), `_people_known` (new), `_people_menu`, `_topic_person` |
| `game/scenes/valley/valley_deeds_presenter.gd` (X crime / WS5) | `_done`, `where_you_stand` (new) + `last_stand`, `tick` (the bark pop), `crime_shout_heard` (new) + `shouts_dropped`, `planted_hear_all` (tests) |
| `game/scenes/valley/valley_law_life.gd` (X law) | `open_court` (one line: `charge_known`), `_on_choice` ("court", "verdict"), `open_verdict` (new) |
| `game/scenes/valley/valley_activity_stations.gd` (W ruler) | `_refresh_modal` (plot branch), `_on_card_choice` (page ids), const `PLOTS_PAGE`, var `_plot_page` |
| `game/ui/strings/en_ui.json` (PC UI) | 8 `plot.page.*` keys |
| `game/tests/life/test_fix_crime.gd`, `test_life_law.gd` (X tests) | one line each after the plea: press "leave" (the verdict card now stays up until put away; written reason) |
| `tools/ci/run_godot_headless_ci.ps1` | two rows at the list tail |

No saved field added (`_plot_page`, `last_stand`, `shouts_dropped` are presentation).

## Tests, before and after

Commands (Linux, `GODOT=/home/user/.cache/realmgdx-cloud/godot/godot`, isolated `XDG_DATA_HOME`):
`$GODOT --headless --path game --script res://scenes/valley/n/tests/test_n_rv_words_e2e.gd` and
`... res://scenes/valley/n/tests/test_n_rv_plots_e2e.gd`.

| run | result |
|---|---|
| `test_n_rv_words_e2e`, fixed tree (d23abbaba code) | **22 passed, 0 failed**, 0 SCRIPT ERROR |
| `test_n_rv_words_e2e`, game code of 8ad22a4b (tests as now) | **9 passed, 11 failed**: GOSSIP 2 (1 line, menu `["farewell"]`), THEFT 6 (nothing said), ASSIZE 3 (no notice; "Maelis: Guards! GUARDS!" took the toast after the verdict; the shout heard at 48 m) |
| `test_n_rv_plots_e2e`, fixed tree | **8 passed, 0 failed** (pages claimant 7 / court 9 / blow 7; 14 acts, none lost; Fulk of Belomar agreed: 0 "Back" rows, 1 "stands for the seat") |
| `test_n_rv_plots_e2e`, game code of 8ad22a4b | **4 passed, 4 failed** (one page of 17 choices; 4 "Back" rows after Fulk agreed) |
| `test_n_rv_words_e2e`, `N_PLANT=hear` (planted fault: every shout heard anywhere) | **17 passed, 2 failed**: ASSIZE "heard at the stall and not at the court" fails as it must; THEFT "theft 2 is a deed" also failed (a test flake, below) |

Planted faults (each check fails on one): the red run above is the planted fault for every GOSSIP, THEFT, ASSIZE
(notice, stale shout) and PAGES/BACKED check (the unfixed functions); `N_PLANT=hear` (`planted_hear_all` on the
presenter) makes ASSIZE "a shout from the stall is ... not at the court" fail on the fixed tree.
The theft runs met both cases of the rule: theft 1 with Wendel looking on (hue and cry to Warden Lyra Fenwick),
theft 2 after looking about, nobody but the keeper (Maelis knows the face).

Not run here (time): `test_fix_crime`, `test_life_law` (edited by one line each; expected unchanged otherwise),
`test_w_fix_ruler_live` R3/R5 (reads `plots_back` and the plot rows: the ruler's page has no claimant rows; the new
page buttons appear only for non-empty pages), `test_coverage`/`test_ws3_talk` (dialogue). Lints run: input_lint
--strict-raw clean, theme_lint at baseline, save_audit --check OK.

## What the PC should photograph

1. Gossip: New Journey (any), the first evening, walk up to Watchman Jory Wick (or any generated resident: the baker)
   in the square, E, "Tell me about someone." The panel shows the intro and then "Everyone knows <Name> is ..."; the
   menu: up to five names, "Ask about something else.", (Court), Farewell.
2. Theft: the next morning after 08:00, Maelis Coin's stall in the market square: E, "Lift something while Maelis looks
   away" once with Wendel near (toast "Wendel saw you. The cry reaches Warden Lyra Fenwick of the watch, ..."), and
   once with nobody about ("Nobody else saw you, but Maelis knows your face. ...").
3. Assize: walk at once to the assize waystone (Ser Aldric's court), E, "Plead guilty": the card stays up with
   "The verdict" notice and the fine; the feedback line shows the verdict, not "Maelis: Thief!".
4. Plots: New Journey as a noble ("Adopt Notable: ... (Noble)" in the wizard's backgrounds), the map table ("Study the
   map table"), "Plots against the ruler": the claimant's page; "Start a plot", "Back X for the seat" until one agrees:
   the page then reads "X stands for the seat"; the court's page and the blow's page by their buttons.

## Known faults and next steps

- **Test flake, THEFT theft 2** (seen once in 4 runs, the planted run): while the player "looks about" for up to 60 s
  before the second theft, Maelis left her stall; the E then opened her talk, not the stall card, so no deed. Next:
  when the stall prompt is gone after looking about, find a manned stall again (`_manned_stall`) and retry once.
  Done when: `test_n_rv_words_e2e` passes 3 runs in a row.
- **The map table's prompt** (seen while writing the plots test, not in my items): at the war-council table's legacy
  station position the HUD says "Look over the stall" (a shut market stall's prompt); the table is reached through
  its grounded prop ("Study the map table", `ValleyEconomyBinding` rehost). Not a fault if the legacy kiosk is meant to
  be hidden; worth a look by lane W. Done when: the PC photographs the map table with its own prompt.
- **Not re-run**: `test_fix_crime`, `test_life_law` (one line each), `test_w_fix_ruler_live`, dialogue `test_coverage`,
  `test_ws3_talk`. Done when: each is green on this branch (or on the lead's merge), via
  `bash tools/ci/run_godot_headless_ci.sh --only <name>`.
- **28, the watch's own response time** (item 18's "no watch in 55 s"): now *said* (who will come, or that word goes
  through the town's talk), not changed: a hue and cry still waits for the guard's next hourly decision.
