# Six whole dungeons laid out by hand (INBOX_DB 2026-12-22 12:35 and 12:45 ET)

The planner fills most mouths of a region. Six dungeons are laid out by hand, room by room, on the same system: one
document each in `data/themes/fantasy/dungeons/handmade/<id>.json`, turned into the planner's own plan format. Building,
lints, puzzle solver, furnishing, secrets, loot, judge, bosses, save and lights read them like any other plan. There is no
second engine.

| id | name | kind | size | tier | levels | rooms | boss | relic |
|---|---|---|---|---|---|---|---|---|
| `borrowed_supper` | The Borrowed Supper | fey_hollow | den | 1 | 1 | 6 | thorn_queen | The Lender's Spoon |
| `widows_light` | The Widow's Light | smugglers_cove | hold | 2 | 2 | 14 | smuggler_queen | The Widow's Lens |
| `house_that_counts` | The House That Counts Its Dead | crypt | hold | 2 | 2 | 14 | house_founder | The Founder's Signet |
| `last_shift` | Last Shift at Karrow Deep | delve_hold | delve | 3 | 3 | 22 | forge_thrall | The Shift-Whistle of Karrow |
| `tower_downward` | The Tower Built Downward | spire | delve | 4 | 4 | 29 | bone_lich | The Unread Page |
| `drowned_choir` | The Drowned Choir | sunken_temple | deep delve | 5 | 5 | 37 | bog_hag | The Cantor's Bell |

## How it works

- `game/world/dungeons/site/site_preset.gd` (`SitePreset`): `plan(record, ...)` reads the document named by the record's
  `preset` and returns the plan. `SiteDungeonPlanner.plan` asks it first, in one branch; a record without a preset, or
  with one the theme lacks, is planned as before (same digest, test P5b). Pure, typed, safe on a worker (test P5a).
- The author fixes: rooms (place, half size, floor, ceiling, shape, role, purpose, own label), ways (sides, offsets,
  corners, width), locks, keys and levers, hidden doors, puzzles down to their layout and answer, set pieces, views, packs,
  the boss, traps, rewards, notes, clues and every word. The seed of the site only draws the dressing.
- Three things are new in a level, and every reader treats them as data:
  - `views`: an opening one room is seen through from another. `well`: a shaft in the floor with a kerb and a grate;
    a way that crosses it lower down goes over on a plank deck. `window`: a barred hole through the rock with a sill.
    Built by `SiteDungeonBuilder._view`.
  - `entries`: rooms a stair sets you down in beside the level's own entry. Level 0 holds both the beginning and the end;
    the levels between are the way round. The walk lint and the clue check start from them as well.
  - `steps` on a room, `{"side": "e", "rise": 32}`: it is come down into. From the edge of the floor that is fought on (102
    from the middle) treads 6 deep and 4 high rise to that wall over the room's whole width, then a landing to the wall. A way
    in that wall ends at their head, so the room before it stands `rise` higher. Nothing is set on them or at their foot.
    Built by `SiteDungeonBuilder._lay_steps`. The room must be long enough: half length = 102 + 6 x (risers - 1) + a landing
    of 20 or more.
  - `name` on a room: the author's name for it, used by documents, tests and the drawings below.
- In these dungeons a lever or key held by a puzzle is given by solving it. Taking the lever without the puzzle is refused
  ("It will not move. The mechanism in this room holds it."). Forcing, skill, magic and the priced skip still work.
- Relics are `uniques` rows of `loot.json` with `laid_in: <id>`. The boss hoard of that dungeon gives it first; no
  generated dungeon can roll it. It goes through `SiteLootGrant` and the ItemLedger like every find.

- `stores` leaves a few things for whoever reaches a level first, under every delve setting, with the setting's own supplies
  (`DelveLive.on_level`).

### How one is written
Write the document, add its id to `handmade/index.json`, then
`godot --headless --path game --script res://world/dungeons/tools/preset_check.gd -- --ids=<id> --draw`. It draws each level
and names every fault. `--lint` leaves out the voxels, `--seeds=7:taiga,55:deepwood` proves other dressings.
Coordinates are voxels, 16 to the metre: x to the east, z to the south, floors at multiples of 4.

### The last way down

Four of the six stories go down, and their last way does too: one comes out on a landing over the boss's floor, sees the boss
from above, and goes down steps that belong to the room. The Borrowed Supper and the Widow's Light stay level.

| dungeon | boss's room (half, floor to roof) | way in | down | risers x tread | clear width of the way down | least height over the steps | clear disc |
|---|---|---|---|---|---|---|---|
| `tower_downward` | round 168 x 116, 76 | east, 52 wide | 32 (2.0 m) | 8 x 6 | 52 | 44 | 114 |
| `last_shift` | hall 164 x 114, 72 (its vault goes up to 94) | east, 56 wide | 32 (2.0 m) | 8 x 6 | 57 | 59 | 109 |
| `drowned_choir` | round 170 x 118, 80 | west, 60 wide | 36 (2.25 m) | 9 x 6 | 60 | 44 | 110 |
| `house_that_counts` | square 156 x 112, 76 | east, 52 wide | 24 (1.5 m) | 6 x 6 | 53 | 52 | 112 |

Voxels, seed 4242, after dressing. The steps themselves run the whole width of the room (the width in the table is the strip
before the door). That is on purpose: a boss walks straight at a hero, so a narrow flight with open sides would leave him stuck
under its edge. The rooms grew along one axis only (they were 112 to 118 half); the middle, the well over it and the disc are
where they were. What lies above went up with them: the Tower's galleries stand at 132 (were 120), the Choir's gallery at 120
(was 112), the House's chapel at 120 (was 104).

## Where they stand and who speaks of them

`SitePreset.choose` runs over the region's entrances in slot order (`SiteDungeonRoster.from_region_plan`). A preset fits an
entrance by the entrance's POI, the depth the world gave the site and what the nearest settlement's own reasons are
(`near_reasons`). A draw on the site's own seed decides: 45 to 50 in a hundred, 35 more where the settlement's reason is the
story's. It stands at the first entrance that takes it and never twice. A choice never depends on a later site, so slots and
earlier dungeons stay put. The region plan is not touched: its digest is the same (test P6a). Generated dungeons fill the rest.

| id | entrances | site depth |
|---|---|---|
| `borrowed_supper` | cave mouth, sinkhole, fairy ring, giant tree, witch hut, mushroom hollow | 1-2 |
| `widows_light` | smugglers' cove, wreckers' light, sinkhole, cave mouth, waterfall grotto, drowned village | 1-3 |
| `house_that_counts` | haunted manor, crypt, mausoleum row, ossuary, buried city | 1-3 |
| `last_shift` | abandoned mine, tor, hillfort, cliff dwellings, obsidian quarry | 2 and deeper |
| `tower_downward` | ruined tower, necromancer tower, resonance spire | 2 and deeper |
| `drowned_choir` | sunken temple, overgrown ziggurat, drowned village, oracle cave, sinkhole, buried city | 2 and deeper |

The preset brings its own tier. A region only draws depths 1 to 3, so the tier 4 and 5 dungeons stand at its deepest
mouths. The town and the mouth say how dangerous that is, as they do for any place (`DelveDanger`).

The people of the nearest settlement speak of it: `DelveLive.seed_rumours` gives the author's three lines and the usual
reading of size and danger. Until this player has heard of it, taken its errand or stood in it, it is on no list, not in the
atlas count, and no chart points at it (`SitePreset.known`). What he has heard is saved with his charts.

**To stand in one at once:** New Journey, seed 1, region on. The haunted manor's mouth (dungeon slot 1) is the House That
Counts Its Dead; `test_db_kinds_e2e` goes in by the mouth's key and reads its name in the prompt. The other two mouths of
that valley are generated. Over eight made regions of the test (24 mouths) 8 dungeons were hand-made: the House three times,
Karrow three, the Tower two. The Supper and the Widow's Light need a cave mouth or a sinkhole, the Choir a sunken temple,
a ziggurat, a sinkhole or a buried city; those stand in other lands than the ones round these towns.

## The six

### 1. The Borrowed Supper (`borrowed_supper`)

One place is laid at a table for somebody who has not come, and everything in the hollow is on loan. From the root stair you look down through a barred gap onto the feast hall and who sits in it. The way runs round the outside of the hall, falling a little at each turn, and comes back under the gap, where there is now a door.

**Way:** root stair, pantry of pegs, dancing ring, waiting table, feast hall; a door of root goes from the hall up to the stair.

**Puzzles:**
- **The four pegs** (pantry, `ancestor_bones`): hang four borrowed things on their owners' pegs. The child's list by the pegs says whose is whose. 2 swaps. Opens the root curtain to the ring.
- **The toast** (table, `bell_chime`): sit in the four chairs in the order of the toast. The verse is in the dancing ring. 4 moves. Opens the thorn door to the hall. The fifth place has no chair.

**Secrets:**
- **The borrowed bed** (west of the pantry): a draught and a smell of clean linen; a laundry mark in the stair says where.

**Relic:** The Lender's Spoon: a meal feeds its owner half as much again (`feeds`, read where a meal is eaten).

**Boss and room:** The thorn queen stands in the round feast hall under her thorn chair, the laid table at the edge. She calls children from the roots at 60 in a hundred and puts out the light at 30. The other way than the sword is her riddle.

**Spoken in the nearest settlement:**
- "They lay a table under the hill near (the town), and one place is always kept. My aunt says it is for whoever is fool enough to sit."
- "My kettle went in the night. No lock broken, no step on the stair. It is hanging in the hollow, I would swear to it, and so is the miller's coat."
- "If you must go down to the Borrowed Supper, give back before you take, and drink in the right order: the moon first."

```
Level 0, the hollow:

       dddddddd
eeeeee d      d              cccccccccccc
e E  e?d  D   d......'!......c          c
eeeeee d      d              c    C     c...
       dddddddd              c          c  .
        .     bbbbbbbbbbbbbbbc          c  .
        '     b             bcccccccccccc  .
   ffffffff   b             b      .       .
   f      f   b      B      b      '       '
   f  F   ######            b      .       .
   f      f   b             b      .       .
   ffffffff   b             baaaaaaaaaaaa  .
      .....>''bbbbbbbbbbbbbbba          a  .
                  .          a    A     a  .
                  .          a          a...
                  ......!....a          a
                             aaaaaaaaaaaa


  A seats (floor 24, set_piece); B hall (floor 24, boss); C ring (floor 32); D pegs (floor 44, key); E bower (floor 44, secret); F stair (floor 56, entrance)
```

### 2. The Widow's Light (`widows_light`)

A false beacon wrecked ships, and the last wreck hangs in its cradle over the water. From the sea door you see her lit stern across the basin; the Widow is behind it. The way goes round the basin, up a stair into the beacon above, and down the wreck's rigging.

**Way:** sea door, wreckers' store, sluice quay, beacon stair; above: lamp stair, loft, keeper's room, false beacon, head of the rigging; down again: foot of the rigging, the wreck; the Widow's boat back to the sea door.

**Puzzles:**
- **The tide mark** (quay, `sluice_pools`): bring the tank of five to four hands with a tank of three. 6 moves. Lowers the drowned passage to the beacon stair and floats the wreck.
- **The harbour signal** (beacon, `lever_bank`): open, shut, open, open. The keeper's log in the room before tells it, and so do people in town. 4 moves. Lifts the gate to the rigging.

**Secrets:**
- **The drowned crews' chests** (north of the basin): an arc scored in the floor; a barrel lid in the store names the wall.

**Relic:** The Widow's Lens: in any place below it tells of a hidden way on the level (the lantern's hook, with its own words).

**Boss and room:** The smuggler queen fights in the wreck's berth. The water comes in at 60 in a hundred, her crew at 30. She can be bargained with for a cut.

**Spoken in the nearest settlement:**
- "There is a second light, a false one, and it is a widow keeps it. She lost a husband to the dark and has been sharing it out since."
- "The Annet never went down, whatever they tell you in (the town). She hangs in a cave with her stern lamp lit, and somebody lives in her."
- "If you find the Widow's Light, the true harbour signal is open, shut, open, open. My father taught me it. I never thought I would pass it to a stranger."

```
Level 0, the basin:

                     ddddddd            ffffffff
                     d  D  d            f  F   f
                     d     d            f      f
                     ddddddd            ffffffff
               ccccccccccccccccccc  ggggggggggggggg
               c                 c  g             g
  hhhhhhhh     c                 c  g             g
  h      h     c                 c  g      G      g
  h  H   #######        C        #####            g
  h      h     c                 c  g             g
  hhhhhhhh     c                 c  g             g
     '         c                 c  ggggggggggggggg
     .         ccccccccccccccccccc
     .                .     .
   aaaaaaaaaa       bbbbbbbbbbb
   a        a       b         b      eeeeeeee
   a   A    a.......b    B    b      e      e
   a        a       b         b===!==e  E   e
   a        a.......b         b      e      e
   aaaaaaaaaa       bbbbbbbbbbb      eeeeeeee


  A store (floor 24); B quay (floor 24, lever); C basin (floor 24, hall); D net_hole (floor 24, secret); E rope_stair (floor 24, stair_up); F rig_foot (floor 24, stair_up); G wreck (floor 24, boss); H sea_door (floor 40, entrance)
Level 1, the beacon:

               ccccccccccc        ffffffffffff
   dddddddd    c         c        f          f
   d  D   d    c    C    c        f    F     f
   d      d....c         c...'!...f          f
   dddddddd    c         c        f          f
               ccccccccccc        ffffffffffff
                  .    .                .
                  .    .                '
                  .    .                !
                  .    .                .
  aaaaaaaa     bbbbbbbbbbb          eeeeeeee
  a      a     b         b          e      e
  a  A   a.....b    B    b          e  E   e
  a      a     b         b          e      e
  aaaaaaaa     bbbbbbbbbbb          eeeeeeee


  A lamp_foot (floor 24, stair_down); B loft (floor 24, key); C keeper (floor 24); D take (floor 24, reward); E rigging (floor 24, stair_down); F beacon (floor 40, set_piece)
```

### 3. The House That Counts Its Dead (`house_that_counts`)

A roll of names read aloud by nobody, always one short. Through a grating in the chapel floor you see the founder's tomb and its lamp straight below. The way goes down one flank of the family, across the court of bells, and along the other.

**Way:** chapel, sexton's stair; below: elder stair, elder line, shelves of names, court of bells, younger line, the four who swore, younger stair; down again: last stair, tomb; the bier hoist up to the chapel.

**Puzzles:**
- **The bells of the house** (court, `bell_chime`): ring five named bells in the order they died. The roll is cut in the elder line. 5 moves. Lifts the bronze gate to the younger line.
- **The broken oath** (the four, `star_dials`): turn four stone hands back to the book; one drags the next. The shelves of names tell it. 5 moves. Breaks the seal on the tomb below.

**Secrets:**
- **The empty niche** (north of the last stair): a height mark level with your eyes, with this year's date.
- **The child's room** (east of the elder line): a cold draught at a child's height; chalk letters on the elder stair.

**Relic:** The Founder's Signet: the lesser dead (skeletons, revenants, ghosts, ghouls) notice its owner at a third of their distance (`quiet`, through `DelveWits`).

**Boss and room:** The founder stands before his own tomb, under the grating you looked through. Wards rise at 60 in a hundred, the household comes at 30. He lies down again if you give back what was taken.

**Spoken in the nearest settlement:**
- "Stand in the chapel of the House That Counts and look down through the floor. That is the founder's lamp. Nobody trims it."
- "They count themselves at night in that house near (the town). My brother heard them get to the end and start again, slower, as if they had missed somebody."
- "If the founder of that house gets up, it is because you took something of his. Put it back and he will lie down. That is what my grandmother said, and she worked there."

```
Level 0, the chapel:


                                cccccc
                                c C  c
              ddddddddd         cccccc
   eeeeeeeeaaadaaaaaaadaaaaaa      .
   e  E  ae...d   D   d     a      ?
   e     ae   d       d     a  bbbbbbbb
   eeeeeeee   d  ###  d     a  b      b
         a    ddddddddd     a!.b  B   b
         a                  a  b      b
         a                  a  bbbbbbbb
         aaaaaaaaaaaaaaaaaaaa

  A tomb (floor 24, boss); B ante (floor 48, stair_up); C heir (floor 48, secret); D chapel (floor 120, entrance); E lodge (floor 120, stair_down)
Level 1, the family vaults:

   hhhhhhhh                                 iiiiiiii
   h  H   h                                 i  I   i
   h      h                                 i      i
   hhhhhhhh                                 iiiiiiii
      '                                         .
      .                                         '
  eeeeeeeeee         cccccccccccc          ggggggggggg
  e        e  fffff  c          c          g         g
  e   E    e.?f F f  c    C     c          g    G    g
  e        e  fffff  c          c          g         g
  e        e         c          c          g         g
  eeeeeeeeee         cccccccccccc          ggggggggggg
    '    '                .                  .    .
    .    .                .                  '    '
  aaaaaaaaaa       bbbbbbbbbbbbbbbb        dddddddddd
  a        a       b              b        d        d
  a   A    a.......b      B       b...!....d   D    d
  a        a       b              b        d        d
  aaaaaaaaaa       b              b        dddddddddd
                   bbbbbbbbbbbbbbbb

  A loculi (floor 24); B court (floor 24, set_piece); C embalm (floor 24, reward); D younger (floor 24); E elders (floor 40); F child (floor 40, secret); G effigies (floor 40, lever); H elder_stair (floor 56, stair_up); I younger_stair (floor 56, stair_down)
```

### 4. Last Shift at Karrow Deep (`last_shift`)

A forge is still being worked, by something on a chain, for masters gone two hundred years. From the gatehouse the great shaft drops past the windlass hall to the red mouth of the forge. The way down leaves the shaft, comes back to it halfway, leaves it again, and ends at the bottom of it.

**Way:** gatehouse, watch hall, shift stair; brewhall deep: third shift's hall, tally room, brewhall, bellows, chain room; the windlass hall on the shaft; smelters: smelter, wall of names, a bridge, casting floor; the forge door, the forge; the ore lift up the shaft to the gate.

**Puzzles:**
- **The three valves** (bellows, `water_channels`): turn three valves so the heat reaches the gate ram. The order is stamped on the pipe. 6 moves. Lifts the gate behind the chain room.
- **The last tally** (windlass, `counterweight_scales`): nine and seven went down, four and two came up. Weigh the ten still below. The tally book is in the tally room. 4 moves. Unbars the forge door at the foot of the shaft.

**Secrets:**
- **The tally-master's hide** (north of the watch hall): boot marks that go up to a wall and do not come back.
- **The brewer's bolt hole** (south of the bellows): a draught that smells of beer; a drawing in the hall.

**Relic:** The Shift-Whistle of Karrow: one note, and a door barred from the other side opens (the grapnel's hook, with its own words).

**Boss and room:** The forge thrall, a hill troll on a chain, at the great forge. The fire wakes at 60 in a hundred, the roof falls at 30. You can strike the chain instead of him.

**Spoken in the nearest settlement:**
- "You can hear it on still nights near (the town): one hammer, very slow. My grandfather heard it too, and it was one hammer then."
- "There were ten left below at Karrow Deep when they shut the gate. The tally says so. Nobody in (the town) likes to be asked about the tally."
- "What works the forge at Karrow is on a chain. A thing on a chain is not always your enemy, that is all I will say."

```
Level 0, the great shaft:
    gggggg
    g G  g
    gggggg
  eeeeeeeeee   ddddddddddd
  e        e...d         d
  e   E   aeaaadaaaaDaaaadaaaaacccccccccc
  e       ae   d         d    ac        c
  e       ae...d   #############   C    c
  eeeeeeeeee   ddddddddddd    ac        c
      .   a                   acccccccccc
   ffffffff                   a.!bbbbbbbbb
   f  F   f                   a  b   B   b
   f      faaaaaaaaaaaaaaaaaaaa  b       b
   ffffffff                      bbbbbbbbb


  A forge (floor 24, boss); B ante (floor 56, stair_up); C windlass (floor 104, lever); D gate (floor 168, entrance); E guard (floor 168); F gate_stair (floor 168, stair_down); G mark (floor 168, secret)
Level 1, the brewhall deep:

                  gggggggggggggggg         hhhhhhhhhhh
  iiiiiiii        g              g         h         h
  i  I   i''...   g      G       g         h    H    h
  i      i    ....g              g.........h         h
  iiiiiiii        g              g         h         h
                  gggggggggggggggg         hhhhhhhhhhh
                       '    '
                       .    .
    bbbbbbbbbbb      aaaaaaaaaaa          dddddddddddd
    b         b      a         a          d          d  eeeeee
    b    B    b......a    A    a.....!....d    D     d..e E  e
    b         b      a         a          d          d  eeeeee
    bbbbbbbbbbb      a         a          d          d
         .           aaaaaaaaaaa          dddddddddddd
         ?                                      !
         .                                      .
      ccccccc                               ffffffff
      c  C  c                               f  F   f
      ccccccc                               f      f
                                            ffffffff

  A brew (floor 24); B bellows (floor 24, lever); C store (floor 24, secret); D chain (floor 24); E vault (floor 24, reward); F chain_stair (floor 24, stair_down); G hall (floor 40, hall); H tally (floor 40, key); I brew_stair (floor 56, stair_up)
Level 2, the smelters:

                cccccccccccc              eeeeeeee
                c          c              e      e
                c    C     c              e  E   e
                c          c              e      e
                cccccccccccc              eeeeeeee
                   .    .                    .
                   .    .                    .
                bbbbbbbbbbbb          ddddddddddddddd
  ffffffff      b          b          d             d
  f      f      b          b          d             d
  f  F   f..''..b    B     b====!=====d      D      d
  f      f      b          b          d             d
  ffffffff      b          b          d             d
                bbbbbbbbbbbb          ddddddddddddddd
                                           '   '
                                           .   .
                                         aaaaaaaaa
                                         a   A   a
                                         a       a
                                         aaaaaaaaa


  A forge_stair (floor 24, stair_down); B smelter (floor 40); C names (floor 40, lever); D casting (floor 40, set_piece); E pay (floor 40, reward); F smelt_stair (floor 56, stair_up)
```

### 5. The Tower Built Downward (`tower_downward`)

A wizard's tower sunk point first. The first room looks down the open well, past a bridge, onto one lamp and a reader who does not look up. You climb down through the storeys, come back to the well halfway, and cross the bridge you saw from above.

**Way:** the top that is the door, first turn; storey of books: turning hall with library and workroom either side; west gallery, the bridge over the well, east gallery; storey of stars: a ring of four rooms round the lens store; storey of mirrors: calling room, circle, five mirrors; last turn, reading room; the warden's rope up the well.

**Puzzles:**
- **The bridge stars** (orrery, `star_dials`): three rings, each dragging the next inward; bring the stars over the bridges. The observatory chart and a line on the gallery rail tell it. 5 moves.
- **The five mirrors** (`mirror_beam`): five mirrors, each touched once, out by the second stone of the south wall and down the well. 5 moves. Cracks the seal on the reading room.

**Secrets:**
- **The room between two storeys** (south of the west gallery): a brick with a number on its back.
- **The room of failed pages** (east of the workroom): cold air and wet paper.
- **The shut eye** (east of the circle): fresh scrapes; a painted ceiling points at the wall.

**Relic:** The Unread Page: once in each place it opens a key lock without its key (the key ring's hook, with its own words).

**Boss and room:** The lich in the round reading room at the foot of the well, light on her page. Ward anchors at 60 in a hundred, falling stone at 30. She can be bargained with by one who knows her name.

**Spoken in the nearest settlement:**
- "There is a door near (the town) with nothing behind it. Open it and you are at the top of a tower that goes the wrong way."
- "Look down the well of that tower and you will see a lamp and somebody reading. My father looked for an hour. Nobody turned the page."
- "The woman at the bottom of the Tower Built Downward made a bargain with her book. She can be bargained with as well, they say, if you know her name."

```
Level 0, the well:

             fffffffffff
   gggggggg  f         f
   g  G   g  f         f
  cgccccccgc.f    F    f  eeeeeeeeee
  cggggggggcafaaaaaaaaafaaeaaa     e
  c   C a  c.f.........f..e  aE    e
  c     a  c f  ###### f  e  a  bbbebbbb
  cccccccccc fffffffffff  eeeeeeeeee   b
      ? a                    a!.b  B   b
   ddddddd                   a  b      b
   d  D ad                   a  bbbbbbbb
   dddddddaaaaaaaaaaaaaaaaaaaa


  A sanctum (floor 24, boss); B ante (floor 56, stair_up); C west (floor 132); D study (floor 132, secret); E east (floor 132); F vestibule (floor 200, entrance); G first_turn (floor 200, stair_down)
Level 1, the storey of books:
   eeeeeeeeee
   e        e         bbbbbbbb
   e   E    e         b  B   b
   e        e         b      b
   eeeeeeeeee         bbbbbbbb
        .                 .
        .                 .
  dddddddddddd      cccccccccccc       fffffffffff
  d          d      c          c       f         f
  d    D     d......c          c.......f    F    f   ggggg
  d          d      c    C     c       f         f.?.g G g
  d          d......c          c.......f         f   ggggg
  dddddddddddd      c          c       fffffffffff
                    cccccccccccc            .
                          !                 .
                          .                 .
                      aaaaaaaa           hhhhhhh
                      a  A   a           h  H  h
                      a      a           h     h
                      aaaaaaaa           hhhhhhh


  A gallery_stair (floor 24, stair_down); B book_stair (floor 40, stair_up); C hub (floor 40, hall); D library (floor 40); E pupil (floor 40, key); F lab (floor 40); G still (floor 40, secret); H cache (floor 40, reward)
Level 2, the storey of stars:
                 bbbbbbbbbbbb
                 b          b
                 b    B     b
     ......''....b          b...............
     .           b          b              .
     .           bbbbbbbbbbbb              .
     .                 .                   .
     .                 .            eeeeeeeeeeeeee
  ffffffff         dddddddd         e            e  aaaaaaaa
  f      f         d      d         e            e  a      a
  f  F   f         d  D   d         e     E      e'!a  A   a
  f      f         d      d         e            e  a      a
  ffffffff         dddddddd         e            e  aaaaaaaa
     .                              eeeeeeeeeeeeee
     .           cccccccccccc              .
     .           c          c              .
     .           c    C     c              .
     ......''....c          c...............
                 c          c
                 cccccccccccc

  A star_out (floor 24, stair_down); B glass (floor 40); C beds (floor 40); D lens (floor 40, reward); E orrery (floor 40, set_piece); F star_stair (floor 56, stair_up)
Level 3, the storey of mirrors:
               dddddddddddd      ffffffffffff
  hhhhhhhh     d          d      f          f
  h      h     d          d......f          f  gggggg
  h  H   h.''..d    D     d      f    F     f.?g G  g
  h      h     d          d......f          f  gggggg
  hhhhhhhh     d          d      f          f
               dddddddddddd      ffffffffffff
                     .                .
                  eeeeeee             .
                  e  E  e        aaaaaaaaaaaa
                  e     e        a          a  bbbbbbb
                  eeeeeee        a    A     a..b  B  b
                                 a          a  b     b
                                 a          a  bbbbbbb
                                 aaaaaaaaaaaa
                                      .
                                      .
                                   cccccccc
                                   c  C   c
                                   c      c
                                   cccccccc

  A mirrors (floor 24, lever); B burnt (floor 24, reward); C mirror_stair (floor 24, stair_down); D calling (floor 40); E closet (floor 40, side); F circle (floor 40, set_piece); G shut (floor 40, secret); H deep_stair (floor 56, stair_up)
```

### 6. The Drowned Choir (`drowned_choir`)

A temple sings under the water; for every sluice you open, one voice falls silent. The pool at the door shows the high altar far below, lit, as it was on the last night. Five terraces go down round the one nave, and at the second you look into it again from the singers' gallery.

**Way:** portico, west steps; first terrace: washing pool, novices' beds, precentor's cell, offering room; the singers' gallery over the nave; second terrace: hall of five sluices with scriptorium and refectory; third: walk of pillars, shrine or lamp room, four singers; last: the choir that stayed, empty stalls; foot of the terraces, last sluice, high altar; the water carries you up the nave.

**Puzzles:**
- **The hymn of five sluices** (`bell_chime`): turn five wheels in the order of the hymn. The hymn board hangs over the novices' beds, one terrace up. 5 moves.
- **The lamps the pool still shows** (`brazier_ring`): put out five lamps that burn only in the reflection; each has two neighbours. 5 moves.
- **The fourth singer** (`statue_push`): push the fourth singer into the hollow where the echoes meet. 5 moves.
- **The last sluice** (`sluice_pools`): six hands of water with tanks of seven and four. 6 moves. Drains the passage to the altar.

**Secrets:**
- **The vestry nobody drained** (north of the west steps).
- **Behind the first idol** (east of the offering room).
- **The cell with no echo** (east of the singers).

**Relic:** The Cantor's Bell: the drowned (drowned dead, bog bodies, nixies, leeches, ghosts) notice its owner at three tenths of their distance (`quiet`).

**Boss and room:** The hag at the round altar at the foot of the nave, one of the drowned beside her. Her dark comes at 60 in a hundred, more of the drowned at 30. She has a price.

**Spoken in the nearest settlement:**
- "At evening you can hear them from (the town), under the water. Five voices. My mother says it was more, once."
- "In the pool at the door of the Drowned Choir you see the altar as it was on the last night. Do not wave. One of them waved back."
- "Every sluice you open down there, a voice stops. Something sits by the altar and collects them. Leave her none."

```
Level 0, the nave:
       iiiiii
       i I  i      gggggggggggg
       iiiiii      g          g
      hhhhhhhh     g          g
      h      h     g    G     g
      h  H   haaaaagaaaaaaaaaagaaaaeeeeeeeeeee
      h      ha    g          g    e         e
bbbbbbhhhhhhhha    g  ##############    E    e
b        b    a    gggggggggggg    e         e
b   B    b==!=a         A          e         e
b        b    a                    eeeeeeeeeee
bbbbbbbbbb    a                    afffffffff
     .        a                    af   F   f
     .        aaaaaaaaaaaaaaaaaaaaaaf       f
 cccccccc                           fffffffff
 c  C   c
 c      c.....   dddddddd
 cccccccc    ....d  D   d
                 d      d
                 dddddddd



  A altar (floor 24, boss); B sump (floor 60, lever); C sump_steps (floor 60, stair_up); D treasury (floor 60, reward); E loft (floor 120); F loft_steps (floor 120, stair_down); G portico (floor 200, entrance); H west_steps (floor 200, stair_down); I vestry (floor 200, secret)
Level 1, the first terrace:

  gggggggg     bbbbbbbbbbbb       eeeeeeeeeeee
  g      g     b          b.......e          e   ffffff
  g  G   g.'...b    B     b       e    E     e.?.f F  f
  g      g     b          b.......e          e   f    f
  gggggggg     b          b       e          e   ffffff
               bbbbbbbbbbbb       eeeeeeeeeeee
                  .   .                 .
                  .   .                 !
                  .   .                 .
  dddddddd     cccccccccccc         aaaaaaaa
  d      d     c          c         a      a
  d  D   d.....c    C     c         a  A   a
  d      d     c          c         a      a
  dddddddd     cccccccccccc         aaaaaaaa



  A psalm_steps (floor 24, stair_down); B ablution (floor 40); C cells (floor 40); D priest (floor 40, key); E offering (floor 40); F idol (floor 40, secret); G upper_steps (floor 56, stair_up)
Level 2, the second terrace:

       dddddddd            ffffffff
       d      d            f  F   f
       d  D   d            f      f
       d      d            ffffffff
       dddddddd                '
           .                   .
     bbbbbbbbbbbb       aaaaaaaaaaaaaa       cccccccccccc
     b          b       a            a       c          c
     b    B     b.......a            a.......c    C     c
     b          b       a     A      a       c          c
     b          b.......a            a.......c          c
     bbbbbbbbbbbb       a            a       cccccccccccc
                        aaaaaaaaaaaaaa             =
                                                   !
                                               eeeeeeee
                                               e  E   e
                                               e      e
                                               eeeeeeee
  A sluices (floor 24, set_piece); B scribes (floor 24); C refectory (floor 24); D alms (floor 24, reward); E tenor_steps (floor 24, stair_down); F alto_steps (floor 56, stair_up)
Level 3, the third terrace:

   iiiiiiiii     hhhhhhhhhhhhhhhh
   i   I   i.''..h              h
   i       i     h      H       h
   iiiiiiiii     h              h
                 h              h
                 hhhhhhhhhhhhhhhh
                    .         .
             ...''...         ..''...
     bbbbbbbbbbbb                aaaaaaaaaaaa
     b          b                a          a
     b          b                a          a
     b    B     b................a    A     a
     b          b                a          a
     b          b                a          a
     bbbbbbbbbbbb                aaaaaaaaaaaa
     cccccc                  .....!....
     c C  c                  .
     cccccc       dddddddddddddd
                  d            d
                  d            d
     eeeeee   ....d     D      d...  ffffff
     e E  e   .   d            d  ?  f F  f
     e    e....   d            d  ...f    f
     eeeeee       dddddddddddddd     ffffff
                         !
                     gggggggg
                     g  G   g
                     g      g
                     gggggggg

  A lamps (floor 24, lever); B shrine (floor 24); C penance (floor 24, side); D singers (floor 24, set_piece); E crypt (floor 24, reward); F echo_cell (floor 24, secret); G bass_steps (floor 24, stair_down); H colonnade (floor 40, hall); I echo_steps (floor 56, stair_up)
Level 4, the last terrace:
                      eeeeeeeeeeeee
                      e           e        fffffffff
      cccccccc        e           e        f       f
      c      c        e     E     e....''..f   F   f
      c  C   c        e           e        f       f
      c      c        e           e        fffffffff
      cccccccc        eeeeeeeeeeeee
          .               '    '
          .               .    .
          .               .    .
    bbbbbbbbbbbb      aaaaaaaaaaaaa
    b          b      a           a        ddddddddd
    b          b......a           a        d       d
    b    B     b      a     A     a........d   D   d
    b          b......a           a        d       d
    b          b      a           a        ddddddddd
    bbbbbbbbbbbb      aaaaaaaaaaaaa




  A stalls (floor 24, set_piece); B bier (floor 24); C relic (floor 24, reward); D nave_steps (floor 24, stair_down); E drowned (floor 40); F still_steps (floor 56, stair_up)
```

## Another way round, and what each is remembered by (2026-12-23)

Asked for in INBOX_DB "content, not length". Each place got ways between rooms it had (the Borrowed Supper one new room),
laid after the old ways, and one thing of its own (`mission.own`, played by `SiteOwnThings`, OWN.md). Two delves got a
third riddle. The level drawings above are from before.

| place | steps of the main way that can be gone round | the thing | does |
|---|---|---|---|
| borrowed_supper | 1: ring, the borrowed things (new room), seats | the bare hook with your name on it | mends 40, plates safe |
| widows_light | 2: sea door to the basin by the north ledge | nine cups for the crew of the Annet | teaches, mends 20 |
| house_that_counts | 1: loculi, the embalmers' room, court | answer the count "here" | opens the child's room, mends 25 |
| last_shift | 3: gate to its stair; hall, bellows, brewery | the third shift's meal, sent down | teaches, mends 25 |
| tower_downward | 4: the stars both sides (was there); calling, closet, mirrors past the circle | read her the last line | teaches, plates safe |
| drowned_choir | 4: cells to offering; steps, alms, scribes; drowned, reliquary, bier | stand in the gap and sing | mends 40, plates safe |

New riddles: the pay bells (`last_shift`, room `pay`; the order is cut under the names) and the four masks
(`tower_downward`, room `lens`; the list is in the library).

**A saved journey** stands on the ids of rooms, locks, hidden doors, packs and riddles. All were kept: a new room, way or
riddle comes after the old ones of its level. Test P9 holds every id of before against the plan of today.
A place that is kept in a save with the plan it was made by has no `mission.own`: it shows neither the thing nor the
riddles marked `since: 2` in the document (test P9b).

## Proof

`test_site_presets` (in `tools/ci/run_godot_headless_ci.ps1`):

| check | what |
|---|---|
| P0 | six documents, the sizes asked for, six kinds |
| P1 | plan lint, judge, way sizes (main 48-72 x 48, side 36 x 40, one crawl a level at most), a loop for every pack, solver, fair clues, the boss meant, the relic in the hoard, every room furnished, words; four seeds and biomes |
| P2 | every level builds; walk lint; `DungeonSpace.check` after dressing (disc 64, +3 a foe past the third, boss 96, 44 clear); the boss's place seen by an eye standing in the first room |
| PS | the four that go down: the way in 24 to 40 over the floor that is fought on, steps 48 or wider, risers of 4, 44 clear over them, the disc of 96, no place on foot or by jumps out of the boss's reach, no room above cut into; the other two level |
| P3 | played from the mouth to the boss and out with every door shut until opened, puzzles by their own moves, no secret needed; then every secret; save and load; one door from the boss to the way in |
| P4 | no two alike in plan (nearest pair 0.13, limit 0.35) |
| P5 | same record, same plan, on workers too; other records untouched |
| P6 | at most one of each a world, only where it fits, deterministic, prefix-stable, region digest unmoved |
| P8 | another way round (1, in a delve 2, in the deep one 4), and a thing of its own that has something to do |
| P9 | the ids a save of before 2026-12-23 stands on are the same things |
| P7 | on no list before it is spoken of, spoken of, saved, relic hooks, own words |
| F1-F13, PS-F1 to F3 | a planted fault for each, all caught (of the steps: a level way in; a riser of 6; a ledge the boss does not follow onto) |

`test_foes_come` and `DungeonPaths` (the PC's `claude/fix-foes-come`) are **outstanding**: not merged here on purpose. The
loops for every pack are checked in the plan (P1), not yet with that branch's paths.

The dressing is drawn on the site's own seed, so the layouts were also proved with `preset_check.gd` on seven seeds and
biomes (4242, 7, 900001, 31337, 55, 810, 612): walk, room, view and play clean in all.

Found on the way and mended, all outside these six:
- A stair whose next level was being built ahead lost that build when a pack fell meanwhile, and the first use of the stair
  did nothing (`ValleySiteDungeons.prefetch`).
- A flood line painted creepers hanging in a doorway into stone (`SiteDungeonBuilder._band`).
- A shaft or a fallen roof cut up through a room that lies above (`_sky_over`; no generated level stacks rooms).

## The bots

Proof bots (`run_preset_bots.gd`: steady and expert, the four delve settings, seed 11). "Minutes" is the bot's play clock;
it does not look about, so a first visit by a person takes longer.

| dungeon | setting | skill | cleared | minutes | deaths | back up | puzzles solved/forced/skipped | secrets | chests | supplies used/found | empty in a row | rooms again/seen |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| borrowed_supper | lantern_lit | steady | yes | 2.5 | 0 | 0 | 2/0/0 of 2 | 1 | 1 | 0/5 | 0 | 1/6 |
| borrowed_supper | lantern_lit | expert | yes | 2.7 | 0 | 0 | 2/0/0 of 2 | 1 | 1 | 0/5 | 0 | 1/6 |
| borrowed_supper | wayfarer | steady | yes | 2.8 | 0 | 0 | 2/0/0 of 2 | 1 | 1 | 2/3 | 0 | 1/6 |
| borrowed_supper | wayfarer | expert | yes | 2.8 | 0 | 0 | 2/0/0 of 2 | 1 | 1 | 0/3 | 0 | 1/6 |
| borrowed_supper | old_blood | steady | yes | 2.4 | 0 | 0 | 2/0/0 of 2 | 0 | 0 | 4/1 | 0 | 1/5 |
| borrowed_supper | old_blood | expert | yes | 2.3 | 0 | 0 | 2/0/0 of 2 | 0 | 0 | 2/1 | 0 | 1/5 |
| borrowed_supper | no_quarter | steady | no (gave_up) | 2.4 | 4 | 0 | 1/0/0 of 1 | 1 | 0 | 5/0 | 0 | 13/4 |
| borrowed_supper | no_quarter | expert | yes | 3.5 | 1 | 1 | 2/0/0 of 2 | 1 | 0 | 5/0 | 0 | 7/5 |
| widows_light | lantern_lit | steady | yes | 5.0 | 0 | 0 | 2/0/0 of 2 | 1 | 2 | 5/10 | 1 | 9/14 |
| widows_light | lantern_lit | expert | yes | 5.3 | 0 | 0 | 2/0/0 of 2 | 1 | 2 | 3/10 | 1 | 9/14 |
| widows_light | wayfarer | steady | yes | 8.2 | 1 | 1 | 2/0/0 of 2 | 1 | 2 | 14/6 | 1 | 31/14 |
| widows_light | wayfarer | expert | yes | 5.9 | 0 | 0 | 2/0/0 of 2 | 1 | 2 | 3/6 | 1 | 9/14 |
| widows_light | old_blood | steady | no (gave_up) | 8.8 | 3 | 2 | 1/0/0 of 1 | 1 | 1 | 12/2 | 0 | 29/8 |
| widows_light | old_blood | expert | yes | 6.5 | 0 | 0 | 2/0/0 of 2 | 1 | 2 | 7/2 | 1 | 15/14 |
| widows_light | no_quarter | steady | no (gave_up) | 0.6 | 4 | 1 | 0/0/0 of 0 | 0 | 0 | 6/0 | 0 | 5/2 |
| widows_light | no_quarter | expert | no (gave_up) | 4.8 | 4 | 1 | 1/0/0 of 1 | 1 | 1 | 8/1 | 0 | 17/8 |
| house_that_counts | lantern_lit | steady | yes | 4.6 | 0 | 0 | 2/0/0 of 2 | 2 | 3 | 5/11 | 1 | 5/14 |
| house_that_counts | lantern_lit | expert | yes | 5.0 | 0 | 0 | 2/0/0 of 2 | 2 | 2 | 1/11 | 1 | 8/13 |
| house_that_counts | wayfarer | steady | yes | 4.8 | 0 | 0 | 2/0/0 of 2 | 2 | 3 | 4/10 | 1 | 5/14 |
| house_that_counts | wayfarer | expert | yes | 5.0 | 0 | 0 | 2/0/0 of 2 | 2 | 2 | 2/10 | 1 | 8/13 |
| house_that_counts | old_blood | steady | yes | 4.8 | 0 | 0 | 2/0/0 of 2 | 2 | 3 | 6/6 | 1 | 5/14 |
| house_that_counts | old_blood | expert | yes | 5.0 | 0 | 0 | 2/0/0 of 2 | 2 | 2 | 2/6 | 1 | 8/13 |
| house_that_counts | no_quarter | steady | no (gave_up) | 5.7 | 5 | 0 | 0/0/0 of 0 | 0 | 0 | 8/5 | 0 | 17/5 |
| house_that_counts | no_quarter | expert | no (gave_up) | 5.9 | 5 | 0 | 0/0/0 of 0 | 0 | 0 | 7/5 | 0 | 17/5 |
| last_shift | lantern_lit | steady | yes | 7.1 | 0 | 0 | 2/0/0 of 2 | 2 | 4 | 5/18 | 1 | 11/22 |
| last_shift | lantern_lit | expert | yes | 7.5 | 0 | 0 | 2/0/0 of 2 | 2 | 4 | 4/18 | 1 | 13/22 |
| last_shift | wayfarer | steady | yes | 6.8 | 0 | 0 | 2/0/0 of 2 | 0 | 2 | 8/12 | 1 | 9/20 |
| last_shift | wayfarer | expert | yes | 7.9 | 0 | 0 | 2/0/0 of 2 | 2 | 4 | 4/12 | 1 | 13/22 |
| last_shift | old_blood | steady | no (gave_up) | 14.9 | 6 | 1 | 2/0/0 of 2 | 2 | 4 | 13/6 | 1 | 104/22 |
| last_shift | old_blood | expert | yes | 8.5 | 0 | 0 | 2/0/0 of 2 | 2 | 4 | 9/6 | 1 | 17/22 |
| last_shift | no_quarter | steady | no (gave_up) | 11.6 | 4 | 3 | 1/0/0 of 1 | 2 | 2 | 19/2 | 0 | 39/11 |
| last_shift | no_quarter | expert | yes | 12.0 | 1 | 1 | 2/0/0 of 2 | 2 | 4 | 17/5 | 1 | 47/22 |
| tower_downward | lantern_lit | steady | yes | 9.9 | 0 | 0 | 2/0/0 of 2 | 2 | 5 | 12/24 | 1 | 16/28 |
| tower_downward | lantern_lit | expert | yes | 10.8 | 0 | 0 | 1/0/1 of 2 | 3 | 6 | 6/24 | 1 | 21/29 |
| tower_downward | wayfarer | steady | yes | 11.7 | 1 | 0 | 2/0/0 of 2 | 1 | 4 | 22/16 | 1 | 35/27 |
| tower_downward | wayfarer | expert | yes | 11.3 | 0 | 0 | 1/0/1 of 2 | 3 | 6 | 8/16 | 1 | 23/29 |
| tower_downward | old_blood | steady | yes | 11.7 | 1 | 1 | 2/0/0 of 2 | 2 | 5 | 15/8 | 1 | 39/28 |
| tower_downward | old_blood | expert | yes | 12.3 | 0 | 0 | 1/0/1 of 2 | 3 | 6 | 9/8 | 1 | 25/29 |
| tower_downward | no_quarter | steady | no (gave_up) | 9.3 | 8 | 1 | 0/0/0 of 0 | 0 | 0 | 12/2 | 0 | 28/4 |
| tower_downward | no_quarter | expert | no (gave_up) | 10.5 | 7 | 2 | 0/0/0 of 0 | 0 | 0 | 16/2 | 0 | 33/4 |
| drowned_choir | lantern_lit | steady | yes | 12.1 | 0 | 0 | 4/0/0 of 4 | 3 | 6 | 10/29 | 1 | 20/36 |
| drowned_choir | lantern_lit | expert | yes | 13.6 | 0 | 0 | 4/0/0 of 4 | 3 | 6 | 7/29 | 1 | 24/36 |
| drowned_choir | wayfarer | steady | yes | 12.9 | 0 | 0 | 4/0/0 of 4 | 3 | 6 | 15/19 | 1 | 22/36 |
| drowned_choir | wayfarer | expert | yes | 14.8 | 0 | 0 | 4/0/0 of 4 | 3 | 6 | 5/19 | 1 | 24/36 |
| drowned_choir | old_blood | steady | yes | 25.8 | 4 | 2 | 4/0/0 of 4 | 2 | 6 | 28/9 | 1 | 166/35 |
| drowned_choir | old_blood | expert | yes | 14.5 | 0 | 0 | 4/0/0 of 4 | 3 | 6 | 18/9 | 1 | 27/36 |
| drowned_choir | no_quarter | steady | no (gave_up) | 12.6 | 9 | 2 | 0/0/0 of 0 | 1 | 1 | 16/1 | 0 | 32/4 |
| drowned_choir | no_quarter | expert | no (gave_up) | 15.9 | 8 | 3 | 0/0/0 of 0 | 1 | 1 | 23/1 | 0 | 47/8 |

What it says (the last three settings played on 23 December, after the bosses' bands were flattened; lantern_lit is the
earlier run):
- **lantern_lit:** all twelve runs cleared, no deaths. **wayfarer** (the default): 12 of 12. **old_blood:** 10 of 12.
  **no_quarter:** 2 of 12 (borrowed_supper (expert), last_shift (expert)).
- The wayfarer rows of the four that go down were played again after their steps were built: 8 of 8 cleared, every boss slain,
  minutes much as before. The steady player fell once in the Tower. Over four seeds (11 to 14) he falls there as often with the
  steps as without them (7 times each); with seed 13 he clears it neither way: the lich is too much for him there.
- **Fairness.** No death came by a blow without a tell. Changed because of what the runs showed: at tier 4 the lich felled the steady
  player six to eight times, since one stroke took most of his health (now half at most, BU15); the founder of the House struck
  every second and a half and met a player with an empty kit (now slower, and a store lies on the tomb's level: three seeds of
  three cleared, one fall in all); the Choir was too easy and holds more of the drowned.
- **no_quarter** stops the steady bot everywhere. It is the setting that promises that; the layouts
  were not eased for it.
- **Dull.** Nothing: never more than one empty room in a row, no dead end longer than one room. What walking back there is comes from falls.
- **Changed after the first run:** fewer bodies in the four larger ones, the founder and the forge thrall and the lich alone, a
  few stores left on the way (`stores`), and a note on the same level for hidden rooms that had none (the first run found 0 of 2 in the
  House; now 2 of 2).
- **Minutes** are under the bands of KINDS.md (hold 10-30, delve 30-90, deep delve 90-180). So are those of the generated
  dungeons: the bots walk straight, read fast and never look round. The Choir is 37 rooms, a third fewer than a generated tier 5
  site; it was laid out for no empty room, not for length.
- In the Tower the expert skips one puzzle: he looks into the cloak room from the door, does not go in, and so misses its clue.

## Photo list for the PC

Look unproved here: no GPU in the cloud. Each dungeon can be stood in slot 1 of the living valley (region on, seed 1) by its id:

`godot --path game --script res://tools/visual_audit/dungeon_kind_frames.gd -- out=<dir> kinds=<id> shots=entry,hall,fight,loot,boss,out rows`

Time does not matter below ground, but take the mouth at dusk (19:30). "First view" is the picture that must work: it is the
reason the dungeon is laid out as it is. Stand where it says, in the hero's own lens, HUD on, then once without it.

| # | dungeon | where to stand | look | must be seen |
|---|---|---|---|---|
| 1 | borrowed_supper | level 1, the root stair, 2 m from the east wall | east and down through the barred gap | the feast hall lit below, the thorn chair, somebody at the dais |
| 2 | borrowed_supper | the waiting table, just inside the north door | south | the laid table, the moment's line in the toast |
| 3 | borrowed_supper | the feast hall, south-west door | north-east, then up to the west | the queen, and the gap you looked through |
| 4 | widows_light | level 1, the sea door, 2 m from the east wall | east | the basin's water, and across it the lit wreck behind bars |
| 5 | widows_light | the false beacon (level 2), west door | east | the round lamp room, shutters' levers |
| 6 | widows_light | the wreck, north door | south | boss, water rising at 60 in a hundred |
| 7 | house_that_counts | level 1, the chapel, at the north kerb of the grating | down and south | the tomb's floor and lamp through the grate |
| 8 | house_that_counts | the court of bells (level 2), west door | east | five bells, statues; the moment's line |
| 9 | house_that_counts | the tomb, the landing inside the east door | west and down, then up | the founder, and the grating above him |
| 10 | last_shift | level 1, the gatehouse, at the north kerb of the shaft | down | the forge's red floor at the bottom |
| 11 | last_shift | the windlass hall, at the west window | west and down | the same shaft from halfway |
| 12 | last_shift | the smelters (level 3), on the bridge | both ways | the plank deck and the drop |
| 13 | last_shift | the forge, the landing inside the east door | west and down | the thrall, the hearth, room to swing |
| 14 | tower_downward | level 1, the first room, at the north kerb of the well | down and south | the bridge below, then one lamp and the reader |
| 15 | tower_downward | on the bridge, middle | up, then down | the grate you looked through, the reading room |
| 16 | tower_downward | the orrery (level 3), west side | east | rings, stars; the moment's line |
| 17 | drowned_choir | level 1, the portico, at the north kerb of the pool | down and south | the altar far below, lit |
| 18 | drowned_choir | the singers' gallery, at the west window | west and down | the altar again, nearer |
| 19 | drowned_choir | the hall of five sluices (level 3), north door | south | the pool, five wheels' place; the moment's line |
| 20 | drowned_choir | the high altar, the landing inside the west passage | east and down | the hag, the well above |
| 21 | tower_downward | the reading room, the landing inside the east door | west and down | the lich below, the steps' whole width, her lamp |

What to judge: is the end lit enough to read from the first room (the wells of the shaft, the tower and the nave are about 6.5 m deep between
the grate and the roof below); do bars and grate read as bars and not as noise; are the tall rooms black at the top.
What the PC could build for them, in order of worth: a lamp and a figure at the altar, the reader and the feast that read
from above; the wreck's hull round its berth; the thrall's chain along the walls; the choir's voices, one fewer after each sluice.

## What differs from the ideas

- **Every one:** the end is on the first level and the levels between are the way round to it, because only one level stands
  in the world at a time. That is what makes the view real: you see the room itself, not a picture of it. Doors, windows and
  wells are voxels; the figures you should see there are the dwellers themselves.
- **Every one:** puzzles are played through the words and the interact key, as all puzzles are today. The panel is the PC's.
- **The Borrowed Supper:** a den may have 6 rooms here (generated: 3). The table stands at the edge of the hall, not between
  you and the queen: the boss's clear floor of 12 m may hold nothing. What the spoon feeds you is "owed" in words only.
- **The Widow's Light:** the deck does not tilt. The boss's room floods instead (her own second phase). The water does not
  visibly fall when the tide puzzle is solved; the passage opens.
- **The House That Counts Its Dead:** the Signet makes the lesser dead slow to notice, always, instead of letting you pass
  once a night. The niche with your height is a hidden room with words, not a measured hole.
- **Last Shift at Karrow Deep:** the shaft passes one hall (the windlass), not each. The chain is told, not modelled. The
  whistle opens barred doors; it does not call hired hands: there is no hook for that.
- **The Tower Built Downward:** one bridge crosses the well, not one a storey. The Page answers once in each place, not once a
  day. The lich fights from the middle of the room, not from a lectern.
- **The Drowned Choir:** the voices are told, not heard. The water lifts you once, at the end. The hag does not take the voices you
  left as strength. The Bell makes the drowned slow to notice instead of holding them still.
- **Placing:** by the region plan's entrances and the near settlement's reasons. Chronicle's own atlas sites
  (`from_chronicle`) are planned as before; no preset stands there yet.
