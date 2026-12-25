# Sickness (cloud WE, ledger A59)

"Personal disease in stages, seen on the body and in barks; cures" and "one source with the history".
Code: `game/scenes/valley/we/valley_sickness.gd`; numbers `data/world/sickness.json`; words
`data/themes/fantasy/realm/sickness_words.json` and `town.plague.*`, `town.bark.plague.*`, `town.price.plague`,
`town.notice.plague.*` in both themes' `dialogue/town.json`.

## What a player meets

- **The history's plague is walked among.** Once an hour the valley asks the Chronicle (`get_settlements`, row `plague`).
  While it lies on the active town's province, two or three of Belorgard's people are sick on any day, four days each, then
  others, in turn (pure function of seed, town and day). It ends with the Chronicle's; who dies of it is the Chronicle's.
  Never sick: the healer, the watch, children, Ser Aldric and one stall keeper (so the market always has somebody).
- **He is told** when it comes and when it goes (notice, toast, notice board), and the town speaks of it: `plague` is a
  TownPressure reason with its own barks, talk and price talk.
- **What it costs is seen.** Two keepers shut at noon under a cloth, a shut stall says who is gone and why; children are
  kept in; square, benches and Flagon thin. Every town's businesses already read `plague` as a crisis (hours, prices);
  Belorgard's do now too. In the country's settlements the sick, the idle and the children keep in; the sick show at noon.
- **The sick look it:** stooped, slower (0.72), pale (skin only), a cough into the fist every few seconds, a cough in what
  they say. They sit by their door at noon and lie in bed for the rest; a keeper trades till one; smith, innkeeper stay on.
- **He can catch it** by lane N's own rule (needs full, near a sick one), the healer's draught cures it, dearer while it
  lasts. With needs off he sees everything and catches nothing.
- **A sick hero is seen as one:** stooped, pale, coughing, from the moment his signs show (not while it incubates; in first
  person his own view stays still). People he comes near step back and, now and then, say so ("Stay back!" and ten more;
  children have their own; about one in three is kind and says which way the healer is). Cured, nobody does.
- **The winter fever** comes of the real sky and his real clothes: hours wet or snowed on and cold through thin clothes, he
  is told he is chilled after an hour, and only after four hours can it turn to a fever (which then takes eight hours to
  show). Warm clothes keep it off at the same sky; dry and warm it leaves twice as fast. A night or hours on a bench never
  count as time in the wet.

## Hooks in others' files

Lane N: `needs_outbreak.gd` (`going_round`: the plague's sick beside the fever's own; the small fever waits until the plague
is over), `valley_needs.gd` one line in `drain_to_now` (`ValleySickness.chill_env`), `needs_sim.gd` one static function at
the end (`chill_level`). `full_needs_disease.gd`: `_chill`, used only when `env.chill` is given; without it the old rule holds.

## Tests

`test_we_sickness_unit` and `test_we_sickness_journey` (a real plague: seed and rule named there), SS11 in
`test_we_settlement_sky`, `plague` rows in `test_town_acts` and `test_town_talk`.

## Not proved

- The look on a screen: pose, cough and pallor are checked as numbers only; no render was made.
- Co-op: another player's screen is not sent how sick this hero looks.
- A journey by road in foul weather is one leap of the clock and counts as shelter for the chill.
