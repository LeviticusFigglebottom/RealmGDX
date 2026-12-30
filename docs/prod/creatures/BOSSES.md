# A body for every boss

The fights are DB's (`data/dungeons/db/bosses.json`, `docs/cloud/db/BOSSES.md`). This page is about the bodies: what one
remembers of each, how its strokes are read, what it sounds like, and how it ends. Ids are `boss_<fight id>`. Nobody
shares a body. The Vault's Warden has his already.

## Three shapes, learnt once

| Shape | The body | What it asks | Sound | Light, second to the shape |
|---|---|---|---|---|
| **PARRY** | one weapon or limb goes up high, stops, and stays there a moment | the parry | an intake of breath, cut off where the weapon stops | a glint runs up to the raised end |
| **NO PARRY** | the whole body sinks low, both arms or the tail drawn wide | dodge, or be elsewhere | a scrape along the floor, from one side to the other | the light goes down to the feet |
| **LOOK AWAY** | the body is still, the head comes forward, eyes or hood open | turn away | a stillness: its own idle sounds stop, and so does the hall's | the eyes, and nothing else |

Rules for the maker:
- The silhouette is enough by itself: judged black on grey, from a player's eyes at 3 m and 6 m, with the raised shield in
  the picture, and in the hall's own dark. Only then the glow is added.
- The raised shield hides the lower half of the view, up to 60 % of it: of a man-sized foe one sees head and shoulders. So
  on a man-sized boss NO PARRY also stands out wide at shoulder height, beyond the head; the low body alone does not tell it.
- The three sounds differ in kind (breath, scrape, silence), so that they are told apart with closed eyes. Each boss gives
  them its own voice, never another meaning.
- The held moment is at least 0.35 s, also when the last phase makes the wind-ups short. LOOK AWAY is held 1.2 s at least,
  the eyes open within the first 0.3 s.
- Plain blows between the signatures take any answer. A **thrust** has a wind-up of its own: the limb drawn straight back,
  the body narrow; the answer is a step to the side.

## One broken habit

Each boss breaks the habit once: a stroke, late in the fight, begins like one shape and ends as another. It is never in the
first phase and never on a boss of the first tier. It has a sign of its own, there from the start of the wind-up and seen by
whoever looks at the body and not at the weapon. The answer follows the second shape; the change comes at least 0.6 s before
the blow lands, and is itself seen.

## The end is a small scene

What is remembered of a boss is also there when it is dead. The body comes down as every body does (`tools/creatures/falls.py`),
and then one thing more happens, after a breath: that is the column "Its end". The light goes out of its eyes a moment after
the fall. **One thing** is taken from the body by hand (a horn, the ring from the open hand, the book); the rest of the loot
goes into the pack as ever.

## The bosses, in the order of making

| | Boss | Remembered by | The false stroke, and its sign | Its end |
|---|---|---|---|---|
| 1 | roost_dragon | a torn wing dragged like a cloak; the chest glows between the scales before the fire | the head goes up to bite, and the tail comes: the torn wing lifts off the floor first | the glow goes out scale by scale, from the throat back, and smoke stands over the mouth |
| 1 | pillar_troll | a broken pillar grown into its forearm | the pillar goes up, is let fall, and the free hand sweeps: it stops leaning on the pillar leg | it props itself on the pillar, and the pillar breaks |
| 1 | barrow_king | a crowned dead man in grave-gold; the ring hand opens when the blade goes up | the blade goes up and the ring hand stays shut: it drops into the low sweep | the ring hand opens, and the ring rolls out of it |
| 2 | bone_lich | too tall, folded over a book chained to its wrist; the pages turn by themselves | it leans in to look, and the fist closes: the pages stop turning | the pages blow about, and settle |
| 2 | goblin_warchief | a throne of shields carried on its own back, a pot for a crown | beginner's boss: none | the throne comes down over it; the pot rolls a circle and lies still |
| 2 | bandit_captain (person) | one ear, the bad knee, somebody else's fine coat | beginner's boss: none | he sits down against whatever is behind him, and draws the coat closed |
| 3 | forge_thrall | a giant with an anvil chained to its neck; it swings the chain | the anvil goes up, and he pulls it in low by the chain: his free hand is already on the links | the chain runs out link by link; the last is the anvil |
| 3 | obsidian_warden | black glass; its light runs into the arm that will strike | the light runs into one arm, the other strikes: a thin line of light goes across the chest | the light wanders through the whole body once, looking for a way, and goes out |
| 3 | deep_serpent | a lantern in its throat, seen under water before the head | the lantern stays where it is and the tail comes: the water moves behind you | the lantern goes down into the body, slower and slower, and out |
| 4 | den_mother | scarred, one ear, spear shafts in her hump; she stands over her young | she rears, and comes down into a low rush: her ears lie back | she turns to the nest as she falls, and lies before it |
| 4 | bog_hag | walks on roots; the drowned sing from the bell on her back | down she goes and out go the roots, and it is the pole that comes, from above: the bell is silent and the hands have gone in | the bell rolls off and rings once |
| 4 | naga_oracle | blindfolded, with eyes open on her hood | the hood opens, and the tail comes: one pair of eyes looks where it will land | the eyes on the hood close, two by two; the blindfold slips |
| 5 | thorn_queen | her chair rises with her: it is her skirt | an arm goes up, and the skirt opens wide: the flowers in it close | the chair takes her back, and flowers where she sat |
| 5 | smuggler_queen (person) | a ship's lamp in one hand, a boathook in the other | the lamp is thrust in the face, and the hook comes low: she shuts one eye | she sets the lamp down upright before she falls; it burns on |
| 5 | flood_spirit | a wave that keeps the things of the drowned inside it | the wave rises, and runs out flat: the things in it sink first | it breaks, and leaves what it kept: a shoe, a bell, an oar |
| 6 | house_founder | his own tomb slab is his shield; his name can be read on it | the slab goes up, and he slides low behind it: he turns the name towards himself | he lies down on his back and draws the slab over him |
| 6 | cult_hierophant | a mask with three faces, turned for each phase | the third face looks at you, and the staff comes down: the hand on the mask does not let go | the mask falls and lies on its last face; under it a very plain old one |
| 6 | gaoler (person) | a ring of keys as a flail, a cell door on his back | the keys go up, and he turns and swings the door: the keys do not ring | he falls on the door, and the keys slide away over the floor |
| 7 | ember_wyrm | a crust that cracks open as it rages | the head rises and the left flank will not stay shut: its plates stand on edge over the fire and that spade is down; then it rolls over that side, down and wide | the crust closes over it, grey, from the tail to the eyes |
| 7 | basilisk | the stone men it made stand about it; its eyes are blank and white, and the lids open one after the other only when it is about to gaze | the tail goes out wide, but the beak gapes red (in the true sweep it is shut hard); then it rears and the bite comes down from above | the eyes turn to stone themselves |
| 7 | rime_wight | a crown frozen into the brow; long arms of ice | an arm goes up, breaks, and the stump sweeps: a crack runs down the arm | the ice falls off, and a small dead king is left with a crown too large for him |
| 8 | grey_lady | a wedding dress that hangs in still water, one bare hand without its ring | she looks up, and the bare hand strikes: the dress stops floating | the dress sinks down, empty, over an outstretched hand |
| 8 | rat_king | one crown, nine rats, the tails one knot | beginner's boss: none | the knot comes undone; one rat runs off with the crown |
| 8 | hive_queen | she cannot fly any more; the hive carries her | she is lifted high, and is let drop: the hum goes down before she does | the hive sets her down, walks round her, and stops |
| 9 | sapper_captain (person) | powder kegs on the back, a fuse in the teeth | the hammer goes up, and he throws himself flat: the fuse is lit | the fuse goes out between his lips |

Which bosses are a beginner's is DB's to say (the tier of the place); the column follows it.

## What a body carries

Clips, sixteen at most: `stand walk run`; `rear` and `strike` (PARRY), `rear2` and `strike2` (NO PARRY), `gaze` (LOOK AWAY,
where it has one), `blow` (the plain one, wind-up and hit in one), `feint` (the false stroke: `turn` is where it changes,
`end` where the blow of the clip named in `hit` begins), `hurt`, `reel` (staggered), `rest`, `signature` (what it does when
it first sees you), `dead` (the fall and the scene after it). `game/creatures/lord_show.gd` picks the clip from the rules'
`tell` and `turns_s`.

Every pose keeps under the lowest roof of its halls: troll 4.1 m, roost 18 m, the others 4.0 m; doors are 3.0 m high.

| Body | Height standing / highest stroke, m | Taken from it by hand |
|---|---|---|
| roost_dragon | 12.8 / 17.6 | the great right horn |
| pillar_troll | 2.5 / 3.8 | the tusk |
| barrow_king | 2.4 / 3.6 | the oath ring, where it rolled to |
| bone_lich | 2.1 / 3.5 | the book |
| goblin_warchief | 2.1 / 2.6 | the pot he wore for a crown |
| forge_thrall | 2.4 / 3.9 | the tongs |
| obsidian_warden | 3.0 / 3.7 | the keyhole out of its breast |
| deep_serpent | 2.9 / 3.8 | the lantern, where it went out |
| den_mother | 2.7 / 3.4 | the spearhead out of her hump |
| bog_hag | 3.0 / 3.9 | the lamp off her pole |
| naga_oracle | 3.1 / 3.8 | the gem out of her crown |
| basilisk | 2.3 / 3.9 | one stone eye, the left |
| cult_hierophant | 3.0 / 3.9 | the mask, where it rolled to |
| flood_spirit | 2.6 / 3.8 | the bell |
| grey_lady | 2.9 / 3.8 | the wreath of dry flowers |
| house_founder | 2.4 / 3.9 | the chain with the first key |
| rat_king | 1.5 / 2.75 | the crown |
| bandit_captain | 1.8 / 2.7 | the bolt head out of his knee |
| thorn_queen | 3.1 / 3.8 | the white flower |
| ember_wyrm | 2.3 / 3.6 | the last ember, where it rolled to |
| rime_wight | 2.8 / 3.8 | the crown |
| hive_queen | 2.7 / 3.8 | a sealed cell of old wax, a silver ring in it |

## Open

- The hierophant's face goes with the phase: the coats `second` and `third` are the same man with another face to the front, and
  `DungeonBestiary.show_phase` turns it with the clip `signature`; the host has to call it (DB).
- LOOK AWAY for a player who is locked on, agreed with weapons and not built yet: the lock lets go when the wind-up begins and
  comes back after the gaze; a guard raised towards the boss counts as looking away, at the cost of half one's wind.
- The thing taken from the body: the creatures lane makes it and says where it lies, DB the rule and the save.
- The names of the strokes and how one that changes half way is timed: weapons and DB.
- The people among them wear the people lane's figure.
