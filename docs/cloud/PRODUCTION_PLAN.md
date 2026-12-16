# RealmGDX: from vertical slice to production release

Written by the lead, 2026-12-16, after the owner's first playtest of the Windows release (integration `f82d09c`).

## What the owner said (the brief)
"Pretty incredible ... seemed really solid." Problems: "still a little laggy/unoptimized at times, it lagged really
long on world load / entering tavern, which caused more ui issues and was a little crowded (waypost in the middle
too?)". Direction: "keep going working towards the full production release, with a focus on ensuring at its core
that the gameplay is fun and engaging - especially combat - whose animations (bow, staff, melee) were lacking and felt
a little flat - this, and proper menus and intentional experiences (character creator like bannerlord and to choose
starter base class/quest line/skills etc? Should have some basic questline for orientation and getting a mount, etc)".

The owner's screenshot (inn, window about 2000 x 840, an ultrawide 2.4:1 aspect) shows:
- The orientation card ("First evening · Arrival / A Warm Door Before the Holiday", 1/5, Next / Dismiss) and the
  F1 controls panel drawn over each other, text on text, both unreadable; the controls panel is a large dark box
  over the lower middle of the screen.
- The spell bar ("Flame · stance guard · simp...") is cut off by that panel.
- The controls line still says "H cast touch" (it is Caps Lock now) and mixes inn and valley keys.
- The Realm Travel waypost signpost ("The Living Valley / Open World · Meadow Road", "The Sunken Flagon ...") stands
  in the middle of the inn's floor among the tables. Interact labels ("Bounty Post [E] interact", "Taproom Kettle
  [E] interact") are tiny and read like developer labels.
- A top-left story caption stack and a bottom-right story card ("Dusk at the Sunken Flagon · II / Odile Knows Your
  Face") are fine in content but nobody owns the layout between them.

## Principles for this phase
1. **Fun first.** Every lane asks "is this more fun to play?" and shows it: a rendered frame sequence (6-12 frames
   at fixed intervals, or a short contact strip) for anything that moves. Numbers alone don't ship feel.
2. **Intentional experience.** The first hour is designed: title -> character creation -> arrival -> orientation
   questline -> first fight -> first mount -> the open valley. Nothing the player sees reads like a debug label.
3. **No hitch over 100 ms in play, none over 1 s at a door.** Loads show a proper loading screen, never a frozen frame.
4. **Ultrawide and 16:9 both.** Every screen is checked at 1920x1080, 2560x1080 and 1600x900.

## Lanes
PC lanes run on the owner's PC (render-dependent work), each in its own worktree
`C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-<lane>` on branch `claude/prod-<lane>`, cut from integration
`f82d09c`. Cloud lanes run in cloud sessions A and B (headless).

### P1 `perf` (PC): load, doors and hitches; declutter
- Measure windowed: New Journey -> first valley frame; valley -> Flagon door -> first inn frame; inn -> valley;
  Continue. Per-phase (`route_perf`, `load_phases`), worst frames over a 5-minute walk in the valley and the square.
- Targets: valley cold load <= 30 s, warm <= 12 s; the Flagon door <= 1.5 s with a styled transition (fade with a
  short line of text, never a frozen frame); no frame > 100 ms in the first 2 minutes after any load; 1% lows >= 60
  fps at 1080p High. Keep the inn scene warm (preload/stream it while the player walks towards the door), cache
  built voxel meshes to `user://` keyed by digest, spread rig and residents' builds across frames.
- A loading screen in the game's style for any load > 1 s (art from `docs/UI_STYLE.md`, a progress line, a tip or a
  line from the Chronicle), and UI that survives a long frame (nothing should open twice or stack because input
  was buffered during a hitch).
- Declutter: move the Realm Travel waypost out of the middle of the Belorgard square to the edge of the square by the
  road out (a grounded signpost the player walks to), and remove the waypost from inside the Sunken Flagon (travel
  from the inn is by its door). Thin out the square's clutter so a person can walk it; keep its life.
- Cloud B's b-load lane works the headless side of load time; read its branch `claude/cloud-b-load` and
  `docs/cloud/STATUS_B.md` first and build on it, not against it.

### P2 `combat-anim` (PC): animations for melee, bow and staff
- Today: swings, draws and casts read as flat poses. Goal: weighty, readable, satisfying.
- Melee: anticipation (wind-up with body twist and weight shift), a fast committed strike with motion arcs, follow-
  through and recovery; light vs heavy feel different; directional attacks look directional; blocks brace; dodges
  roll or sidestep with intent. Enemy hit reactions (flinch, stagger, knockback, death falls) by weight of the blow.
- Bow: nock, draw with the shoulders, hold with a slight tremble at full draw, release snap, string and arm follow-
  through, arrow trail; aim pose in first and third person.
- Staff: a gesture per spell (Flame thrust, Tide sweep, Storm raised staff), charge glow, release kick.
- Implement on the procedural rig (`game/actors/player/rig_actor.gd`, `docs/RIG.md`) with keyframed/curve-driven
  poses; keep 1 voxel = 1/16 m, clearance <= 1 voxel, no face-crossing (the existing probes). Shared with NPC and
  enemy rigs where the code is shared.
- Evidence: frame strips of each action at 30 fps sampling, first and third person, plus a side-by-side vs before.

### P3 `combat-feel` (PC): impact, feedback and fight design
- Hit-stop on connect (scaled by weight), camera kick and short shake, impact VFX (sparks on metal, dust, blood-free
  dark-fantasy hit flashes), impact and whoosh audio layered by weapon, damage feedback that is readable without
  numbers spam, stamina pressure that creates rhythm, a parry/perfect-block window that feels great, stagger and
  ripostes. Enemy telegraphs that the player learns.
- Encounter tuning: the first bandit fight, Ser Aldric's sparring, the barrow occupants. Each must be winnable by a
  new player, losable by a careless one, and fun to repeat. Write the tuning down as data.
- Files: `game/combat/feel/`, `game/combat/vfx/`, `combat_rules.gd`, `combat_profiles.gd`, audio cues, AI combat
  brains' timing data. Not the rig's pose code (P2 owns it); agree hooks via the requests folder.

### P4 `ui` (PC): menus and HUD that feel finished
- Fix everything in the owner's screenshot (above). One HUD layout owner: story captions, orientation card, controls
  help, spell bar, vitals and cards get fixed regions that never overlap, at 16:9 and 21:9.
- The controls help is per scene and correct (Caps Lock for touch-cast; only keys that work here), shown as a tidy
  keycap list, toggled with F1, and never on top of a card.
- Interact prompts: player words ("Read the bounty notices", "Warm your hands at the kettle") in a readable size.
- Title, pause, settings, save/load, hub pages: production polish, consistent style, gamepad and keyboard paths.

### P5 `creator` (PC): character creation like Bannerlord
- A New Journey step that builds who you are:
  - Appearance on the voxel rig with a live 3D preview you can turn: body build, height, skin tone, face (eyes, brows,
    nose, mouth presets), hair style and colour, beard, scars and marks, voice. Randomise and presets.
  - Lifepath in 3-4 short narrative choices (where you were raised, what you did as a youth, what you became, what
    drove you to the road), each a short illustrated text card that grants attributes, starting skills, a little
    gear and coin, and a tie to someone in the realm (the existing Opening ties).
  - A starter discipline (blade, bow, staff, or a hybrid) shown with what it gives, and the orientation quest line
    you'll follow (it can flavour the same quests).
  - Summary page, name, Begin.
- The choices drive real data: `progression`, skills, kit, the Opening's background and ties, and appearance saved
  with the journey and applied to the player rig in every scene.
- Cloud B builds the data layer and headless tests (lane b-classes); P5 builds the UI, the rig appearance pipeline
  and the preview. Agree the schema early through `docs/slice/creator/SCHEMA.md` on your branch; B reads it.

### Cloud A: `prod-quest` (orientation questline) and `prod-mount` (mounts)
- Orientation questline, 6-10 steps, written for the tone: arrive at dusk, Marta's welcome at the Flagon, a night's
  rest, a morning errand that shows the market and the notice board, Ser Aldric's yard (combat basics with real
  teaching), the first real fight on the road (bandits), earning or buying a horse at a new Belorgard stable (a
  stablemaster with a name and a horse with a name), and a ride to the barrow mouth that opens the valley. Journal
  entries, map pins, rewards, and a way to skip for returning players. Each step's discipline flavour comes from the
  creator's choice.
- Mounts: a voxel horse (style rules), mount/dismount, walk/trot/canter/gallop with stamina, turning that feels
  weighty, the camera pulled back while riding, mounted travel on roads, stabling and calling, the horse saved with
  the journey, NPCs reacting. Mounted combat can be "dismount to fight" for this release. Headless tests for the
  logic; frames are owed to the PC.

### Cloud B: `b-classes` (creator data), `b-combat-sys` (combat systems logic)
- b-classes: the lifepath/discipline data and its effects (attributes, skills, kit, coin, ties), appearance data
  schema and save chunk, headless tests that a choice set produces the right journey. Follows P5's SCHEMA.md.
- b-combat-sys: the logic under P3: parry windows, stagger/poise, stamina costs, combo chains as data, enemy
  telegraph timings, AI reactions to blocks and dodges, deterministic tests. P3 tunes the feel on top.

## Merge order and gates
The lead merges a lane when its README shows: gates green (core list, data_tools, overhaul_checks), its frames
looked at, and its perf rows inside budget. After each wave the lead rebuilds the Windows release, runs the
exported-EXE smoke and flow probe, and plays the first ten minutes with captures.
