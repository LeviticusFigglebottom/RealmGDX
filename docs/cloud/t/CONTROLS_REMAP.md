# CONTROLS_REMAP: remapping, hold/toggle and left-hand layouts in Settings

Cloud T, part `remap`, branch `claude/cloud-t-controls-remap`, 2026-12-22. Headless Linux only (Godot 4.8-beta5,
llvmpipe / NOT GPU-verified). Merges `claude/cloud-t-controls-pad` (pad chords "LB+X", the layered pad defaults).

## What a player can do now

Settings > Controls (from the Title and from the in-world pause menu; keys, mouse or pad) shows, under the existing
mouse/controller/hold-toggle rows, a **Key Bindings** page (`game/ui/settings_controls_page.gd`, mounted by
`settings_window.gd` `_build_bindings`):

- Top row: **Left Hand: Arrow Keys**, **Left Hand: Number Pad** (the presets), **Reset All**.
- Groups in the order a player meets them: Moving, Looking, Using Things, Fighting, Magic, Screens, Talking, Menus.
- Each row: the action's name, its **first and second key** (or mouse button), **Clear** while there is a second, a
  **pad button** (they show what is bound now; chords read
  "Ctrl + F", "LB + R3"), a **Hold / Toggle** switch on every toggleable hold action (sprint, crouch, attack, block,
  yield, spell radial; it writes the same `input.toggle_<id>` pref as the rows above), and **Default**.
- Locked rows (pause, menu confirm, menu back, dialogue close and choices, map select) show their binding and "Fixed",
  no buttons.

Binding: press a binding button (Enter / A / click). The button reads "Press a key..." and a prompt under the row says
what to do. The next key or mouse button binds (keyboard column); the next pad button, stick or trigger direction binds
(pad column). Chords: hold Ctrl/Shift/Alt and press a key ("Ctrl + F"); hold LB, RB or View and press a button or pull
a trigger ("LB + R3"). A modifier pressed and let go alone binds itself (Shift for sprint; LB alone).

Two keys (2026-12-22): "Add" in the second column binds one; both act, prompts name the first. The actions that ship with
two (crouch, dodge, the menu and conversation arrows with W A S D, page turning) show both. A capture changes only its
own column. A key the action has in its other column trades places. Clashes are found across both keys of every action;
Swap puts this column's old key where the other action lost its own; from an empty second key there is nothing to give, so
only Replace and Cancel are offered. Files are unchanged in form (`[keys] jump=["KEY_SPACE", "KEY_HOME"]`), so older
ones load as they were. Code: `InputBinder.set_key_slot`, `clear_second_key`; proof: `test_controls_remap_page` R17,
`test_controls_remap_journey` J9.

Clash: "E is already used by Interact / Talk." with **Swap** (the other action takes this row's old binding),
**Replace** (the other action loses it and may be left unbound) and **Cancel**. A key fixed to a locked action is
refused by name ("F12 is fixed to Render Feature Overlay").

Leaving capture can never be swallowed (the choice, documented in the page header):
- keyboard column: **Esc** cancels (Esc is the locked pause/back key, so no world action can ever take it); any pad
  button cancels; a click on the prompt's **Cancel** cancels (any other click binds that mouse button);
- pad column: **Start** cancels (locked to pause; with a layer held it is a chord's base, e.g. View + Start for quick
  save); Esc cancels; a click on Cancel cancels; other keys are ignored;
- both: **8 s** with nothing pressed cancels; closing Settings cancels.
- A clash or confirm prompt takes Esc / B as Cancel; focus is held inside the prompt until it is answered.

Every change is in the InputMap at once (InputBinder re-applies the active slot) and is written to
`user://bindings_<slot>.cfg` (per player slot); the hold/toggle switch goes into the slot's prefs file. Reset All and
the presets ask first. An unbound key list (a Replace that took the last key) now survives a reload (one-line change in
`InputBinder.load_slot`).

Presets (data, `data/input/presets/*.json`, format `realm-input-preset/1`):
- `left_hand_arrows`: mouse in the left hand; walk with the arrows, the keys around them (Enter interact, Delete
  shove, Insert swap weapon, Home camera, End sit, Page Up/Down stance/style, / bolt, Backspace spell wheel, Ctrl
  crouch), look keys on the number pad.
- `left_hand_numpad`: mouse in the left hand with its buttons swapped (right strikes, left guards); walk with Num 8 4
  5 6, Num 0 jump, Num + sprint, Num . crouch, Num Enter interact, and the rest of the pad.
`InputBinder.validate_preset` refuses a preset with a bad token, an unknown or locked action, or two actions of a
shared context on one key or pad button; `apply_preset` refuses (changing nothing) unless it validates.

## Proof (registered in `tools/ci/run_godot_headless_ci.ps1`)

- `game/tests/ui/test_controls_remap_page.gd` (75 checks, ~30 s, Title only): R1 rows and order, locked rows; R2-R6
  capture by keys, Esc / pad button / timeout end it, a key binds at once; R7 clash Cancel / Replace / Swap; R8 a click
  on Cancel vs a captured middle click; R9 Ctrl + F chord and Alt alone; R10 locked key refused; R11 the pad column by
  pad (d-pad, A, Y Swap by A, LT by axis Replace, Start cancels, LB + R3 chord); R12 hold/toggle switch; R13 Default
  and Reset All with confirm; R14 presets; R15 saved per slot; R16 clash probe. Planted faults: a preset with a clash
  is refused naming both actions; a preset with a locked action is refused and changes nothing; a page that does not
  save is caught by the disk probe; a capture that ignores the clash is caught by the clash probe.
- `game/tests/ui/test_controls_remap_journey.gd` (32 checks, ~3 min, LivingValley through the launcher): J1-J3 all 66
  remappable world actions remapped on the Title by arrows, Enter and the new key (one Swap, the rest Replace), no clash
  afterwards, the retired keys (W A S D Space E I M F5, left mouse) act on no world action; J4 New Journey; J5 walk
  (Up), jump (Num 0), strike (Num 5), satchel (B), map (G), talk (Enter, in front of a resident: the body is put
  there by code, as `test_pad_pages` does), quick save (F6) with only the new keys, and each old key does nothing; J6
  sprint switched to Toggle from the pause menu's Settings by keys, then one tap of Num + keeps him sprinting after it
  is let go and a second tap stops it; J8 a pad rebind by pad on the same page (Jump to Y, Swap by A) obeyed in the
  world; J7 a fresh binder reading the prefs folder has slot 0's remap, the toggle pref is on disk, slot 1 has the
  defaults.
- Helper (not a test): `game/tests/ui/controls_remap_common.gd` (events through `Input.parse_input_event`, focus
  walking, the clash and disk probes).

Both tests set `root.content_scale_mode = DISABLED`: on a 0x0 headless root the stretch transform is singular, every
input event logs an `affine_invert` engine error and mouse positions are zeroed (the same quirk `valley_hud.gd` works
around).

## Keys that another action took (2026-12-22)

In the valley Tab opened photo mode and never stepped the spell: photo mode was filed as a debug-only action, so the clash
check, which compares keys within a context, did not see that both were read in the world. Now Tab is the next spell (the
one wanted in a fight) in the valley and the Flagon, and photo mode is a player's action of its own, remappable, under
Looking: `-` and RB + Menu, in the valley, the hamlet and the Flagon (the vault has none; its walk / fly camera is a
developer's tool on the same action). The left-hand presets use neither `-` nor RB + Menu and keep their own next-spell
keys, so they are unchanged.

`test_world_key_receivers` (on foot), `..._below` (in the barrow) and `..._saddle` (mounted) are the same sweep: it fires every remappable world action (67; quick load is left to `test_pad_first_hour`) by itself, then presses its default
key(s) and its pad route, and compares what changed. Nothing else was taken. Exceptions: `steal` and `companion_order`, which no scene
of the valley answers (owner X). With no effect to see: the two lock switches (they need a locked foe); below ground the
horse's call and the war band's four orders (both stay above, by design, and nothing tells the player so); in the saddle the
horse's call. The Flagon, the hamlet and the vault are held by the lint (H05: a debug-only action read in a walked scene without the developer gate).

Saved files: an action a file does not mention gives up a default that one of the file's own keys or buttons already
uses (`InputBinder._defaults_give_way`), so a player who had put something on `-` keeps it and photo mode starts unbound.

## Left / not done

- The pad part's `PadLayerRouter` still sees pad events during pad capture: letting a layer button go alone may also
  fire that button's tap action (harmless in Settings: the world is paused or absent).
- Debug-context actions are not on the page (dev only). The number-pad preset's keys are also the dev render-feature
  keys in debug scenes only.
- Strings are English literals like the rest of Settings (L10N-GAP-2).

## For the PC to photograph (GPU)

1. Title > Settings > Controls: scroll to Key Bindings; the top row (two presets, Reset All) and the Moving group.
2. Press Jump's key button: the "Press a key..." button and the capture prompt under the row.
3. Press E on Move Back: the clash prompt (Swap / Replace / Cancel) with Interact named.
4. Pause menu > Settings > Controls: Sprint's Hold/Toggle switch on Toggle; the pad column with a chord ("LB + R3").
5. Reset All's confirm prompt; a preset's confirm prompt.
