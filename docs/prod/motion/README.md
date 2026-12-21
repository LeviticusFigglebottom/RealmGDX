# Motion: everybody walks smoothly

Lane `claude/prod-motion`. The owner, after riding through a town (12-21): "as they would take a step forward, it would
pause and glitch them forward a few steps ... blip forward and backwards."

## What it was

**The people of the outlying settlements stood where the clock said, and their clock ticked twice a second.**
`SettlementCrowd` puts a drawn resident at a pure function of the clock's minute. `ValleyClock` in FOLLOW mode asked the
sky for the time every 0.5 s. So everybody on the street stood still for half a second, legs walking, and then jumped
0.74 to 0.79 m. The probe on the code before this lane: 100 % of their jumps are 0.5 s apart, pauses of 0.50 s.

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
- **`rig/tick_smooth.gd` (TickSmooth)**: bodies on the physics tick are drawn between ticks by the engine's own
  interpolation, switched on for those that ask (RigActor, HorseBody) and nobody else; VoxelRig and CreatureRig blend
  their last two poses to match. Simulation, hit boxes and saves are untouched.
- **The walk** (`RigAnimator._step_legs`, `VoxelRig.walk_legs`): the gait says where each foot is; a foot that stands goes
  back under the body exactly as fast as the body goes on, and the leg is bent to it from wherever posture and load have
  left the hips. Stride grows with the root of the speed and with the leg. Heel, sole, toe; the hip drops over the free
  leg and the trunk leans over the standing one.
- **`rig/walk_style.gd` (WalkStyle)**: how one goes, from age, trade, dress, mood (Belorgard: the PersonStore's) and a
  little of one's own. `RigAnimator.load_k`: a sack shortens the step and bends the back.

## The probe

`tools/motion/motion_probe.gd` records root, hips and feet of any rig as they are drawn, each frame, and counts blips,
pauses, backward steps, pops, stride against speed, and how fast the standing foot moves.

- CI: `tests/motion/test_walk_smooth.gd` (planted faults, then every system at 30, 60 and 144 fps, and with ragged frames).
- Film: `tools/motion/walk_film.gd` (a settlement from a standing camera and from the saddle; Belorgard's square).
- By eye: `tools/motion/gait_sheet.gd` (one stride of nine different people).
