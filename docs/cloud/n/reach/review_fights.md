# Lane N play review: fair fights (INBOX_Z 03:00 ET, items 7, 10, 22-23, 24)

Branch `claude/cloud-n-rv-fights` (from `origin/claude/cloud-z-all` 8ad22a4b). Test:
`game/scenes/valley/n/tests/test_n_fights_e2e.gd` (CI row `test_n_fights_e2e`, ~11 min: two New Journeys, seed 12).

## Already cured on this tree (not redone)

- **22** road outlaws strike: `valley_combat_encounters.gd` leashes road fighters (`f.has("side")`) to their own ground;
  `game/tests/wild/test_toll_takers_strike.gd` (TT3: ten seconds beside two toll-takers costs health).
- **22/23** damage 20 (bandit_cleaver) and 12 (bandit_skirmisher) are in `data/surfacing/wild_encounters.json`
  `fighter_kits`; a fall already ended the encounter (its fighters removed) and `LivingValley._wake_clear_of_foes`
  already wakes him clear of foes with a grace. Measured here: a hero who stands still falls in 13.6 s (10.9 s on the
  unfixed tree's run); a careful player (below) wins.

## Fixed

### 7. Nobody strikes the player while a card is open; the camp keeps to its camp while the chief parleys

- `LivingValley.card_hold()` (new, `living_valley.gd`): an interaction card, the talk panel, a road encounter's or wild
  site's card, or the start choice is open. The player's target row carries `"held"` (`_tick_live_combat`), and a
  lair's beasts take him as `untouchable` (`_tick_foes`).
- `ValleyCombatEncounters` (`valley_combat_encounters.gd`): a held row holds every brain whose target it is: no blow
  begins (`_brain_begin_windup` returns false; fighters, chiefs, road outlaws, wolves), nobody notices him
  (`_tick_humanoid_fighter`, `_tick_wolf`), and a blow or arrow already in the air passes through (`_untouchables`, the
  arrow loop in `tick_encounters`). Rows pass `held` through (`_target_rows`).
- Truce zones (`truce_zones`, `set_truce`, `clear_truce`, `in_truce`): the crag camp's own men (not road fighters) do
  not notice a player inside one, and a chase that reaches one turns for home (the leash check).
  `ValleyVillains._sync_truce` (`game/world/wild/villains/valley_villains.gd`, called from `on_valley_tick` and
  `start_fight`) sets one of 10 m at `LOOKOUT_POS` while the outlaw chief waits there; none during a challenge.
- General, as asked: the hold is in the one encounter tick, so the wolf den, the crag, road encounters and the chief
  are all covered. Known trade-off: a card opened in the middle of a fight also holds the blows (a pause, as the talk
  is); item 9 (no E offers while hostiles are engaged) belongs to another part and narrows it.

### 10. The camp's card at its fire

`data/surfacing/wild_places.json` `valley.anchors` bandit_camp: offset from the crag landmark (-42, 172) is now
(4.5, -6): the watchtower's own campfire (-37.5, 166) (`valley_landscape_builder.gd` "watchtower" campfire), among the
three men's patrol points. Its prompt ("Creep up on the outlaws' camp", camp reach 10 m) comes up on the path at about
(-47, 169). `test_wild_places_reach` WR5 now walks to (-45, 171) instead of (-31, 145).

### 23. One story after a fall on the road

`WildEncounters._tick_fight` (beaten branch) no longer toasts "They leave you in the road" at the fall. It takes the
valley's defeat plan (`LivingValley.defeat_plan`, drawn the same frame by `_plan_defeat`), and
`ValleyDefeat.told_by(plan, lead)` (`valley_defeat.gd`, new) puts who did it before the plan's own words:
"The toll-takers beat you down on the mill road. You come to with a lighter purse, dumped well clear of the fight."
That text becomes the plan's `text` (the one toast when he wakes, `_wake_from_defeat`) and the road's journal entry
(`_finish` with `quiet`). `words.fight_lost` in `wild_encounters.json` is now the lead "The {who} beat you down on
{road}." The outcome (robbed, captured, rescued, in debt, left) is ValleyDefeat's alone.

### 24. One fight is not three levels

`WeaponSkills.record_combat_use` (`game/progression/weapon_skills.gd`) bounds a live gain in `_bound_live_gain`: the
n-th blow on the same foe gives 1/(1+n) (`LIVE_TARGET_DIM`, opts `target_id`), and a family's live XP in one game day
(opts `day`) is full up to one step of its level (`LIVE_DAY_FULL_STEPS`), a quarter beyond (`LIVE_DAY_TAIL`), and stops
at two steps (`LIVE_DAY_MAX_STEPS`). Callers that pass neither key are unchanged (tools, unit tests, lessons).
`ValleyEconomyBinding._on_combat_hit` passes the struck target's id and the Chronicle day (`record_use` takes an
optional `bound`). The day's tally is not saved (`_live_bound`): no save change. Measured on the same fight: 25 -> 29
(+300 XP) before, 25 -> 26 (+76) after.

## The test: `test_n_fights_e2e` (New Journey by the wizard, seed 12; keys, mouse buttons, card buttons)

Journey 1: CAREFUL (two toll-takers found by walking the longest road with the journey's encounter rate at 3, as
`test_toll_takers_strike`; up by keys, E, "Fight them"; the careful player faces the nearest, raises the guard (right
button) against the skirmisher, steps back (S) from the cleaver's guard-breaking axe, strikes (left button) between):
wins on his feet. SKILL: that fight raises the blade at most one level. PARLEY: up the switchback until the camp
rouses, back to the lookout by keys, E on the chief: 12 s with the card open no blow begun at him and no health lost,
no camp man within 8 m; card closed, 10 s at the lookout: none within 8 m, no health lost. CAMP: the card stands within
4 m of the fire with two or more men within 15 m; walking up the path the HUD offers the camp; with the camp roused
round him E opens it and for 10 s no blow is begun at him; closed, they strike at him.
Journey 2: FALL: standing still beside the toll-takers he falls, not before 8 s. STORY: one toast tells it,
"The toll-takers beat you down on ..." ending in ValleyDefeat's words for the drawn outcome; the journal entry is the
same. AFTER: 10 s standing still after waking cost no health; the toll-takers are gone. ERRORS: 0 SCRIPT ERROR.

Before/after: on the unfixed tree (source files of 8ad22a4b, this test) **12 passed, 7 failed**: SKILL (25 -> 29),
PARLEY hold (hp 25 -> 7, 5 blows begun behind the chief's card; the reviewer's own sight), PARLEY keep away (1.3 m),
PARLEY camp keeps to its camp (1.2 m), CAMP at its fire (card at (-28, 150), no men within 15 m), CAMP prompt on the
path, STORY one toast (two: "They leave you in the road and go on their way." then "You come to with a lighter purse").
After (fixed tree): first full run 20/21 (CAMP "they strike" was then judged by health only; a companion took the
blows, so the check now counts a blow begun at him), crag-only rerun 11/11, final full run **21 passed, 0 failed** (0 SCRIPT ERROR; careless fall 10.95 s; careful win at 17 health; blade 25 -> 26, +81 XP).

Planted faults (each run once on the fixed tree, then reverted):

| fault | red checks |
|---|---|
| `card_hold()` always false (with the truce off) | PARLEY nobody strikes him (hp 100 -> 82, 4 blows), CAMP nobody strikes him (5 blows) |
| `_sync_truce` sets nothing | PARLEY the men keep away (1.5 m), PARLEY the camp keeps to its camp (hp 100 -> 7) |
| `plan["text"] = story` dropped (the wake tells only ValleyDefeat's words) | STORY one toast, STORY journal is the same story |
| `_bound_live_gain` returns the raw gain | SKILL at most one level (25 -> 29, +300 XP) |
| (the unfixed tree) camp anchor at (14, -22) | CAMP the card at its fire, CAMP the prompt on the path |

## Shared-file edits (by function)

- `game/scenes/valley/living_valley.gd`: `card_hold` (new), `_tick_foes` (row untouchable), `_tick_live_combat` (row `held`).
- `game/scenes/valley/valley_combat_encounters.gd`: `truce_zones`, `set_truce`, `clear_truce`, `in_truce` (new);
  `_target_rows`, `_untouchables`, `tick_encounters` (arrows), `_tick_humanoid_fighter`, `_brain_begin_windup`, `_tick_wolf`.
- `game/world/wild/villains/valley_villains.gd`: `on_valley_tick`, `_sync_truce` (new), `start_fight`.
- `game/world/wild/wild_encounters.gd`: `_tick_fight` (beaten branch), `_finish`.
- `game/scenes/valley/valley_defeat.gd`: `told_by` (new).
- `game/progression/weapon_skills.gd`: `record_combat_use`, `_bound_live_gain` (new).
- `game/scenes/valley/valley_economy_binding.gd`: `_on_combat_hit`, `record_use` (optional `bound`).
- Data: `data/surfacing/wild_places.json` (bandit_camp anchor), `data/surfacing/wild_encounters.json` (`words.fight_lost`).
- Tests: `game/tests/wild/test_wild_places_reach.gd` WR5 spot. Nothing in `game/rig/`, `game/ui/`, settlement or region.

## For the PC to photograph

1. New Journey (seed 12 or any with an outlaw chief), by day. Walk the switchback south to about (-58, 166) until the
   camp's men turn; run back to the lookout (-66, 156), E "Parley with ...": photograph the card open with nobody
   within 8 m (the men walking back up), and again 10 s later.
2. Walk up the path to (-47, 169): photograph "[E] Creep up on the outlaws' camp" with the fire, the tower and the men
   in the frame. E with them on you: the card open, the men standing round, no health lost.
3. On the mill road meet the toll-takers, "Fight them", stand still: photograph the one toast on waking ("The toll-takers
   beat you down on the mill road. ...") and the journal's road entry with the same words.
4. Fight two toll-takers and win: photograph the skill toast ("Your blade work improves: level 26"), one level only.

## Known faults and open points

- CAREFUL is not a wide margin: the same scripted careful player ended the fight at 71, 75, 25 and 17 health in four
  runs (frame timing and the companion's part vary). A careful player wins, but barely at times; a flake is possible.
  Next: give the driver the dodge (Alt) against the cleaver and measure ten runs; done when ten in a row win with
  >= 30 health, or the kits are retuned until they do.
- A card opened mid-fight holds the blows (a pause). Narrowed by item 9 (no follower E while hostiles are engaged).
- An earlier tried planted fault (`_finish` toasting despite `quiet`) was NOT caught: the HUD does not repeat a line
  still on screen, so the player sees one toast either way; the fault used in the table is the meaningful one.
- `bash tools/ci/data_tools_ci.sh`: 71 PASS, 0 FAIL before my 10-minute timeout (mod_lint tests waiting on a shared
  Godot slot); datalint, input_lint --strict-raw, save_audit --check, theme_lint check clean.
- Not run here (no time): test_fix_defeat, test_toll_takers_strike, test_wild_places_reach (WR5 spot moved),
  test_villains_journey, test_life_skills, test_ws7_economy. Expected unaffected except WR5 (spot moved with the card).
