# Cloud SK reach: magic, part marks

What a player's deeds leave on his own body (spec P06, P07). Code: `game/magic/body_marks.gd` (`BodyMarks`); numbers:
`data/magic/body_marks.json`; the deeds are `M9CasterLawMorph`'s counters, now fed by play.

## How a player gets each mark

| Mark | What he does | Where, which keys | First step | Goes |
| --- | --- | --- | --- | --- |
| Soot: hands black from the finger tips up | casts Flame or a written heat spell | anywhere, staff in hand, Tab to Flame, G | 40 fires, 16 a day count | after 2 days without fire, 8 a day; at once after 3 s in water, or a bath bought at an inn or bath-house |
| Frost: pale blue fingers | casts Frost | learned at the writing table | 40, 16 a day | after 1 day, 10 a day |
| Rot: a grey hand with dark veins | casts Rot | learned in the alley behind the Flagon after dark | 12, 8 a day | after 5 days, 3 a day |
| A faint warm light of the skin | casts Sanctity; keeps the vigil (counts 6) | learned at the shrine (88, -16) | 12, 10 a day | after 3 days, 4 a day; each Rot spell takes 4; Rot on the hand hides it |
| Scars: cheek, brow and chest, lip | loses a quarter of his health at one blow, or falls | any fight | 4 wounds, 2 a day | never |
| A thicker arm (4, 8, 12 %) | strikes foes down hand to hand | any fight | 25, 12 a day | never |

Three steps each. A game day is 30 minutes of play, so the first step takes at least two or three days.

- **Gloves hide the hands' marks.** The mesh of a bare hand says where its skin lies; a glove's says nothing. The
  man-at-arms and the hybrid (spellblade) START in gloves: a hybrid sees no soot until he takes them off (I, the pack).
- **Sleeves.** Clothed arms show the marks on hand and wrist only. In first person a bare forearm carries them too.
- **Setting.** New Journey, `player.morphology`: off shows a clean body, tint shows the marks. Read live. Deeds go on
  being counted while it is off. "full" stays unavailable.
- **People.** `player_look.morph` is written to Belorgard's store. A grey bare hand is named in about one greeting in five (a line at most once a day) and
  takes 20 from Charm's score (10 points of chance); a light adds up to 20 with the pious, and a priest greets it.
  Existing lines about soot and scars now come true too.

## What was not counted before

Known Flame/Tide/Storm casts, and written spells cast in the open (only those on a building's matter were), vigils,
wounds and fights. `crimes_committed` still has no caller and no mark.

## Cost

One instance uniform (`body_marks`) on the shared material: no material made, no draw call, set only on a change. Scars and
girth re-sculpt the body in the background, as a change of clothes does, at most six times in a life.

## Proof (Linux, headless)

RESULTS

Seeded: deed counters put one short of a step, then the last deed done by the player. The heavy blow, the fall and the pond
are placed by the test. Not a pixel is judged by a test.

`game/magic/tools/marks_sheet.gd` was drawn once by software OpenGL on Linux: both rows of hands came out, so
`rig_voxel.gdshader` compiles and soot, frost and rot differ. That is no verdict on the look, and the first-person shader has
been drawn by nobody.

## Not proved

- The look, anywhere, on the real renderer; the first-person shader at all.
- The bath by its card, the priest's line said aloud, and a mark earned over real days.
- The kill count in play: `on_blow` is one line in `_on_combat_hit`, not driven by a fight in these tests.
- The Flagon's own evening scene, a separate world with its own body, does not show marks. Nor does the pack page's doll.
- The dev console still prints the old `evaluate_morphology` profile, with its own lower thresholds.

## For the PC to photograph

1. `godot --path game --script res://magic/tools/marks_sheet.gd -- out=marks.png`, and again with `dusk`. Can soot 1, 2, 3 be
   told apart at a glance? Is rot 1 sickly or merely dirty? Are frost's finger tips cold or just grey?
2. The yard by day, gloves off, soot 1 then 3, third person (camera close) and first person with staff and with empty hands.
3. The same hero with the palest and the darkest skin of the creator: soot must read on both, and not as a glove.
4. The light at steps 1 and 3: noon, dusk in the square, inside the barrow. Faint, not a lamp; invisible at noon is right.
5. Rot 3 in first person: the veins are whole dark planes; do they read as veins or as holes?
6. Scars 1 to 3 on a shaven and a bearded face, and the arm at bulk 0 against 3 in a jack: no elbow through the sleeve.
7. Wade into the mill pond with black hands: they come clean after three seconds, with one line on the HUD.
