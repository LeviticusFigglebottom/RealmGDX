# Lane N repair: the healer sees to the hurt; one pick for the needs' places (QA audit 1 round 2)

Branch `claude/cloud-n-fix-healer`, based on `claude/cloud-z-all` `7e1c3003`. Test: `test_n_healer_e2e`
(`game/scenes/valley/n/tests/test_n_healer_e2e.gd`), New Journey with "Needs: full" through the wizard, then the move
key held toward Matron Edyth's door, E through `Input.parse_input_event`, the card's button clicked.

## What the players met

| QA / this test saw | Cause | Now |
| --- | --- | --- |
| "You look hale enough to me" at hp 25 of 100, no buttons (QA round 2 #4) | the healer's card offered only remedies for a shown disease | when the body is hurt she says so and offers "Have your wounds cleaned and dressed": a copper for every 5 hp missing (at least 3), half an hour on the clock (`ValleyLand.pass_time`, the valley's one way to pass time), the body whole again (vitals and the purse's record). Whole again: nothing offered, nothing paid |
| HUD "[E] Talk to Pip Marsh" while E opened the healer's card (this test's first run, at her door) | `ValleyNeeds` read the interact key in its own `_unhandled_input` and wrote the HUD prompt itself, with its own chooser (`InteractPick.choose`) beside the valley's pick (`_interact_pick.pick`, which keeps its choice): the two could disagree | the well, the river, the hatch and the healer are candidates of the valley's one pick (`LivingValley.interact_candidates`, kind `needs`), the way lane N's land places are: the valley writes the words (`interact_prompt`) and takes the key (`use_interact_target`) from the same choice. `ValleyNeeds` no longer reads the key nor writes the prompt |

The dressing exists with `player.needs = full` only (the healer is part of that rule). With needs off or wet_cold, a
night in a bed mends the body (`claude/cloud-n-fix-time`).

## Shared files edited (function-scoped)

- `game/scenes/valley/living_valley.gd`: `interact_candidates` (one line, the needs' candidates), `interact_prompt`
  and `use_interact_target` (a `"needs"` case each).
- `tools/ci/run_godot_headless_ci.ps1`: the test's row.
- Lane N: `game/scenes/valley/n/valley_needs.gd` (`interact_candidates`, `interact_target`, `prompt_of`, `interact`,
  `_use`, `dressing_price`, `dress_wounds`, the healer's card; the old `_unhandled_input` removed; `_sync_prompt` only
  keeps `last_prompt`).

No save change (the purse and the body's hp save themselves). No `chronicle/` change.

## Test results

`test_n_healer_e2e` 5/5 here (HE01 prompt "[E] Matron Edyth, the healer", card ["dress", "leave"], price 15 at
hp 25; HE02 purse -15, clock +30, hp 100/100). On `cloud-z-all` `7e1c3003` with the test copied in: 3 of 5 fail (card
["leave"] only, hp stays 25). HE_PLANT: the price follows the wound (a scratch costs the floor 3, a whole body
nothing), so a flat price would be caught.

## What the PC should look at

Edyth's door (about (-22.5, 11.5)) by day with Needs: full, after a fight: the prompt names her; E: her card says
"Sit down before you fall down..." with the dressing and its price.
