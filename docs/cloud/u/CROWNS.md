# Cloud U: three crowns of the living world

Branch `claude/cloud-u-crowns`, for `docs/cloud/u/WAR.md` ("Losing by play alone is not reachable from New Journey").
Headless Linux, Godot 4.8-beta5, llvmpipe / NOT GPU-verified: nothing here judges the look.

## What the player sees

New Journey, "Rule a Realm": under the ways to begin, a line ("Counting the realms of this world, their men and their
coin...") and then up to three cards. Seed 11, The Old Empire:

| Card (node) | Words |
| --- | --- |
| A Great Crown (`Crown_great`, chosen at first) | The Empire of Caeliabrook, under Yvain of Keliford. 30 towns, 8,437 people, 25,612 coin in the treasury. Your strongest neighbour, the Kingdom of Corobrook, can call out 40 men to your 184. The wars here are yours to begin, and yours to pay for. |
| A Middling Crown (`Crown_middling`) | The Kingdom of Ithendor, under Corwin of Ashiwyn. 3 towns, 1,018 people, 2,725 coin in the treasury. Your neighbour the Empire of Caeliabrook can call out 184 men to your 40. If war comes, be ready to pay or give up land. |
| A Beset Crown (`Crown_beset`) | The Kingdom of Corobrook, under Maud of Draorgard. 2 towns, 402 people, 1,073 coin in the treasury. Your neighbour the Empire of Caeliabrook can call out 184 men to your 40. If war comes, be ready to pay or give up land. |

- "Begin Journey" and the page "Where you begin" both start as that ruler, in that realm's capital: the walked town is
  the capital. The journey keeps `journey.experience.crown` (`great`, `middling`, `beset`), unless another life was
  chosen on the origin page.
- A world without one of the crowns shows the others and says why the third is missing. A world where no ruler sits in a
  capital says so and begins as before (the largest town's highest-born).
- Another seed, realm preset or rule takes the cards away at once; the new world's come 0.3 s after the last change.

## How the crowns are picked (`game/core/crown_picker.gd`, `CrownPicker.pick(ch)`)

Read only (`get_realms`, `get_settlements`, `get_notables`, `players`, `war_targets`, `get_realm_policy`); no draws; ties
go to the lower id. A realm can be offered when its ruler is alive, 16 or older, at home in the capital, not another
player, and the capital has 45 people or more.

- **Great:** the ruler of the largest town, whom Rule a Realm took over before. **Changed:** where that town has only a
  noble or an heir at home (The Old Empire seed 1), the old pick was that noble. A crown needs a ruler, so there it is
  now the ruler with the most men.
- **Beset:** the realm whose strongest neighbour outweighs it most. Weighed as the men the neighbour can raise **and
  pay** (or has out) against **every hand** the realm can call out; at least 1.5.
- **Middling:** the median by men, then people, of the rest that border another realm; two towns or more if one has them.

The men are `Chronicle.war_targets`' own numbers, asked of every realm's ruler, so the card and the war table agree.

## The crowns of five seeds (The Old Empire, 5 years of history)

| Seed | Crown | Realm | Towns | People | Its men | Treasury | Strongest neighbour | Its men | At war with |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | great | Empire of Zanilstead | 34 | 18872 | 449 | 53419 | Kingdom of Bramoias | 40 | - |
| 1 | middling | Kingdom of Variaven | 4 | 1076 | 40 | 2835 | Empire of Zanilstead | 449 | - |
| 1 | beset | Kingdom of Bramoias | 2 | 1386 | 40 | 3750 | Empire of Zanilstead | 449 | - |
| 2 | great | Empire of Caeliias | 29 | 9087 | 197 | 28118 | Kingdom of Galaholt | 40 | Principality of Quenaias |
| 2 | middling | Kingdom of Keleric | 4 | 807 | 40 | 2136 | Empire of Caeliias | 197 | - |
| 2 | beset | Kingdom of Galaholt | 1 | 351 | 40 | 1063 | Empire of Caeliias | 197 | - |
| 3 | great | Empire of Evaemere | 34 | 15867 | 376 | 44352 | Kingdom of Norawyn | 61 | - |
| 3 | beset | Kingdom of Norawyn | 3 | 2552 | 61 | 6526 | Empire of Evaemere | 376 | - |
| 3 | middling | none: too few rulers at home in their capital | | | | | | | |
| 5 | great | Empire of Loristead | 28 | 11858 | 258 | 44685 | Kingdom of Galenwick | 40 | - |
| 5 | middling | Kingdom of Ularmere | 3 | 715 | 40 | 1991 | Empire of Loristead | 258 | - |
| 5 | beset | Kingdom of Galenwick | 2 | 723 | 40 | 2081 | Empire of Loristead | 258 | - |
| 11 | great | Empire of Caeliabrook | 30 | 8437 | 184 | 25612 | Kingdom of Corobrook | 40 | - |
| 11 | middling | Kingdom of Ithendor | 3 | 1018 | 40 | 2725 | Empire of Caeliabrook | 184 | - |
| 11 | beset | Kingdom of Corobrook | 2 | 402 | 40 | 1073 | Empire of Caeliabrook | 184 | - |

**For the balance:**

- In The Old Empire there is no true middle. One empire stands among realms that all call out the Chronicle's floor of
  40 men, so the middling crown is outweighed as heavily as the beset one. Shattered Provinces and Daggerfall Classic
  have real middling realms (75-225 and 100-170 men).
- The stronger neighbour seldom comes. A probe joined as each ruler and let the Chronicle run 730 days with no orders
  given: a new war reached the beset realm in 1 of 5 seeds in The Old Empire (day 120) and 2 of 5 in Shattered Provinces.
  So the card says "If war comes", not "Expect war". A beset ruler can always declare the war themselves (seed 11).

## Files

- `game/core/crown_picker.gd` (new), `data/config/experiences.json` (the pitch), `game/ui/strings/en_ui.json`
  (`new_game.reign.*`).
- `game/scenes/menu/main_menu.gd` (a PC UI file; for the merge):
  - new functions: `_world_is_another`, `_grow_world_if_needed`, `_ruling`, `_crowns_known`, `_crowns_world`, `crowns`,
    `chosen_crown`, `choose_crown`, `_crown_words`, `_begin_in`, `_start_roster`, `_build_crown_row`, `_fill_crown_row`,
    `_crowns_may_have_changed`, `_count_crowns`;
  - changed: `prepare_spawn_picker`, `_apply_experience`, `launch_new_world`, `open_start_places` (a ruler begins in the
    capital only), `_build_origin_page` (one line), `_build_experience_row` and `_update_preset_forecast_label` (one call
    each).
  - **A fault mended on the way:** a world grown on the origin page was kept when the seed or preset changed afterwards
    (only the rules were compared), so the journey began in the old seed's world. Seed and preset now count too.
- `game/tests/qa/qa_play_common.gd`: `boot(experience, seed, crown := "")` clicks the crown's card.
- `game/tests/war/test_three_crowns.gd` (new, in `tools/ci/run_godot_headless_ci.ps1`).

## Proof

`bash tools/ci/run_godot_headless_ci.sh --only test_three_crowns`: 49 checks in three parts.

- PICK, seeds 1, 2, 3, 5, 11: each row is the Chronicle's own realm, ruler, capital, towns, people and coin; three
  distinct, or a named reason; the beset realm's neighbour, read again from the Chronicle, is 1.5 times or more; the
  same world grown twice gives the same rows; the state hash is unchanged by the reading.
- MENU: the status line, then the cards; the same world and cards 60 frames later; every word shows at 1600x900 and
  1440x900 and text sizes 0.75, 1 and 1.5; the d-pad reaches every control and A chooses with focus kept; the origin page
  follows; Serve a Household goes back to the first place; a new seed counts again.
- JOURNEY, seed 11, one per crown by button clicks: the player's person is that ruler, `active_settlement_id` that
  capital, `journey.experience.crown` the id, and `DirectiveDesk.options` offers open wars, the strongest neighbour among
  them.

Planted faults (by hand, reverted): the picker returns the great realm for all three -> PICK fails on all five seeds;
Quick Begin forgets the choice -> JOURNEY fails for the middling and the beset crown. The judge is also shown two forged
answers on every run.

Also green: test_journey_experiences, test_takeover_anyone, test_your_place, test_journey_continuity, test_ui_safe_zone,
test_pad_creator, test_config_menu_offer, test_b5_second_theme_journey; l10n_lint --strict 0/0, key_usage 0,
theme_lint 0 T01. `test_pad_reach_all_screens` fails one check (World Codex, three filter pills) with and without this
branch.

## Photograph (PC, GPU)

1. New Journey, seed 11, The Old Empire, click "Rule a Realm": at once, the line under the ways to begin (it stands for
   less than a second); then scroll down to the three cards.
2. Click "A Beset Crown": the seal moves to it. The same with Settings > Accessibility text size at its largest, and at 21:9.
3. "Choose Where You Begin": the page names the Kingdom of Corobrook and Maud of Draorgard.
4. Back, "Begin Journey": the arrival card ("Your Place"), then the map table's Realm decrees: "Declare war on the Empire
   of Caeliabrook", 40 men against 183.
5. Seed 3: two cards and the line that says why there is no middling crown.

## Limits

- The walked town is Belorgard's layout under every crown (as before); the cards do not name the capital, because the
  player meets it as Belorgard.
- A small capital (201 people in seed 11's beset realm) is walked with the valley's own townsfolk. 45 people is the
  picker's floor, from ValleyMap's fallback; smaller ones were not walked.
- A war fought from a middling or beset crown to its end (lost, tribute paid or a town ceded) is not played here: that is
  the war lane's journey, with `boot("ruler", 11, "beset")`.
- Other presets were surveyed (six seeds each), but only The Old Empire is in the test.
