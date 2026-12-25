# Input actions, gamepad mapping and raw-key audit (`INPUT.md`)

*Status: v1 spec, 2026-12-13 (OFFLOAD JOB-031). Implements GAPS G-34 (controls, remapping, gamepad) and G-33
(hold-vs-toggle accessibility) in line with `docs/MULTIPLAYER_READY.md` rules 2 and 10 and `docs/UI_STYLE.md` §1.*

**Files:**

- `data/input/actions.json` — single canonical action table (136 actions across 4 contexts and 9 groups; 122 until
  WS4 added `open_chronicle_book` and `open_worldline`, 125 with prod-mount `call_horse`, 127 with b-pad
  `menu_scroll_up` / `menu_scroll_down`, 2026-12-16, 131 with the P5 war band's shouted orders `warband_follow` (F2),
  `warband_hold` (F3), `warband_charge` (F4) and `warband_fall_back` (F6), 132 with Stage 3's `open_ledger` (`\`, the
  Realm Ledger), and 130 once Stage 3 dropped `cast_touch` (one cast: `cast_bolt` or the staff's attack is a touch up
  close and a bolt further off) and the developer `debug_toggle_hints`. `--check-boot` prints, since the quick bar added `use_quick_item` (2026-12-21) and `dig_tool` (`[`, a spade or pick in hand) and `build_mode` (`]`, 2026-12-23), `input=133/133 prefs=43`; 136 with the map's `map_closer`, `map_farther` and `map_to_me`, 2026-12-24).
- `tools/input_lint/input_lint.py` — schema validator (including same-context key and gamepad collision checks) and
  GDScript raw-key scanner (`KEY_*` / `MOUSE_BUTTON_*` outside the designated input layer).
- `tools/input_lint/tests/test_input_lint.py` — pytest suite covering schema rules, collision checks, and raw-key scanning.

---

## 1. Design rules

1. **One action table, zero hardcoded scene keys.** All keyboard, mouse and gamepad bindings load into Godot's
   `InputMap` from `data/input/actions.json` inside the designated input layer (`PlayerController` / future
   `InputActions` loader). Scene, HUD, dialogue and menu scripts query actions (`Input.is_action_pressed`,
   `event.is_action_pressed`), never raw `KEY_*` or `MOUSE_BUTTON_*` constants.
2. **Per-player bindings and accessibility toggles (MULTIPLAYER_READY rule 10).** Remapped bindings and hold-vs-toggle
   flags are client presentation preferences keyed by local player slot, never deterministic world config knobs. Every
   gameplay action still emits a `GameCommand` through `CommandSource` (rule 2).
3. **Keybinds never change between culture skins (`docs/UI_STYLE.md` §1).** Layout skeletons, tab order and menu
   keybinds stay identical across all 13 UI skins.
4. **Zero default collisions within any context.** Actions are scoped to one or more modal contexts (`world`,
   `dialogue`, `menu`, `debug`). Within any single context, no two actions may share a default keyboard/mouse token or
   a default non-null gamepad token. Cross-context reuse (for example `KEY_1` for `weapon_slot_1` in `world` and
   `dialogue_choice_1` in `dialogue`, or `KEY_ESCAPE` across `world` / `dialogue` / `menu`) is intentional and allowed.

   An action read in a walked scene must therefore carry the `world` context, or be behind the developer gate:
   `shortcut_clash_lint.py` H05 fails otherwise, and `game/tests/ui/test_world_key_receivers.gd` presses every default
   key and pad route in the valley and checks that its own action answered.

### Contexts

| Context | Active when | Actions active |
|---|---|---:|
| `world` | Live 3D play (movement, camera, combat, magic, world interaction, screen hotkeys, plus global debug toggles) | 63 |
| `dialogue` | `DialoguePanel` has focus; supersedes `world` so `1`–`9` pick replies and `Esc`/`Tab` bids farewell | 13 |
| `menu` | Any modal UI screen (pause, settings, inventory, journal, map, character, chronicle, trade) has focus | 13 |
| `debug` | Developer overlays and prototype/demo showcase controls (includes 2 shared `world`+`debug` global toggles) | 39 |

*(127 unique actions total; `dev_console` and `debug_render_overlay` are active in both `world` and `debug`.)*

### Schema fields (`data/input/actions.json`)

Every action entry in `actions[]` declares:

- `id` — unique lowercase `snake_case` `InputMap` action name (exact match with `PlayerController.ACTIONS` ids).
- `label` — human-readable control name for the Remap and Help screens.
- `group` — UI grouping (`movement`, `camera`, `combat`, `magic`, `world`, `ui`, `dialogue`, `menu`, `debug`).
- `context` — one of `"world" | "dialogue" | "menu" | "debug"` or a list of those contexts.
- `default_keys` — non-empty list of Godot 4 `KEY_*` / `MOUSE_BUTTON_*` constant names.
  A token may also be a **chord**: one or more held modifiers (`KEY_CTRL`, `KEY_SHIFT`, `KEY_ALT`, `KEY_META`), then
  one non-modifier key, joined by `+` (`"KEY_CTRL+KEY_F1"`). `InputBinder.key_token_to_event` sets the modifier flags
  on the `InputEventKey` and `event_to_token` writes the chord back; `input_lint` E06 accepts only well-formed chords;
  `UiKeyCap` draws it as "Ctrl+F1". A plain-key action (F1) still matches a chord press unless matched exactly, so a
  scene checks the chord action first (`living_valley._unhandled_input`). Chords are for developer shortcuts.
- `gamepad` — Godot 4 `JOY_BUTTON_*` / `JOY_AXIS_*` token (using `_NEG` / `_POS` suffixes for signed stick directions),
  a layered chord `"<JOY_BUTTON_* modifier>+<base>"` (hold LB / RB / View, press the base; docs/CONTROLS.md "Layers"),
  or `null` (debug actions; or an action reached through others, named in `pad_route`).
- `pad_route` (optional) — the actions a pad player reaches this one through (the dialogue's number picks are reached
  by `dialogue_prev` / `dialogue_next` and `dialogue_confirm`). input_lint E11 requires every non-debug action to have
  a standard-pad route: its own token, or a `pad_route` whose actions all have one.
- `mode` — `"press"` (edge-triggered), `"hold"` (continuous state / timed charge), or `"toggle"` (flips state on press).
- `allow_toggle` — `bool`; `true` only on `mode: "hold"` actions that expose a hold-vs-toggle accessibility preference
  in `client_prefs.json` (`JOB-032`).
- `remappable` — `bool`; `false` for system-reserved navigation/debug keys (`pause`, `menu_back`, `menu_confirm`,
  `dialogue_close`, `dialogue_choice_1..9`, and debug showcase keys).
- `doc` — concise description of behaviour and source origin.

---

## 2. Full action reference (grouped by context)

### 2.1 Context: `world` (48 actions active; 46 `world`-only + 2 shared `world`/`debug`)

#### Movement (`group: movement`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `move_forward` | Move Forward | `KEY_W` | `JOY_AXIS_LEFT_Y_NEG` | `hold` | no | yes | `PlayerController.ACTIONS` |
| `move_back` | Move Back | `KEY_S` | `JOY_AXIS_LEFT_Y_POS` | `hold` | no | yes | `PlayerController.ACTIONS` |
| `move_left` | Move Left | `KEY_A` | `JOY_AXIS_LEFT_X_NEG` | `hold` | no | yes | `PlayerController.ACTIONS` |
| `move_right` | Move Right | `KEY_D` | `JOY_AXIS_LEFT_X_POS` | `hold` | no | yes | `PlayerController.ACTIONS` |
| `sprint` | Sprint | `KEY_SHIFT` | `JOY_BUTTON_LEFT_STICK` | `hold` | **yes** | yes | `PlayerController.ACTIONS` |
| `crouch` | Crouch / Sneak | `KEY_C`, `KEY_CTRL` | `JOY_BUTTON_DPAD_DOWN` | `hold` | **yes** | yes | `PlayerController.ACTIONS` |
| `jump` | Jump / Mantle | `KEY_SPACE` | `JOY_BUTTON_A` | `press` | no | yes | `PlayerController.ACTIONS` |
| `sit` | Sit / Stand | `KEY_X` | — | `toggle` | no | yes | `PlayerController.ACTIONS` |

#### Camera & aim axes (`group: camera`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `toggle_view` | Toggle 1st / 3rd Person Camera | `KEY_V` | — | `toggle` | no | yes | `PlayerController.ACTIONS` |
| `camera_zoom_in` | Camera Zoom In | `MOUSE_BUTTON_WHEEL_UP` | — | `press` | no | yes | `PlayerController._unhandled_input` |
| `camera_zoom_out` | Camera Zoom Out | `MOUSE_BUTTON_WHEEL_DOWN` | — | `press` | no | yes | `PlayerController._unhandled_input` |
| `look_up` | Look Up / Overhead Aim | `KEY_UP` | `JOY_AXIS_RIGHT_Y_NEG` | `hold` | no | yes | Right stick / keyboard directional overhead |
| `look_down` | Look Down / Thrust Aim | `KEY_DOWN` | `JOY_AXIS_RIGHT_Y_POS` | `hold` | no | yes | Right stick / keyboard directional thrust |
| `look_left` | Look Left / Left Aim | `KEY_LEFT` | `JOY_AXIS_RIGHT_X_NEG` | `hold` | no | yes | Right stick / keyboard directional left |
| `look_right` | Look Right / Right Aim | `KEY_RIGHT` | `JOY_AXIS_RIGHT_X_POS` | `hold` | no | yes | Right stick / keyboard directional right |

#### Combat (`group: combat`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `attack` | Attack (Tap Light / Hold Heavy) | `MOUSE_BUTTON_LEFT` | `JOY_AXIS_TRIGGER_RIGHT` | `hold` | **yes** | yes | `PlayerController.ACTIONS`; >0.22 s hold = heavy |
| `heavy_attack` | Heavy Attack (Dedicated) | `MOUSE_BUTTON_XBUTTON2` | — | `press` | no | yes | Single-press heavy alternative (G-33) |
| `block` | Block / Parry / Directional Guard | `MOUSE_BUTTON_RIGHT` | `JOY_AXIS_TRIGGER_LEFT` | `hold` | **yes** | yes | `PlayerController.ACTIONS`; feint in directional |
| `dodge` | Dodge | `KEY_ALT`, `MOUSE_BUTTON_XBUTTON1` | `JOY_BUTTON_B` | `press` | no | yes | `PlayerController.ACTIONS` |
| `shove` | Shove / Bash | `KEY_F` | `JOY_BUTTON_RIGHT_SHOULDER` | `press` | no | yes | `PlayerController.ACTIONS`; `F + LMB` grapple |
| `swap_weapon` | Swap Weapon | `KEY_Q` | `JOY_BUTTON_DPAD_LEFT` | `press` | no | yes | `PlayerController.ACTIONS` |
| `toggle_style` | Toggle Combat Style | `KEY_B` | — | `toggle` | no | yes | `PlayerController.ACTIONS` (`simple` <-> `directional`) |
| `stance_cycle` | Cycle Stance | `KEY_R` | `JOY_BUTTON_Y` | `press` | no | yes | `PlayerController.ACTIONS` (Guard -> Flow -> Press) |
| `stance_guard` | Stance: Guard | `KEY_8` | — | `press` | no | yes | `PlayerController.ACTIONS` |
| `stance_flow` | Stance: Flow | `KEY_9` | — | `press` | no | yes | `PlayerController.ACTIONS` |
| `stance_press` | Stance: Press | `KEY_0` | — | `press` | no | yes | `PlayerController.ACTIONS` |
| `yield` | Yield / Surrender | `KEY_Y` | — | `hold` | **yes** | yes | `PlayerController.ACTIONS` (hold 1.0 s `YIELD_HOLD`) |

#### Magic (`group: magic`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `cast_bolt` | Cast Spell | `KEY_G` | `JOY_BUTTON_LEFT_SHOULDER` | `press` | no | yes | The one cast (Stage 3): the readied spell's touch form at what is within reach under the crosshair, else its bolt; the staff's attack casts the same way. Replaced the separate `cast_touch` (removed) |
| `spell_slot_1` | Quick Bar 5 | `KEY_5` | — | `press` | no | yes | Replaces raw `KEY_4` in `inn_evening.gd` |
| `spell_slot_2` | Quick Bar 6 | `KEY_6` | — | `press` | no | yes | Replaces raw `KEY_5` in `inn_evening.gd` |
| `spell_slot_3` | Quick Bar 7 | `KEY_7` | — | `press` | no | yes | Replaces raw `KEY_6` in `inn_evening.gd` |
| `spell_radial` | Spell & Belt Radial / Cycle | `KEY_TAB` | `JOY_BUTTON_DPAD_RIGHT` | `hold` | **yes** | yes | Tap cycles spell; hold opens radial wheel (G-34) |

#### World interaction (`group: world`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `interact` | Interact / Talk | `KEY_E` | `JOY_BUTTON_X` | `press` | no | yes | Talk to NPC, open door, use object (`inn_evening.gd`) |
| `call_horse` | Call Horse | `KEY_H` | `JOY_BUTTON_TOUCHPAD` | `press` | no | yes | Whistle for your horse; she comes over the ground (lane prod-mount, `valley_mounts.gd`). Default H since the 2026-12-16 lead decision (was Backslash). Mount/dismount = `interact`, gallop = `sprint` |
| `steal` | Pickpocket / Take Owned Item | `KEY_T` | — | `press` | no | yes | Lift purse / strongbox takings (`inn_evening.gd`) |
| `rest_wait` | Rest / Pass Time | `KEY_N` | — | `press` | no | yes | Request time compression (`inn_evening.gd`) |
| `build_mode` | Build | `KEY_BRACKETRIGHT` | `LB + R3` | `press` | no | yes | With a mallet and a saw: choose a piece to build, again to put the tools away. While they are out `attack` / `interact` set it, `stance_cycle` turns it, `swap_weapon` takes the next, `shove` takes one down (`scenes/valley/dg/valley_works.gd`) |
| `companion_order` | Companion Order | `KEY_Z` | — | `press` | no | yes | Hold / Follow / Charge (G-23, `input_modes.json`) |

#### Screens, help & saves (`group: ui`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `pause` | Pause / System Menu | `KEY_ESCAPE` | `JOY_BUTTON_START` | `press` | no | no | Opens pause menu (`inn_evening.gd`, `hamlet_pause_menu.gd`) |
| `open_inventory` | Inventory & Equipment | `KEY_I` | `JOY_BUTTON_BACK` | `toggle` | no | yes | G-28 / G-30 satchel (gamepad opens tabbed hub) |
| `open_journal` | Journal & Quests | `KEY_J` | — | `toggle` | no | yes | G-28 / G-31 Situations, clocks and rumours |
| `open_map` | Map | `KEY_M` | — | `toggle` | no | yes | G-28 / G-29 local and world map |
| `open_character` | Character Sheet | `KEY_K` | — | `toggle` | no | yes | G-28 skills, perks, wounds, morphology |
| `open_chronicle` | Chronicle & Notices | `KEY_L` | — | `toggle` | no | yes | G-28 / `docs/SURFACING.md` Legend & notice log |
| `toggle_help` | Toggle Controls Help | `KEY_F1` | — | `toggle` | no | yes | Replaces raw `KEY_F1` in `inn_evening.gd` |
| `quick_save` | Quick Save | `KEY_F5` | — | `press` | no | yes | G-36 / `docs/SAVES.md` RLMSAVE quick save |
| `quick_load` | Quick Load | `KEY_F9` | — | `press` | no | yes | G-36 / `docs/SAVES.md` RLMSAVE quick load |

*(Global debug toggles also active in `world`: `dev_console` = `KEY_QUOTELEFT` and `debug_render_overlay` = `KEY_F12`; listed in §2.4.)*

---

### 2.2 Context: `dialogue` (13 actions)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `dialogue_prev` | Previous Dialogue Option | `KEY_UP`, `KEY_W` | `JOY_BUTTON_DPAD_UP` | `press` | no | yes | Focus previous choice in `DialoguePanel` |
| `dialogue_next` | Next Dialogue Option | `KEY_DOWN`, `KEY_S` | `JOY_BUTTON_DPAD_DOWN` | `press` | no | yes | Focus next choice in `DialoguePanel` |
| `dialogue_confirm` | Select Dialogue Option | `KEY_ENTER`, `KEY_SPACE` | `JOY_BUTTON_A` | `press` | no | yes | Confirm highlighted choice |
| `dialogue_close` | Farewell / Close Dialogue | `KEY_ESCAPE`, `KEY_TAB` | `JOY_BUTTON_B` | `press` | no | no | Replaces raw `KEY_ESCAPE`/`KEY_TAB` (`dialogue_panel.gd`) |
| `dialogue_choice_1` | Dialogue Choice 1 | `KEY_1` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_2` | Dialogue Choice 2 | `KEY_2` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_3` | Dialogue Choice 3 | `KEY_3` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_4` | Dialogue Choice 4 | `KEY_4` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_5` | Dialogue Choice 5 | `KEY_5` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_6` | Dialogue Choice 6 | `KEY_6` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_7` | Dialogue Choice 7 | `KEY_7` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_8` | Dialogue Choice 8 | `KEY_8` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |
| `dialogue_choice_9` | Dialogue Choice 9 | `KEY_9` | — | `press` | no | no | Replaces `KEY_1..KEY_9` (`dialogue_panel.gd`) |

---

### 2.3 Context: `menu` (12 actions, plus the map page's `map_select_site`, `map_closer`, `map_farther`, `map_to_me`)

| Action ID | Label | Default keys | Gamepad | Mode | Hold-toggle | Remap | Notes |
|---|---|---|---|---|---|---|---|
| `menu_up` | Menu Up | `KEY_UP`, `KEY_W` | `JOY_BUTTON_DPAD_UP` | `press` | no | yes | Move focus up |
| `menu_down` | Menu Down | `KEY_DOWN`, `KEY_S` | `JOY_BUTTON_DPAD_DOWN` | `press` | no | yes | Move focus down |
| `menu_left` | Menu Left | `KEY_LEFT`, `KEY_A` | `JOY_BUTTON_DPAD_LEFT` | `press` | no | yes | Move focus / decrement slider |
| `menu_right` | Menu Right | `KEY_RIGHT`, `KEY_D` | `JOY_BUTTON_DPAD_RIGHT` | `press` | no | yes | Move focus / increment slider |
| `menu_confirm` | Menu Confirm | `KEY_ENTER`, `KEY_SPACE` | `JOY_BUTTON_A` | `press` | no | no | Activate focused control |
| `menu_back` | Menu Back / Resume | `KEY_ESCAPE` | `JOY_BUTTON_B` | `press` | no | no | Replaces raw `KEY_ESCAPE` (`pause_menu.gd`, `hamlet_pause_menu.gd`) |
| `menu_tab_prev` | Previous Menu Tab | `KEY_Q`, `KEY_BRACKETLEFT` | `JOY_BUTTON_LEFT_SHOULDER` | `press` | no | yes | Previous screen tab (`UI_STYLE.md`) |
| `menu_tab_next` | Next Menu Tab | `KEY_E`, `KEY_BRACKETRIGHT` | `JOY_BUTTON_RIGHT_SHOULDER` | `press` | no | yes | Next screen tab (`UI_STYLE.md`) |
| `menu_secondary` | Menu Secondary Action | `KEY_R` | `JOY_BUTTON_X` | `press` | no | yes | Inspect / drop / sort / reset |
| `menu_tertiary` | Menu Tertiary Action | `KEY_F` | `JOY_BUTTON_Y` | `press` | no | yes | Equip / filter / pin |
| `menu_scroll_up` | Menu Scroll Up / Previous Folio | `KEY_PAGEUP` | `JOY_AXIS_RIGHT_Y_NEG` | `press` | no | yes | Scroll a text page up; the Chronicle Book turns back a folio (b-pad, `ui/kit/pad_nav.gd`) |
| `menu_scroll_down` | Menu Scroll Down / Next Folio | `KEY_PAGEDOWN` | `JOY_AXIS_RIGHT_Y_POS` | `press` | no | yes | Scroll a text page down; the Chronicle Book turns on a folio (b-pad) |
| `map_closer` | Map: Closer | `KEY_EQUAL`, `KEY_KP_ADD` | `JOY_AXIS_TRIGGER_RIGHT` | `press` | no | yes | The map page's chart, about its middle |
| `map_farther` | Map: Farther | `KEY_MINUS`, `KEY_KP_SUBTRACT` | `JOY_AXIS_TRIGGER_LEFT` | `press` | no | yes | Out to the whole land |
| `map_to_me` | Map: Back to You | `KEY_H` | `JOY_BUTTON_LEFT_STICK` | `press` | no | yes | The chart goes back to where the player stands |

---

### 2.4 Context: `debug` (10 actions; 2 shared with `world`)

A release build (`DevGate` off) lists none of the `debug` group on the Controls page, and the frame-time readout (`debug_render_overlay`) has no effect there. The
developer console was already debug-build only. A debug build lists every action (Stage 3, `test_valley_player_words` W4).

| Action ID | Label | Context | Default keys | Mode | Remap | Source |
|---|---|---|---|---|---|---|
| `dev_console` | Developer Console | `world`, `debug` | `KEY_QUOTELEFT` | `toggle` | yes | G-39 in-game developer console |
| `debug_render_overlay` | Render Feature Overlay | `world`, `debug` | `KEY_F12` | `toggle` | no | `game/rendering/feature_overlay.gd:40` |
| `debug_cycle_time` | Cycle Time of Day (Debug/Demo) | `debug` | `KEY_T` | `press` | no | `spikes/hamlet/scenes/hamlet_demo.gd:453`, `slice.gd:488` |
| `debug_toggle_history` | Toggle Fire History (Hamlet Demo) | `debug` | `KEY_F5` | `toggle` | no | `spikes/hamlet/scenes/hamlet_demo.gd:456` |
| `debug_freecam_toggle` | Photo Mode | `world`, `debug` | `KEY_MINUS` | `toggle` | yes | a player's action (group `camera`, pad RB + Menu): `WorldHudOrchestrator`; the vault's developer camera. Until 2026-12-22 it was debug-only on Tab and took the next-spell key |
| `debug_weather_cycle` | Cycle Weather Front (Debug) | `debug` | `KEY_R` | `press` | no | `game/scenes/slice/slice.gd:490` |
| `debug_wind_cycle` | Cycle Wind Strength (Debug) | `debug` | `KEY_G` | `press` | no | `game/scenes/slice/slice.gd:489` |
| `debug_time_step_back` | Step Time Back 30m (Debug) | `debug` | `KEY_BRACKETLEFT` | `press` | no | `game/scenes/slice/slice.gd:491` |
| `debug_time_step_forward` | Step Time Forward 30m (Debug) | `debug` | `KEY_BRACKETRIGHT` | `press` | no | `game/scenes/slice/slice.gd:492` |

---

## 3. Hold actions & toggleability contract (for `JOB-032` `client_prefs.json`)

GAPS G-33 requires a per-player hold-vs-toggle preference for every sustained hold input. In `data/input/actions.json`,
14 actions use `mode: "hold"`:

### 3.1 Toggleable hold actions (`mode: "hold"`, `allow_toggle: true`) — **6 IDs**

`JOB-032` (`data/config/client_prefs.json`) should expose one `per_player` hold-vs-toggle setting (`enum: ["hold", "toggle"]`, default `"hold"`) for each of these **exact 6 action IDs**:

| Action ID | Default binding | Hold behaviour | Toggle behaviour (G-33) |
|---|---|---|---|
| `sprint` | `KEY_SHIFT` / `JOY_BUTTON_LEFT_STICK` | Sprint while held + moving forward | Press once to latch sprint on while moving forward; press again or stop moving to end |
| `crouch` | `KEY_C`, `KEY_CTRL` / `JOY_BUTTON_DPAD_DOWN` | Stay crouched while held | Press once to crouch, press again to stand (respecting headroom check) |
| `attack` | `MOUSE_BUTTON_LEFT` / `JOY_AXIS_TRIGGER_RIGHT` | Tap light; hold >0.22 s to charge heavy | Latch heavy charge on press / release on second press (plus `heavy_attack` 1-press bind) |
| `block` | `MOUSE_BUTTON_RIGHT` / `JOY_AXIS_TRIGGER_LEFT` | Hold guard raised while held | Press once to raise guard, press again (or get guard-broken) to lower |
| `yield` | `KEY_Y` | Hold continuously for 1.0 s (`YIELD_HOLD`) | Press once to start the 1.0 s yield countdown; press again to cancel before completion |
| `spell_radial` | `KEY_TAB` / `JOY_BUTTON_DPAD_RIGHT` | Hold wheel open while picking spell/belt slot | Press to toggle the radial menu open and closed without holding |

Canonical ID list for `JOB-032`:
`["sprint", "crouch", "attack", "block", "yield", "spell_radial"]`

### 3.2 Non-toggleable axis holds (`mode: "hold"`, `allow_toggle: false`) — **8 IDs**

`move_forward`, `move_back`, `move_left`, `move_right`, `look_up`, `look_down`, `look_left`, `look_right` represent
continuous directional axes rather than sustained state latches, so `allow_toggle` is `false` (and `input_lint`
rejects `allow_toggle: true` on any non-`hold` action).

---

## 4. Gamepad mapping overview

The `world` gamepad layout follows `data/combat/input_modes.json` (`simple` and `directional` modes) with **zero
within-context collisions**:

| Gamepad control | `world` | `dialogue` | `menu` |
|---|---|---|---|
| Left Stick (`JOY_AXIS_LEFT_*`) | Move (`move_*`) | Focus navigation | Focus navigation |
| Left Stick Click (`JOY_BUTTON_LEFT_STICK`) | `sprint` | — | — |
| Right Stick (`JOY_AXIS_RIGHT_*`) | Look & directional swing/guard flick (`look_*`) | — | — |
| Right Stick Click (`JOY_BUTTON_RIGHT_STICK`) | `toggle_view` (1st / 3rd person) | — | — |
| Right Trigger (`JOY_AXIS_TRIGGER_RIGHT`) | `attack` (tap light / hold heavy) | — | — |
| Left Trigger (`JOY_AXIS_TRIGGER_LEFT`) | `block` (+ right stick in directional mode) | — | — |
| Right Bumper (`JOY_BUTTON_RIGHT_SHOULDER`) | `shove` | — | `menu_tab_next` |
| Left Bumper (`JOY_BUTTON_LEFT_SHOULDER`) | `cast_bolt` | — | `menu_tab_prev` |
| South / A (`JOY_BUTTON_A`) | `jump` | `dialogue_confirm` | `menu_confirm` |
| East / B (`JOY_BUTTON_B`) | `dodge` | `dialogue_close` | `menu_back` |
| West / X (`JOY_BUTTON_X`) | `interact` (talk / open / use) | — | `menu_secondary` |
| North / Y (`JOY_BUTTON_Y`) | `stance_cycle` | — | `menu_tertiary` |
| D-Pad Up (`JOY_BUTTON_DPAD_UP`) | — | `dialogue_prev` | `menu_up` |
| D-Pad Down (`JOY_BUTTON_DPAD_DOWN`) | `crouch` | `dialogue_next` | `menu_down` |
| D-Pad Left (`JOY_BUTTON_DPAD_LEFT`) | `swap_weapon` | — | `menu_left` |
| D-Pad Right (`JOY_BUTTON_DPAD_RIGHT`) | `spell_radial` (tap cycle / hold wheel) | — | `menu_right` |
| Start / Menu (`JOY_BUTTON_START`) | `pause` | — | — |
| Back / View (`JOY_BUTTON_BACK`) | `open_inventory` (tabbed hub -> `LB`/`RB`) | — | — |

Secondary world bindings (`spell_slot_1..3`, `stance_guard/flow/press`, `steal`, `sit`, `yield`, `rest_wait`,
`companion_order`, `open_journal/map/character/chronicle`, `quick_save/load`) leave `gamepad: null` so they do not
crowd the controller; on gamepad they are reached through `spell_radial`, the tabbed UI hub (`Back` + `LB`/`RB`), or
the Pause screen.

---

## 5. Raw-key call sites found in `game/` and `spikes/hamlet` (PC `InputMap` rewiring list)

Running `tools/input_lint/input_lint.py --data data/input/actions.json --scan game spikes/hamlet` scanned **276**
non-input-layer `.gd` files (skipping `tests/`, `.godot/`, `bin/`, `results/`, and the 2 designated input-layer files
`game/actors/player/player_controller.gd` and `spikes/hamlet/actors/player/player_controller.gd`) and found
**97 raw `KEY_*` / `MOUSE_BUTTON_*` matches across 54 lines in 8 files**:

### 5.1 Playable M2 / M3 gameplay & UI files (priority 1 for `InputMap` rewiring)

| File | Line(s) | Function | Raw tokens found | Target action(s) in `actions.json` |
|---|---|---|---|---|
| `game/scenes/inn/inn_evening.gd` | 1061 | `_unhandled_input` | `KEY_ESCAPE` | `pause` |
| `game/scenes/inn/inn_evening.gd` | 1067 | `_unhandled_input` | `KEY_F1` | `toggle_help` |
| `game/scenes/inn/inn_evening.gd` | 1073 | `_unhandled_input` | `KEY_E` | `interact` |
| `game/scenes/inn/inn_evening.gd` | 1080 | `_unhandled_input` | `KEY_T` | `steal` |
| `game/scenes/inn/inn_evening.gd` | 1086–1087 | `_unhandled_input` | `KEY_G`, `KEY_H` (x2) | `cast_bolt`, `cast_touch` |
| `game/scenes/inn/inn_evening.gd` | 1088–1089 | `_unhandled_input` | `KEY_4` (x2), `KEY_5`, `KEY_6` | `spell_slot_1`, `spell_slot_2`, `spell_slot_3` |
| `game/scenes/inn/inn_evening.gd` | 1091 | `_unhandled_input` | `KEY_N` | `rest_wait` |
| `game/scenes/inn/pause_menu.gd` | 140 | `_unhandled_input` | `KEY_ESCAPE` | `menu_back` |
| `game/dialogue/ui/dialogue_panel.gd` | 150–151 | `_unhandled_input` | `KEY_1` (x2), `KEY_9` | `dialogue_choice_1`..`dialogue_choice_9` |
| `game/dialogue/ui/dialogue_panel.gd` | 155 | `_unhandled_input` | `KEY_ESCAPE`, `KEY_TAB` | `dialogue_close` |
| `spikes/hamlet/scenes/hamlet_demo.gd` | 453 | `_unhandled_input` | `KEY_T` | `debug_cycle_time` (`debug` context) |
| `spikes/hamlet/scenes/hamlet_demo.gd` | 456 | `_unhandled_input` | `KEY_F5` | `debug_toggle_history` (`debug` context) |
| `spikes/hamlet/scenes/hamlet_demo.gd` | 459 | `_unhandled_input` | `KEY_H` | `debug_toggle_hints` (`debug` context) |
| `spikes/hamlet/scenes/hamlet_pause_menu.gd` | 170 | `_unhandled_input` | `KEY_ESCAPE` | `menu_back` |

### 5.2 Debug / reference-viewer scenes (priority 2)

| File | Matches | Lines | Function(s) | Summary & rewiring note |
|---|---:|---:|---|---|
| `game/rendering/feature_overlay.gd` | 4 | 3 (L40, L42, L43) | `_unhandled_input` | `KEY_F12` -> `debug_render_overlay`; `KEY_F1..F11` toggle individual render features only while the debug overlay is active |
| `game/scenes/dungeon/dungeon.gd` | 52 | 15 (L643–651, L784–798, L811–815) | `_walk`, `_unhandled_input`, `_process` | Legacy M0/M1 reference dungeon walker (`KEY_W/A/S/D/C/CTRL/SHIFT/SPACE/E/F/Q/TAB/ESCAPE`, `MOUSE_BUTTON_RIGHT`) + 32 camera-bookmark keys on L791; superseded in play by `PlayerController` |
| `game/scenes/slice/slice.gd` | 19 | 19 (L458–464, L478–492) | `_unhandled_input` | Reference biome slice orbit viewer (`MOUSE_BUTTON_LEFT/RIGHT/WHEEL_*`, `KEY_1..9`, `KEY_U`, `KEY_T`, `KEY_G`, `KEY_R`, `KEY_BRACKETLEFT`, `KEY_BRACKETRIGHT`) |

### 5.3 Input-layer cleanup & key-collision notes for PC integration

1. **Residual raw checks inside `player_controller.gd`:** Both `game/actors/player/player_controller.gd` (lines 180,
   182, 184) and `spikes/hamlet/actors/player/player_controller.gd` (lines 181, 183, 185) are exempted by the linter as
   designated input-layer files because they register `const ACTIONS` into `InputMap`. When wiring `InputMap` to load
   directly from `data/input/actions.json`, replace those 3 remaining raw checks with `camera_zoom_in`,
   `camera_zoom_out`, and `pause`.
2. **M2 Inn vs M3 Hamlet showcase key clashes (resolved via `debug` context):** `spikes/hamlet/scenes/hamlet_demo.gd`
   binds `KEY_T` (cycle time-of-day), `KEY_F5` (toggle Year-20 Fire history), and `KEY_H` (toggle HUD hints), whereas
   live `world` play uses `KEY_T` (`steal`), `KEY_F5` (`quick_save`), and, until ws6b, `KEY_H` (`cast_touch`, now `KEY_CAPSLOCK`). Keeping the Hamlet
   demo showcase bindings in the `debug` context avoids colliding with live gameplay keys when Hamlet folds into `game/`.
3. **Legacy `data/combat/input_modes.json` note:** Early combat design prose listed `"E: thrust"` for simple mode,
   which conflicts with `inn_evening.gd`'s `KEY_E` (`interact`). In the live controller, simple mode chains into thrust
   via `attack` (LMB), and `interact` retains `KEY_E`.

---

## 6. Running `tools/input_lint` & CI wiring

### Local commands

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/input_lint/tests
python3 -I tools/input_lint/input_lint.py --data data/input/actions.json --scan game spikes/hamlet --out /tmp/input.md
```

| Flag | Meaning |
|---|---|
| `--data PATH` | Path to `actions.json` (default: `data/input/actions.json`) |
| `--scan PATH ...` | GDScript directories or files to scan for raw `KEY_*` / `MOUSE_BUTTON_*` checks |
| `--out PATH` | Write Markdown report to `PATH` |
| `--json PATH` | Write structured JSON report (summary, schema errors, skipped input-layer files, raw hits) |
| `--strict-raw` | Also exit `1` if any raw-key check is found outside the designated input layer (default: report only) |
| `--input-layer NAME ...` | Additional filenames or POSIX relative paths to exempt as input layer |
| `--root DIR` | Root directory for relative paths in reports (default: `.`) |

**Exit codes:** `0` valid `actions.json` (and zero raw hits when `--strict-raw` is set) · `1` schema error in
`actions.json` (or raw hits with `--strict-raw`) · `2` missing or malformed input file/directory.

**Schema error codes:** `E01` top-level shape / duplicate JSON key / BOM · `E02` missing or wrong-type action field ·
`E03` duplicate action id · `E04` unknown group or invalid/duplicate context · `E05` invalid mode or `allow_toggle: true`
on a non-hold action · `E06` invalid or duplicate `KEY_*` / `MOUSE_BUTTON_*` token · `E07` invalid `JOY_BUTTON_*` /
`JOY_AXIS_*` token · `E08` same-context default key collision · `E09` same-context gamepad collision.

### Exact CI lines to add to `tools/ci/data_tools_ci.sh`

Add these two gates at the bottom of the gate list in `tools/ci/data_tools_ci.sh` (right after `save_audit`):

```bash
gate "input_lint tests"                                           pytest_suite tools/input_lint/tests
gate "input_lint schema & raw-key audit"                          $PY -I -B tools/input_lint/input_lint.py --data data/input/actions.json --scan game spikes/hamlet --out "$OUT/input.md" --json "$OUT/input.json"
```

*(Once the PC finishes rewiring all non-debug scenes to `InputMap`, add `--strict-raw` to the second gate for `game/scenes/inn`, `game/dialogue`, and `spikes/hamlet/scenes`.)*

---

## Camera and combat overhaul additions (43 actions)

*(2026-12-16, docs-sync: WS4's living clock added two more `world` rows after this table was written,
`open_chronicle_book` (F11) and `open_worldline` (F8); they are listed at the end of the table, so it now holds 45.)*

Added with the third-person camera, lock-on and the single cursor owner. Every key a scene used to add to the
`InputMap` by itself (the valley shortcuts, the slice showcase views, the render feature toggles, the screen
hotkeys in the hamlet and the inn, the travel signpost, the map click) is now a row here, so
`tools/input_lint/shortcut_clash_lint.py` runs with an empty baseline. Moved defaults: `heavy_attack` to Mouse 5
(Mouse 3 is `lock_on`), `dodge` gains Mouse 4, stances to `8` `9` `0`, spell slots to `5` `6` `7` (`1`-`4` are
weapon slots), `toggle_view` loses its pad button (right stick click is `lock_on`). The valley `debug_*` deeds are
read only when the game runs with `--dev-shortcuts`.

| Action | Label | Default keys | Gamepad | Context | Mode | Remappable |
|---|---|---|---|---|---|---|
| `lock_on` | Lock On / Release Target | `MOUSE_BUTTON_MIDDLE` | `JOY_BUTTON_RIGHT_STICK` | `world` | `press` | yes |
| `lock_on_switch_left` | Lock On: Target to the Left | `KEY_COMMA` | — | `world` | `press` | yes |
| `lock_on_switch_right` | Lock On: Target to the Right | `KEY_PERIOD` | — | `world` | `press` | yes |
| `use_quick_item` | Use Quick Item | `KEY_EQUAL` | `JOY_BUTTON_DPAD_UP` | `world` | `press` | yes |
| `weapon_slot_1` | Quick Bar 1 | `KEY_1` | — | `world` | `press` | yes |
| `weapon_slot_2` | Quick Bar 2 | `KEY_2` | — | `world` | `press` | yes |
| `weapon_slot_3` | Quick Bar 3 | `KEY_3` | — | `world` | `press` | yes |
| `weapon_slot_4` | Quick Bar 4 | `KEY_4` | — | `world` | `press` | yes |
| `open_companions` | Open Companions | `KEY_P` | — | `world` | `toggle` | yes |
| `open_council` | Open Council | `KEY_O` | — | `world` | `toggle` | yes |
| `open_crime` | Open Standing | `KEY_U` | — | `world` | `toggle` | yes |
| `open_market` | Open Market | `KEY_SEMICOLON` | — | `world` | `toggle` | yes |
| `open_crafting` | Open Crafting | `KEY_APOSTROPHE` | — | `world` | `toggle` | yes |
| `open_travel` | Open Waypost Travel | `KEY_F7` | — | `world` | `toggle` | yes |
| `open_chronicle_book` | Chronicle Book | `KEY_F11` | — | `world` | `toggle` | yes |
| `open_worldline` | Your Worldline | `KEY_F8` | — | `world` | `toggle` | yes |
| `open_ledger` | Realm Ledger | `KEY_BACKSLASH` | — | `world` | `toggle` | yes |
| `map_select_site` | Map: Select Site | `MOUSE_BUTTON_LEFT` | — | `menu` | `press` | no |
| `debug_render_feature_1` | Render Feature 1 (Debug) | `KEY_KP_1` | — | `debug` | `toggle` | no |
| `debug_render_feature_2` | Render Feature 2 (Debug) | `KEY_KP_2` | — | `debug` | `toggle` | no |
| `debug_render_feature_3` | Render Feature 3 (Debug) | `KEY_KP_3` | — | `debug` | `toggle` | no |
| `debug_render_feature_4` | Render Feature 4 (Debug) | `KEY_KP_4` | — | `debug` | `toggle` | no |
| `debug_render_feature_5` | Render Feature 5 (Debug) | `KEY_KP_5` | — | `debug` | `toggle` | no |
| `debug_render_feature_6` | Render Feature 6 (Debug) | `KEY_KP_6` | — | `debug` | `toggle` | no |
| `debug_render_feature_7` | Render Feature 7 (Debug) | `KEY_KP_7` | — | `debug` | `toggle` | no |
| `debug_render_feature_8` | Render Feature 8 (Debug) | `KEY_KP_8` | — | `debug` | `toggle` | no |
| `debug_render_feature_9` | Render Feature 9 (Debug) | `KEY_KP_9` | — | `debug` | `toggle` | no |
| `debug_render_feature_10` | Render Feature 10 (Debug) | `KEY_KP_0` | — | `debug` | `toggle` | no |
| `debug_render_feature_11` | Render Feature 11 (Debug) | `KEY_KP_PERIOD` | — | `debug` | `toggle` | no |
| `slice_camera_orbit` | Slice: Orbit Camera (Debug) | `MOUSE_BUTTON_LEFT` | — | `debug` | `hold` | no |
| `slice_camera_pan` | Slice: Pan Camera (Debug) | `MOUSE_BUTTON_RIGHT` | — | `debug` | `hold` | no |
| `slice_view_overview` | Slice: View Overview (Debug) | `KEY_1` | — | `debug` | `press` | no |
| `slice_view_village` | Slice: View Village (Debug) | `KEY_2` | — | `debug` | `press` | no |
| `slice_view_close` | Slice: View Close (Debug) | `KEY_3` | — | `debug` | `press` | no |
| `slice_view_region` | Slice: View Region (Debug) | `KEY_4` | — | `debug` | `press` | no |
| `slice_view_lake` | Slice: View Lake (Debug) | `KEY_5` | — | `debug` | `press` | no |
| `slice_view_forest` | Slice: View Forest (Debug) | `KEY_6` | — | `debug` | `press` | no |
| `slice_view_underwater` | Slice: View Underwater (Debug) | `KEY_U` | — | `debug` | `press` | no |
| `slice_view_falls` | Slice: View Falls (Debug) | `KEY_7` | — | `debug` | `press` | no |
| `slice_view_farm` | Slice: View Farm (Debug) | `KEY_8` | — | `debug` | `press` | no |
| `slice_view_bridge` | Slice: View Bridge (Debug) | `KEY_9` | — | `debug` | `press` | no |
| `debug_deed_burn` | Deed: Burn Granary (Debug) | `KEY_F2` | — | `debug` | `press` | no |
| `debug_deed_grain` | Deed: Deliver Grain (Debug) | `KEY_F3` | — | `debug` | `press` | no |
| `debug_deed_raiders` | Deed: Kill Bandit Captain (Debug) | `KEY_F4` | — | `debug` | `press` | no |
| `debug_toggle_dungeon` | Toggle Dungeon (Debug) | `KEY_F6` | — | `debug` | `press` | no |
| `debug_cycle_hamlet` | Cycle Hamlet (Debug) | `KEY_F10` | — | `debug` | `press` | no |
| `debug_worldline` | Worldline Overlay (Debug) | `KEY_F8` | — | `debug` | `press` | no |
