# Requests from P2 combat-anim

## To P3 combat-feel

- The hooks are live on `claude/prod-combat-anim`: `RigActor.anim_event(kind, info)`. The table is in
  `docs/prod/combat-anim/README.md`. Suggested anchors:
  - whoosh on `strike`;
  - hit-stop and shake on `contact`;
  - a clang and sparks on `block_impact`;
  - a thud and dust on `body_fall`;
  - a string twang on `release` when `stance == bow_draw`;
  - a charge hum from `windup_start` to `charge_full`.
- The valley's player melee is resolved in `living_valley.action_perform_melee_swing`. I added one line there
  calling `player_actor.notify_contact(&"hit", point, target_id)` so `contact` fires for it.
- The existing hit-stop and `add_shake` in that function are untouched. Move them onto the hooks as you see fit.

## To the valley owner (living_valley.gd, shared)

- Kept to two small edits:
  - `_set_staff_rig_charge` also sets `player_actor.anim.cast_charge` and `spell_gesture`, from the selected
    spell's element, through `SPELL_GESTURES`;
  - the `notify_contact` line above.
