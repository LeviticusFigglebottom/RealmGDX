# Visual overhaul report

The Phase A picture audit: the same contact sheet and the same six gates as [BASELINE.md](BASELINE.md), run again
on the merged game, judged shot by shot by a person. This file is started from a **rehearsal**: every verdict below
is marked with the commit it was seen on. A verdict says PASS only where someone opened the picture or ran the check
on that commit; everything else says "not looked at".

## 1. How it is made

| Step | Command (from the repository root, on the PC) | Output |
|---|---|---|
| Contact sheet | `godot --path game --resolution <w>x<h> --script res://tools/visual_audit/capture_contact_sheet.gd -- out=<dir> res=<w>x<h>` at 1920x1080 and 2560x1080 (and `only=02,03` at 1280x720), High preset, real window | 38 + 38 + 7 PNGs |
| Names and sizes | `python -I -B tools/visual_audit/contact_sheet.py check <dir>` | 56 of 56 present |
| Six gates | `tools/overhaul_checks/run_probes.sh` (or the probes one by one), then `OVERHAUL_CHECKS_STRICT=1 python -I -B tools/overhaul_checks/run_checks.py --probe-dir <dir> --out <dir>/report --strict --require-probes` | `report/summary.md` |
| Judgement | Open every PNG; compare with the "What it must show" column of BASELINE.md section 3 | the tables below |

The rehearsal pictures were written to a temporary folder and deleted after judging; none are committed. The final
audit puts its pictures in `after/` next to `baseline/`.

Machine: the same PC as the baseline (AMD Radeon RX 9070 XT, Vulkan, Forward+). The sheet applies the High preset
itself (a new journey still starts on Medium).

## 2. What changed, by area

From the baseline commit `6fac1e0` to integration `aa8059c2` (merged into `claude/prod-scenes` as `34ba8c93`):

| Area | Lane(s) | What changed that the sheet can see |
|---|---|---|
| Valley world | world, cloud WS2/WS10, first-look | Voxel ground and terraces instead of the smooth heightfield look; voxel canopies; a fuller Belorgard with stalls, bunting and a fountain; three-tier falls; the bridge, mill, fences and roadside scenes along the highroad (road_vignettes now passes); the Sunken Flagon entered by its door. |
| Hero and gear | gear, weapons, people, combat-anim | One voxel body with voxel helm, pauldrons and surcoat (rig_scale passes, no smooth meshes or `Craft_*` overlays left); a stance per weapon; bow draw and staff cast poses; a first-person view model for every kit. |
| Camera and combat | camera, combat-feel, polish | Hero placed lower and smaller in third person; lock-on target bar; telegraph arc over the attacker; block sparks; hit-stop and parry. |
| UI | ui, prod-ui | Pause column with the place name; tabbed settings window (five tabs); one HUD layout authority with a gold compass, vitals and four weapon slots; spell bar; all hub pages pass ui_layout. |
| Scenes | prod-scenes | The hamlet from 5 FPS to full speed under the valley's sky, residents at their trades and in their own clothes; player HUDs in the hamlet and the vault; dual-paraboloid shadows on the pooled lamps (`rendering/light_pool.gd`). |
| Performance | perf | Shipped world caches (first load 49 s to 16-19 s), inn built in steps, stable springs on long frames, 130 m encounter range. |

## 3. Contact sheet verdicts

"Rehearsal, 34ba8c93" means judged from that commit's pictures on 2026-12-17. 1920 and 2560 were both opened; the
1280x720 shots exist for 02 and 03 only.

| Shot | Verdict | Owner of what is left | Why |
|---|---|---|---|
| 01 Title | PASS (rehearsal, 34ba8c93) | world (nit) | A live voxel diorama (well, cottages, stable, cobbled path, flowers) behind a left column of five buttons; Co-op and Credits small at the lower right; no developer items; margins fine at both widths. Nit: the hill behind is a stepped grey-green wall that reads as low detail. |
| 02 Pause and settings | PASS (rehearsal, 34ba8c93) | ui (nits), lead (the town's name) | Pause is a column ("At rest in Draidor"); settings is a tabbed window beside it; every tab legible and nothing clipped at 1280x720, 1920x1080 and 2560x1080 (the controls list scrolls). Nits: the italic hints are about 8 px tall at 720p; the pause names the town "Draidor" while the valley's banner calls it "Belorgard Village" (13a); ruled: the town is Belorgard (first-look fixes the pause), the hamlet is now Halungard. |
| 03 HUD with a bark caption | PASS (rehearsal, 34ba8c93) | ui (nits) | One-line pill at the bottom centre ("MERCHANT  Fine goods, fair weight."); compass, vitals and slots inside the safe frame at all three sizes. Nits: the speaker is a role, not a name (the capture pushes this line itself); the vitals have no numbers and are faint while at rest; on 2560x1080 the HUD sits in the 16:9 band, about 320 px in from each side. |
| 04 Hero turnaround | PASS (rehearsal, 34ba8c93) | gear (nit) | One voxel body, voxel helm, pauldrons and surcoat, feet on the ground, uniform scale (rig_scale passes). Nit: from behind the shield is a thin plank. |
| 05 Sword and shield | PASS (rehearsal, 34ba8c93) | weapons, combat-anim | The shield sits on the forearm in idle and block, nothing passes through the arm or torso in these stills. The swings do clip (gear_clearance, section 4). |
| 06 Two-handed and ranged | FAIL (rehearsal, 34ba8c93) | weapons, combat-anim, camera | Axe, hammer and spear: both hands on the haft, heads in frame (fixed since the baseline). Staff: upright, glowing head, cast readable. The bow fails: idle (06d) it is a small folded shape at the hip that reads as a pick, not a bow; drawn (06f) shows no string or arrow from the side; in play (06g) the camera sits on the hero's helm, which fills the lower third, and the bow is barely seen. |
| 07 Belorgard square | PASS (rehearsal, 34ba8c93) | people (nit) | Timber-framed voxel houses, staffed stalls, bunting, fountain, lamps on posts, nobody floating; the hero is small at the lower centre. Nit: the open middle of the square is empty and nobody is seen sitting in this still. |
| 08 Cottage and Sunken Flagon | PASS (rehearsal, 34ba8c93) | - | Timber frame with depth, plaster, thatch, warm windows, crisp roof lines at golden hour; no loose cubes on the ground. The capture camera stood against a bunting pole; fixed after the rehearsal (5 m from the door, `r5_shot08_flagon_clear_of_pole.png`). |
| 09 Highroad, bridge and mill | PASS (rehearsal, 34ba8c93) | world (nit) | The stone bridge, the watermill with its wheel, fences, a lamp post, a hive stall and a waystone along the road; road_vignettes passes (longest bare stretch 52 m). Nit: the river is a flat sheet. |
| 10 Deepwood | PASS (rehearsal, 34ba8c93) | world (known) | Layered voxel canopies, terraces, flowers and a trail in clean haze, with the place banner. The shrine and the watchtower still cannot share this frame (BASELINE note 3). |
| 11 Live combat | FAIL (rehearsal, 34ba8c93) | combat-feel, camera | 11a: target bar ("Crag Skirmisher, Locked") and the telegraph arc over his head are readable. But the skirmisher stands inside the hero's reach, the two bodies overlap and his shield passes through the hero's sword arm. 11b: the log counts 10-11 spark cubes, yet no spark can be seen at either width; the bar says "Winding up". 11c (first person): his face fills a third of the screen at about a metre and the telegraph arc is hidden behind his head. |
| 12 Safe frame and performance | FAIL (rehearsal, 34ba8c93) | perf | Every HUD cluster is 20 px or more from the edges; 244 draw calls at 1080p and 272 at 2560 (budget 350). The frame rate fails: the capture's own telemetry shows 63.7 FPS average but p99 32.8 ms (about 30 FPS 1% low, "SILVER_30FPS"); the perf probe (section 4) agrees. |
| 13 First-person kits (new since the baseline) | FAIL (rehearsal, 34ba8c93) | weapons | Sword and shield, spear and staff read well and stay in the lower third. The Dane axe's head is edge-on and reads as a sword blade; the bow at rest is one limb; the rondel dagger is a fist with a stub of blade, hard to see at all. |

Not on the sheet and not looked at in this rehearsal: the hamlet, inn and dungeon scenes as a player sees them,
the hub pages, the codex and the wizard (BASELINE section 6).

## 4. Automated gates

`OVERHAUL_CHECKS_STRICT=1`, probes required, on 34ba8c93:

| Gate | Result (rehearsal, 34ba8c93) | Numbers | Owner |
|---|---|---|---|
| rig_scale | PASS | 0 non-uniform character scales (baseline: FAIL, 1.26/1.36/1.26) | - |
| gear_clearance | FAIL | 11 item/bone pairs past the limit, deepest 3.6 voxels: five two-handers into the head in `heavy_swing` frame 7, five into the torso in `light_swing` frames 3-4, the buckler 0.7 into the torso in `heavy_swing` frame 3. 0 smooth meshes, 0 `Craft_*` (baseline: 28 pairs, 15 smooth, 12 overlays) | combat-anim (swing poses), weapons |
| ground_confetti | FAIL | hamlet 16,215 single voxels (tuft, flower, weed, crop) and 261 tiny clusters per 100 m2, unchanged since the baseline; cloud G's ground cover in clumps (claude/project-thread-izc7iu, merging) takes the hamlet to 0. The region's 1,457 single voxels and 167 tiny clusters per 100 m2 are now reported, not gated: RegionBuilder is a read-only reference world no player visits (Lead ruling 2026-12-17; `report_only_targets` in `tools/overhaul_checks/config.json`). The valley passes (0) | world (hamlet, via cloud G) |
| road_vignettes | PASS | 0 of 6 roads fail, longest bare stretch 52 m, 28 roadside scenes over 1,004 m (baseline: 5 of 6 failed, 167 m) | - |
| perf_budget | FAIL | 1920x1080, High, a fixed camera through 8 headings and an overhead pass (540 frames each): valley 78 FPS average, 1% low 35.9, draw calls p50 260 / max 321; hamlet 72 FPS, 1% low 25.0, 203 / 291; inn 77 FPS, 1% low 36.1, 225 / 256. Draw calls are inside the 350 budget everywhere (baseline: 9,281 worst); the 1% lows fail. Measured while two other lanes' windowed Godot runs and three headless test runs shared the PC, so these frame times are not clean: the averages are well under the baseline's 132 FPS in the valley. The hamlet's slow frames bunch at headings 225 and 315 (up to 44 ms) | perf (clean rerun), scenes (the hamlet's slow headings) |
| ui_layout | PASS | 0 rotated text, 0 full-rect surfaces outside the allow list, 0 unbounded autowrap labels, 0 runtime findings (baseline: 11 surfaces, 230 findings) | - |

The perf probe had two faults, fixed in this rehearsal (`game/tests/overhaul_checks/perf_probe.gd`): it wrote the
canvas base size (1600x900) as its resolution although the window is 1920x1080, so the gate refused every run; and
`quality=high` was only a label, so it measured whatever preset the player last chose (Medium on a fresh profile).
It now applies the named preset and records the window's size.

## 5. Still to do before the real audit

- Run the sheet and the gates again on the final integration commit and put the pictures in `after/`.
- Look at the hamlet, inn and dungeon as a player (the sheet is valley only).
- Replace every "rehearsal" mark above with the final commit, and FAIL rows with their fixes or a written waiver.
