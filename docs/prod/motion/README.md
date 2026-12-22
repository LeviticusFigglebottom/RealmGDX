# Motion: everybody walks smoothly

Lane `claude/prod-motion`. The owner, after riding through a town (12-21): "as they would take a step forward, it would
pause and glitch them forward a few steps ... blip forward and backwards."

## What it was

**The people of the outlying settlements stood where the clock said, and their clock ticked twice a second.**
`SettlementCrowd` puts a drawn resident at a pure function of the clock's minute. `ValleyClock` in FOLLOW mode asked the
sky for the time every 0.5 s. So everybody on the street stood still for half a second, legs walking, and then jumped
0.74 to 0.79 m. The probe on the code before this lane shows just that: pauses of up to 0.50 s, then the jump.

Found on the way, by the probe or by reading, and fixed too:

| who | fault |
|---|---|
| hamlet residents, 10 m and more | the body was moved only when it was posed: 20, 15 or 5 times a second |
| hamlet residents near the player | a set speed until within 14 cm of their place in the day, then none: stop and go along the road |
| Belorgard's residents | set down on each waypoint from up to 18 cm (a seat: 45 cm); turned corners on the spot |
| tax collectors, refugees past 45 m | posed in 1 of 3 tenths of a second, with only one frame's time |
| war band behind its leader | a set speed until within 35 cm of their place, then none |
| fighters circling or backing | legs played a walk forward whatever way the body went |
| road people | carried by their group: swung round it at every bend, slid to a wayside stop |
| the bucket crew | moved by the matter simulation's steps |
| the hero, horses, the inn's people | moved on the 60 Hz physics tick and drawn as they stood: uneven at 144 fps |
| everybody | the standing foot was not planted: a sine swing under a body that moves evenly |

## How it works now

- **`ai/path_walk.gd` (PathWalk)**: a planned walk in metres. The pace eases off the mark and into the stop, corners are
  rounded, `turn()` turns a body as a person turns. Belorgard, the settlements and the arrivals walk with it.
- **`ai/step_aside.gd` (StepAside)**: room for others as an offset laid over one's own walk. Walkers pass on the right,
  standers give a player a pace, everybody gets off the line of a rider.
- **Settlements**: whoever is drawn walks the clock's route on their own legs, up to a quarter quicker, or slower down to
  a stop, to keep to the clock. A clock that ticks, stops or is changed no longer moves anybody by itself.
- **`ValleyClock`** asks its source every step and takes the source's rate as `time_scale`, so a walk timed on the clock
  is a walking pace at every day length.
- **Hamlet**: bodies are still stepped seldom far off (the cost rule stands), the figure on them is drawn every frame on
  the way from its last step to this one (`HamletNpcActor.draw_between`).
- **`rig/tick_smooth.gd` (TickSmooth)**: bodies on the physics tick (RigActor, HorseBody) are drawn between ticks. Only the picture is
  moved, in the rendering server, just before each draw; nodes, hit boxes and saves know nothing of it. Never through
  `SceneTree.physics_interpolation`: that is one switch for the whole tree, and what was put up but not drawn yet when it is
  thrown (MultiMeshes filled per instance, lamps) is lost in the picture (`tests/motion/test_tree_switch.gd`).
- **The walk** (`RigAnimator._step_legs`, `VoxelRig.walk_legs`): the gait says where each foot is; a foot that stands goes
  back under the body exactly as fast as the body goes on, and the leg is bent to it from wherever posture and load have
  left the hips. Stride grows with the root of the speed and with the leg. Heel, sole, toe; the hip drops over the free
  leg and the trunk leans over the standing one.
- **`rig/walk_style.gd` (WalkStyle)**: how one goes, from age, trade, dress, mood (Belorgard: the PersonStore's) and a
  little of one's own. `RigAnimator.load_k`: a sack shortens the step and bends the back.

## The numbers

The same probe on the code before this lane and on this one. A blip is a frame that moves a body more than 1.6 times as far
as its legs walk; a pause is a frame that moves it less than a third as far.

| where | before | after |
|---|---|---|
| real game, 1080p Vulkan, riding through hamlet_3 (208 / 221 s of walking) | 418 blips, 12,087 pause frames, worst jump 0.76 m, foot slide 1.84 | 0 blips, 0 pauses, slide 0.24 |
| the same street from a standing camera | 48 blips, 1,824 pause frames | 0, 0 |
| hamlet scene, 6-18 m, 60 fps (about 185 s) | 2,198 blips, 4,427 pause frames | 0 blips, 17 pause frames |
| hamlet scene, 18-33 m, 60 fps (142 s) | 2,490 blips, 6,009 pause frames, 925 pops | 0 blips, 7 pause frames, 0 pops |
| hamlet scene, 6-18 m, 144 fps | 2,353 blips, 20,953 pause frames | 0 blips, 504 pause frames (longest 0.03 s) |
| a body on the physics tick, 144 fps | 551 pause frames, jitter 1.18 | 0, 0.01 |
| standing foot against the body's speed, near | 0.9 to 1.1 (it skated) | 0.00 to 0.17 |

Cost (`test_ai_round_three`, headless, shared PC, both versions one after the other in one slot): the AI director's tick
2.80 to 3.32 ms on the mean, 5.05 to 5.48 at p95; its worst tick 86 to 27 ms (the first routes no longer ask every pair of
street corners in one frame, `TownNav.warm`). R3-PERF-02's budget (p95 4 ms) and test_valley_mounts' PERF row (100 us) fail
on this loaded PC before this lane as well.

Pictures: `frames/before_street.jpg` and `frames/after_street.jpg` (12 frames a second, a standing camera: before, she
stands for some frames and is then a pace further), `frames/after_gaits.jpg` (man, old woman, boy, watchman, priest, a sad
and a glad woman, a run; one stride each).

## Decisions

- Drawn settlement people may be up to a pace or two off the clock's place; everybody not drawn, saves and `roster_at` stay a
  pure function of the clock.
- Past 60 m the legs are posed with the body, about 12 times a second: the probe reports feet there and does not gate them.
- Hamlet residents behind the player's back are still stepped once a second (cost rule); the probe leaves them out.
- The people lane's `VoxelRig.set_pose_at` (trunk and legs only) must keep the `step_w` / `step_r` / `step_l` keys when it
  merges, or the far hamlet residents fall back to the old swing.
- Robes and dresses take shorter steps; a long stride still shows the leg inside a split skirt.

## The probe

`tools/motion/motion_probe.gd` records root, hips and feet of any rig as they are drawn, each frame, and counts blips,
pauses, backward steps, pops, stride against speed, and how fast the standing foot moves.

- CI: `tests/motion/test_walk_smooth.gd` (planted faults, then every system at 30, 60 and 144 fps, and with ragged frames).
- Film: `tools/motion/walk_film.gd` (a settlement from a standing camera and from the saddle; Belorgard's square).
- By eye: `tools/motion/gait_sheet.gd` (one stride of nine different people).
