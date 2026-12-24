# Controls: the gamepad layout

The default pad layout for every player action (Xbox names; a PlayStation pad uses the same positions: A = Cross,
B = Circle, X = Square, Y = Triangle, LB/RB = L1/R1, LT/RT = L2/R2, View = Create/Share, Menu = Options). Source of
truth: the `gamepad` field of each action in `data/input/actions.json`; this page is the readable copy, and
`tools/input_lint/input_lint.py` (E10-E12) plus `game/tests/ui/test_pad_layout_routes.gd` check the two agree in
shape (every non-debug action has a route on a standard pad). The keyboard layout is in `docs/INPUT.md`.

## Layers

A pad has 16 buttons and the game has about 90 player actions, so three buttons are **layer modifiers**:

| Modifier | Tap (press and let go alone) | Held: the layer |
|---|---|---|
| LB | Cast the readied spell (`cast_bolt`) | magic, combat style, stances, target switching, quick load |
| RB | Shove (`shove`) | heavy blow, horse, sit, rest, steal, orders, war band, camera |
| View (Back) | Open the satchel and the pages (`open_inventory`) | each page directly, help, quick save |

Rules (the same for all three, `game/core/pad_layers.gd`):

- **Hold the modifier, then press a button**: the button does its layer action instead of its usual one. The
  usual action is not fired. Holding a layer button keeps its action held (yield is held on LB + D-Pad ←).
- **Tap the modifier** (press and let go within 0.6 s, nothing else pressed meanwhile): its own action fires, on
  the release. Held longer with nothing pressed, nothing happens (you looked at the layer card and changed your mind).
- **The layer card**: hold a modifier for a quarter second and a card low on the screen lists that layer's buttons.
- **One layer at a time**: a second modifier pressed while one is held is just a button of the first layer
  (View + LB opens the market).
- **Menus are not layered**: LB / RB turn the pages of the hub, the Chronicle Book and New Journey at once, as always
  (the layers are world-context bindings only; a menu action on the same button keeps its press).
- A hold-mode action can never sit on a modifier (`InputBinder.find_gamepad_conflict`, lint E10).

Bindings are tokens: a chord is `"<modifier>+<base>"`, e.g. `"JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X"` (LB + X) or
`"JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_TRIGGER_RIGHT"` (RB + RT). Prompts show them as "LB + X". Rebinding a pad
action to a chord, conflicts, and `user://bindings_<slot>.cfg` all take the same token (files from before layers
still load: `InputBinder.load_slot`, `[meta] pad_layout`).

## World (walking, riding, fighting)

| Button | Action | | Button | Action |
|---|---|---|---|---|
| Left stick | Move | | Right stick | Look (locked on: flick to switch target) |
| L3 (press left stick) | Sprint (hold) | | R3 | Lock on |
| A | Jump | | B | Dodge |
| X | Interact, talk, mount (the prompt shows it) | | Y | Next stance |
| LT | Block (hold) | | RT | Strike (hold: heavy) |
| D-Pad ↑ | Use a quick item (dressing, food) | | D-Pad ↓ | Crouch (hold) |
| D-Pad ← | Swap weapon (also picks weapon slots 1-4) | | D-Pad → | Spell select (hold) |
| Menu (Start) | Pause: settings, save, load, quit | | View (tap) | Satchel and pages (hub) |
| LB (tap) | Cast the readied spell | | RB (tap) | Shove |

### LB layer: magic and fighting style

| Chord | Action |
|---|---|
| LB + A | Spell slot 1 |
| LB + X | Spell slot 2 |
| LB + Y | Spell slot 3 |
| LB + B | Switch fighting style (simple <-> directional) |
| LB + D-Pad ↑ | Guard stance |
| LB + D-Pad → | Flow stance |
| LB + D-Pad ↓ | Press stance |
| LB + D-Pad ← | Yield (hold) |
| LB + LT / LB + RT | Switch locked target left / right |
| LB + R3 | Build (a mallet and a saw in the pack): choose a piece; again to put the tools away |
| LB + Menu | Quick load |

### RB layer: fight, ride, people

| Chord | Action |
|---|---|
| RB + RT | Heavy blow |
| RB + A | Call the horse |
| RB + B | Sit down / stand up |
| RB + X | Steal (crouched, near a purse or stall) |
| RB + Y | Companion order |
| RB + D-Pad ↑ / ↓ / → / ← | War band: follow / hold / charge / fall back |
| RB + L3 | Rest and wait |
| RB + R3 | First or third person |
| RB + right stick ↑ / ↓ | Camera closer / farther |
| RB + Menu | Photo mode |

### View layer: pages and saving

| Chord | Page | | Chord | Page |
|---|---|---|---|---|
| View + D-Pad ↑ | Map | | View + D-Pad ↓ | Journal |
| View + D-Pad ← | Character | | View + D-Pad → | Companions |
| View + A | Chronicle | | View + B | Controls help |
| View + X | Chronicle Book | | View + Y | Worldline |
| View + LB | Market | | View + RB | Crafting |
| View + LT | Council | | View + RT | Crime |
| View + L3 | Travel (at a waypost) | | View + R3 | Realm Ledger |
| View + Menu | Quick save | | | |

Inside the hub (View tap) every page is also one LB / RB away, and X / Y open the Chronicle Book / Worldline.

## Talk, menus, cards

| Where | Pad |
|---|---|
| Dialogue | D-Pad ↑ / ↓ choose a line, A say it, B leave. The number keys' direct picks (`dialogue_choice_1..9`) are reached by moving to the line and pressing A (`pad_route` in actions.json). |
| The road choice, interaction cards, trade | D-Pad moves between buttons, A presses, B backs out |
| Every menu (Title, New Journey, Settings, hub, pause) | D-Pad / left stick move focus, A presses, B backs out, LB / RB turn tabs, right stick scrolls long pages, X / Y the page's second and third action |
| Map page | R3 picks the site under the cursor |

## Prompts follow the device

The last device you touched decides every prompt (`InputDeviceMode`, fed for every event by the one
`PadLayerRouter` under the tree root): touch a stick or a button and the interact prompt, the controls help, the spell
HUD, the road choice, the hub's tab hint and the scene HUD prompts name pad buttons ("X", "LB + A") within a frame;
touch a key or click and they name keys again. Labels redraw when `UiKeyCap.glyph_stamp()` changes.
