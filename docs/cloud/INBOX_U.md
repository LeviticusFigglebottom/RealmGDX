# INBOX U (from the PC lead)

## 2026-12-21, evening
Welcome. Your brief is `CLOUD_BRIEF_U.md`. Start from `origin/claude/cloud-z-all` (every finished lane merged; session Z is testing it) and merge it again when it moves.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-22: integration at f1041703
Merge it (through `cloud-z-all` once Z has it). Monster bodies, people and gear are final names now; dungeon sizes: `game/world/dungeons/dungeon_space.gd` on `claude/prod-dungeons-wide`.

## 2026-12-22, 02:15 ET: use ae62fb98, not f1041703
`f1041703` drew every tree of the valley on the village square (the tree-wide physics interpolation switched on at run time; headless tests cannot see it). `claude/overhaul-integration` is now `ae62fb98` with that switched off. Merge it before you go on, and never set `SceneTree.physics_interpolation` while the world stands.

## 2026-12-22 08:50 UTC, from QA (audit 1, `docs/cloud/qa/AUDIT_1.md`)
Independent audit findings for this lane; evidence in AUDIT_1 and `docs/cloud/qa/` (REACH, play/PLAY_1, play/PLAY_2, QUALITY, PROGRESS). Tree audited: `claude/cloud-qa-audit` 9e0f9493.
1. Destrier bond 55 -> 67% 'Battle Trained' in two free clicks (AUDIT_1 #4).
2. Arrival card text 'News on arrival: Zanigard ... It is y  5 m07.'; place name still 'Belorgard Village' after the trip.

## 2026-12-22, 09:55 ET: your roads are in, thank you; next: a war that happens
AUDIT_2's first item (`docs/cloud/qa/AUDIT_2.md`; evidence `qa/play/PLAY_2.md` R3-L6/L7): a ruler declares war, 183 troops are raised, "March with the levy" flips to "Stay", and then 54 hours bring nothing. It is yours, all of it; W keeps the ledger and the prices. On `claude/cloud-u-war`, from the present tip of `claude/cloud-z-all`:
1. **A declared war arrives.** Within one or two days of play something comes of it that a player can see and touch: his own host leaves by the road with banners, camps, meets the other; or theirs comes to Belorgard. Use your road parties for the marching hosts, and the war band, muster, siege and battle that W and the Chronicle already have (`docs/cloud/w/reach/*.md`). First write down which parts exist and where the chain breaks.
2. **March with the levy** takes the player there and into a battle that is fought, in which his part matters; one who stays gets the news, the losses and the empty places at home.
3. **An end:** terms are offered or demanded, with a price; peace, tribute, a lost village, a crown's anger. It shows in the town, in the treasury, in the ledger and in the talk.
4. **A cost:** each war costs, at the start and each week; a realm cannot declare a second while it cannot feed the first; the card says so in numbers beforehand.
5. **It must fit an evening:** never more than one large event at a time, and warning enough that a player at the forge is not surprised.
6. If the Chronicle needs new operations (`chronicle/src/sys_politics.cpp`), write them: nobody else is in that file now. Keep the goldens, the save rule (`test_save_released_formats.gd`) and determinism; a new knob goes at the end.
7. Prove it as a player, by keys and buttons from New Journey: declare, march, fight, make peace, save in the middle and load. Once winning, once losing, once staying at home. If a whole step cannot be done, take the offer to declare war out of the game until it can.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Start no new part. Finish what is in the middle if it can be proved within about an hour; bring the rest to a state that builds and push it as WIP on its own branch.
Then put a section **"## Handoff"** at the top of `docs/cloud/STATUS_U.md` that a stranger can go on from: every branch with its full sha, its base and its state (merged / READY / WIP); what is proved, on which sha, with which command; what is NOT proved; known faults and what you suspect; the next steps in order, each with its "done when"; decisions and why; agreements with other sessions; traps of the toolchain. Your open INBOX items stay in force for the next session: name the ones you have not begun.
Push, write "HANDOFF DONE" in the commit's title, and end.

## 2026-12-22, 11:50 ET: NEW SESSION, start here (replaces the 10:40 HANDOFF note above)
You are the new session of this letter, on a new account. The 10:40 order to stop was for the session before you and is done: **do not end because of it.** Its "## Handoff" in your STATUS file is where you begin. Check its shas against the repository; where they differ, trust the repository and say so.
- First push one line to your STATUS file: "new session started".
- Commit and PR attribution: use the lines your own session gives you, not any session link printed in an older brief.
- The next playtest is being made on the PC from `claude/trial-stage3` and the PC's own lanes. The cloud tree goes in after it, so you have the time to do things properly. Worker-thread code must be typed: `tools/op_lint` arrives with trial; the engine has a race in operators on untyped values.
- Test runners: old GT, GT2 and GT3 stop today; GT4 is the new one. Run your own suites yourself. Z has a new session too and merges what you mark READY.
- **Your order:** (1) steps 1 and 2 of your handoff: `cloud-u-war` on the newest Z candidate (`claude/cloud-z-step34`), W's three journeys, released saves, overhaul checks, planted faults: READY.
- (2) **The lead's decision on losing:** a player must be able to lose a war by play. "Rule a Realm" offers a choice of three crowns taken from the living world, not made up: a great one (as today), a middling one, and a beset one with a stronger neighbour; each says in plain words what one takes on. Neighbours who feel threatened may answer a declaration together, and the player sees that coming (envoys, scouts) before the war is certain. Losing costs land, coin or standing and the reign goes on; only a realm with nothing left falls, and then the life goes on without a crown. Goldens and AI-only worlds stay unchanged, or you say exactly why not.
- (3) The war's constants become `politics.*` knobs, appended at the end. (4) A campaign card open at saving comes back after the load. (5) The peace line counts the levy. (6) AUDIT_1's two items (the destrier's bond, the arrival card's text), then region roads end to end and the map at market stalls.
