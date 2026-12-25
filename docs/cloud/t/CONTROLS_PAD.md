# CONTROLS_PAD: the whole game with a pad

Cloud T, part `pad`, branch `claude/cloud-t-controls-pad`, 2026-12-22 (PC lead order INBOX_T 08:15, item 2). Headless
Linux only (Godot 4.8-beta5, llvmpipe / NOT GPU-verified). The layout table is `docs/CONTROLS.md`.

## What a player can do now

Every non-debug action (93 of 131) has a route on a standard pad (Xbox or PlayStation layout; paddles, touchpad and
Share are extras, never the only way). 45 actions that had no pad binding now have one; three buttons are layer
modifiers:

- **LB**: tap casts; hold for spell slots 1-3 (A / X / Y), fighting style (B), the three stances (D-pad), yield
  (D-Pad ←, held), switch locked target (LT / RT), quick load (Menu).
- **RB**: tap shoves; hold for the heavy blow (RT), call the horse (A), sit (B), steal (X), companion order (Y), the
  war band's four orders (D-pad), rest (L3), first/third person (R3), camera distance (right stick up / down).
- **View**: tap opens the satchel and the pages (the hub); hold for map, journal, character, companions (D-pad),
  chronicle (A), help (B), Chronicle Book (X), Worldline (Y), market / crafting (LB / RB), council / crime (LT / RT),
  travel (L3), Realm Ledger (R3), quick save (Menu).
- Dialogue's number picks are reached by moving to the line and pressing A (`pad_route` in actions.json).
- Hold a modifier a quarter second and a card lists its layer.
- Prompts follow the device at once: touch the pad and the interact prompt, controls help, spell HUD, road choice,
  hub tab hint and the scene HUD prompts name pad buttons ("X", "LB + A"); touch a key and they name keys.

How it works: `InputBinder` gamepad tokens may be chords (`"JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X"`): parsed, validated,
labelled ("LB + X"), checked for conflicts (same chord; a hold action on a modifier), persisted in
`user://bindings_<slot>.cfg` (`[meta] pad_layout = 2`; older files load, and the pad tokens they only carried along give
way to today's defaults). `PadLayers` (game/core/pad_layers.gd) moves a chord's base button onto its action while the
modifier is held, so the code that reads actions is unchanged. `PadLayerRouter` (one node under the tree root) feeds
every event to `InputDeviceMode.note_event` and drives the layers. `UiKeyCap.glyph_stamp()` tells labels to redraw.

## Proof (tests)

| Test | Checks | Planted faults |
|---|---|---|
| `game/tests/ui/test_pad_first_hour.gd` | 48: Title -> New Journey (d-pad + A) -> road choice -> walk and look (sticks) -> talk (steered by the sticks, X, d-pad + A, B) -> trade (a stall, d-pad + A, the purse moves) -> fight (RT, RB + RT heavy, LT guard, B dodge, Y stance, LB + B style and a strike in the directional style) -> magic (LB + A quick slot 5, LB tap casts) -> horse (the rail's card, RB + A call, X mount, left stick rides, X down) -> map (View + D-Pad ↑), satchel (View tap), journal (View + D-Pad ↓), B closes each -> quick save (View + Menu) and quick load (LB + Menu); prompts name pad buttons; 0 script errors | (the layout test carries them) |
| `game/tests/ui/test_pad_layout_routes.gd` | 40: every non-debug action has a standard-pad route; chord grammar, labels, conflicts, swap, persistence and old files; layers and taps live through `Input.parse_input_event`; glyph flips within two frames (controls help, road choice, action text) | heavy_attack unbound, a spell slot on a paddle alone, dialogue confirm unbound (all named); a cap drawn once is caught as stale |
| `tools/input_lint/tests/test_input_lint.py` | +4 cases: chords valid and colliding only when equal; E10 hold action on a modifier; E11 no standard-pad route; E12 bad pad_route; the repo table with heavy_attack unbound fails | each case is a planted fault |

Givens in the first-hour test (set up, not reached): the road question is asked headless (`ValleyArrival.ask_without_window`,
as on screen); a staff is put in quick cell 3 before the cast (the first hour's hero carries none; the pad then brings it
to hand with D-Pad ←). The horse is the hero's from the road's start in this journey (seed default, quick begin).

## What is left

- Radial menus: not built; layers cover every action without them. The spell radial (D-Pad → held) still cycles spells.
- Weapon slots 1-4 sit on the paddles (extra hardware); a standard pad cycles them with D-Pad ←.
- Local co-op on one machine: the InputMap is one per process, so the layers serve the slot the binder applied last
  (the local player). Per-device slots need the co-op input work.
- The steal, rest and companion-order actions have pad chords, but the valley scene does not answer those actions at
  all (only the inn does); that was so before for the keys too.
- The tap of a modifier fires on release: see the next section.

## The tap of LB, RB and View (L-266, 23 December 2026)

LB (cast), RB (shove) and View (satchel) act when they are let go, because the same press may be the start of a chord.

**What a player feels** is the time his own finger is down, about 60 to 120 ms for a tap, and nothing on top: the act is
sent in the frame that hears the release (`test_pad_layout_routes` R7, for holds of 0, 60 and 120 ms). There is no
waiting window in the code to shorten; `TAP_MAX_MSEC` (600) only says when a hold is no tap any more.

**Why it cannot come on the press.** On the press the game does not know which it will be, and every way round it was
turned down:

- Act on the press, and take it back when a chord follows: a cast has spent will and may have hit, a shove has moved
  somebody. LB + X would cast and then choose a slot: two acts for one.
- Act on the press when the layer was not used lately: the first chord of a fight acts twice.
- Act after a short wait (say 80 ms) if no chord came: chords pressed slower than that act twice, and a quick tap,
  which is let go sooner, gains nothing.
- Act at once where no chord can follow: LB, RB and View each carry chords everywhere in the world. In menus, where they
  carry none, LB and RB already act on the press.

**Who wants it at once** gives cast or shove a plain button on Settings, Controls: a button that carries no layer acts on
the press.

**Mended on the way:** a tapped act was held down for three drawn frames. The player's body asks in the physics, 60
times a second, so above 180 frames a second a tap could begin and end between two asks and be lost. It is now held
for two physics ticks as well (R7, with the old count as the planted fault).

## For the PC to photograph (GPU)

1. In the valley with a pad: hold LB a moment: the layer card low in the middle (`PadLayerHint`); the same for RB and View.
2. The interact prompt near a townsperson: "X" with a pad, "E" after touching the keyboard.
3. F1 / View + B controls help with a pad: pad caps ("LB", "LB + A ...").
4. The road question at a new journey with a pad: the plaques carry no number caps; the foot says "A Choose the lit one".
5. The hub with a pad: the tab hint reads "LB / RB  Pages".
