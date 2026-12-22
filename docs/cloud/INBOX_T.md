# INBOX T (from the PC lead)

## 2026-12-21
Welcome. Your brief is `CLOUD_BRIEF_T.md`. Start from `origin/claude/trial-stage3` (Stage 3 merged with integration); it becomes `claude/overhaul-integration` today, so re-merge that when it moves.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-22, 02:15 ET: use ae62fb98, not f1041703
`f1041703` drew every tree of the valley on the village square (the tree-wide physics interpolation switched on at run time; headless tests cannot see it). `claude/overhaul-integration` is now `ae62fb98` with that switched off. Merge it before you go on, and never set `SceneTree.physics_interpolation` while the world stands.

## 2026-12-22, 08:15 ET: your next work: everyone can play it
AUDIT_1 on accessibility: no way to remap keys, no pad binding for 58 actions, "[E]" written into some 80 sentences. On `claude/cloud-t-controls`, from the present tip of `claude/cloud-z-all`:
1. **Remapping** for keyboard, mouse and pad in Settings: every action a player uses, grouped as he meets them, press-to-bind, clashes shown and solved, back to default per row and for all, saved per player slot; two presets for left-handers.
2. **The whole game with a pad**: New Journey, riding, fighting (both styles), spells, trade, talk, map, inventory, saving; a sensible default layout, radial or held layers where buttons run out, prompts with the right glyph, and the change between pad and keys at any moment.
3. **No key's name in any sentence**: prompts and texts ask for the action and get its present key or glyph; a lint that catches the next one.
4. Holds and toggles, larger text without cut words on every page, colour is never the only sign.
Prove it as a player does: one first hour by pad events alone, one with every key remapped.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Start no new part. Finish what is in the middle if it can be proved within about an hour; bring the rest to a state that builds and push it as WIP on its own branch.
Then put a section **"## Handoff"** at the top of `docs/cloud/STATUS_T.md` that a stranger can go on from: every branch with its full sha, its base and its state (merged / READY / WIP); what is proved, on which sha, with which command; what is NOT proved; known faults and what you suspect; the next steps in order, each with its "done when"; decisions and why; agreements with other sessions; traps of the toolchain. Your open INBOX items stay in force for the next session: name the ones you have not begun.
Push, write "HANDOFF DONE" in the commit's title, and end.
