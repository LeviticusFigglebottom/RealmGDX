# Hidden shortcut lint

Checks Combat spec `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` 1.12 (PR #31): `data/input/actions.json` should be the
only key map, but some scenes register InputMap actions with keys written as strings in GDScript, which
`input_lint.py --strict-raw` can't see.

```
python3 -I -B tools/input_lint/shortcut_clash_lint.py check
python3 -I -B tools/input_lint/shortcut_clash_lint.py report --out docs/input-clashes/CLASHES.md
python3 -I -B tools/input_lint/shortcut_clash_lint.py shrink
```

- **What it reads:** every `InputMap.add_action` in `game/**/*.gd` outside tests, with the keys traced
  from the shapes the game uses today: `{"action": &"x", "keys": [{"name": "B", "shift": true}]}` spec
  lists, `&"x": "KEY_P"` maps, `[&"x", "KEY_1", ...]` rows, a const action with
  `key_token_to_event("...")` or `find_keycode_from_string(CONST)`, and `"KEY_F%d" % (i + 1)` over a
  const list. Actions whose keys come from `actions.json` (`get_action_def`, `actions_ordered`) are
  skipped, but an id in such a list that `actions.json` lacks is an error (H02), since the scene then
  skips it without a word.
- **Clashes (warnings):** C01 a hidden key that is also an `actions.json` default key in world play (or in
  menus for `game/ui/screens/`), C02 a chord whose modifier is held for a world action (Shift+W fires
  while you sprint forward), C03 one key bound to two hidden actions in the same file.
- **Baseline:** `shortcut_baseline.json` holds today's 43 hidden actions in 7 files. A new one fails
  (H01); one that moved into `actions.json` prints H04, and `shrink` locks that in.
- **CI:** the tests run in the existing "input_lint tests" gate, and one runs `check` on the repo.

To clear the list, add each action to `actions.json` (it needs modifier syntax for the chords, see spec
1.12), delete the GDScript registration, and run `shrink`. The goal is an empty baseline.
