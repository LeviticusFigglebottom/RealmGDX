# The Sunken Vault's lodgers (spec ledger P42, P41)

What a player meets in the default game, past the arch in the hall's south wall and through the guardroom. The hall's
bones (`VaultFight`) are as they were; the lodgers are a second `DungeonBestiary` on their own rooms
(`game/scenes/dungeon/vault_lodgers.gd`), and `VaultFoes` hands the hero's swing, lock and hit-feel both.

## The ooze that eats metal (P42)

- **The clue.** On the guardroom's side of the barred gate lies what is left of a sword, on pitted flags with a wet trail
  under the gate; within 2.4 m a line says so, once.
- **The ooze** sleeps at the far end of the cell block (out of earshot from the gate), slow (0.8 m/s) and tough (130
  health): `encounter_tuning.json` kinds.ooze.
- **It eats metal**: an iron, steel, copper or bronze weapon that strikes it, the metal thing that holds it off, and the
  metal armour over the chest that it touches each take one step of corrosion (five at most) by the ledger's own command
  `corrode_item` -> `ItemModel.apply_corrosion`, and 8% of the thing's durability with it (`wear_item`), so a badly eaten
  blade is a worse blade. Wood, bone, hide, cloth, silver and gold take none.
- **The card** says it: "Spotted / Pitted / Deeply pitted / Eaten / Eaten through with rust: a smith can clean it"
  (`ItemCard.warnings`). The pack is the journey's own, so it is so at home and in the save; a smith's repair clears it.
- The answer: a club, a staff, a bone blade, or walking round it.

Proof: `test_vault_lodgers` 7/7 (three strikes with iron: three steps, on the card; wood and bone none; its touch on a
breastplate and none on a jerkin; the way there on foot, no locked door; planted: an ooze that eats wood).

## The hearth drake that breathes fire (P41)

- **Where**: the question room behind the cell block, nested in straw strewn edge to edge over its floor: live matter in
  the room's own MatterSim arena (4 m x 4 m, `VaultBestiary._build_arenas`), some 900 cells of it. Warm air and the smell
  of singed straw under the door, once, before it.
- **The breath** (`game/scenes/dungeon/vault_bestiary.gd`): from 1.4 to 4.5 m it stops and draws breath for 1.4 s (the
  attack's own wind-up in `archetypes.json`), its throat glowing, at the place where he stood when it began; then
  `SimReactor.drake_fire_breath` along that line. Who has stepped aside is not touched. One breath in five seconds;
  nearer it bites. Its numbers: `encounter_tuning.json` encounters.vault (78 health, 10 a bite, x1.5 the breath).
- **The straw catches and the fire goes on by itself** (MatterSim): 2 m from where it was lit in twelve seconds, no second
  breath. It hurts whoever stands in it: the hero by MonsterAI's fire hazard, the drake by `_burn_in_arena`.
- **So he can use it**: a drake drawn into its own burning nest loses its 78 health in five seconds.
- MonsterAI's own breath (it comes with no warning) is taken off this body; every other fire-breather is as it was.

Proof: `test_vault_fire` 7/7 (drawn breath and its answer, straw lit, the fire's own spread, the drake dead of it, the way
there on foot; planted: a breath without heat).

## The crypt: an ice wight and a storm eel (P43)

- **Where**: the crypt under the Sunken Chapel (from the hall by the crack in its north wall, then down the stair behind the
  north pews; or from below, by the inn's cellar, the drains and the ossuary channel): the wight among the sarcophagi, the eel in the flooded south aisle, 3.5 m by 1.1 m of real water. That
  water is live matter (`VaultColdBestiary.flood`: the crypt's own MatterSim arena, water where the builder laid water).
- **Warned**: rime on the lower steps and smoking breath (a line on the stair); a dead rat with its fur on end in water that
  ticks (a line at the edge). Neither has moved yet.
- **The wight's breath**: from 1.3 to 4.2 m it draws in the cold for 1.5 s, lit, told, then lets it go along the line where
  he stood. `MatterSim.add_heat` takes the heat out of what lies there: water becomes ice, and thaws by itself. Who has
  stepped aside is not touched; who stands with wet feet is hurt more.
- **The eel's storm**: it never leaves the water and bites nobody on dry stone; it comes as near as the water lets it. He need only stand at the brink (0.9 m) and it gathers for 1.7 s, the water
  lit from below, then `MatterSim.discharge`: the charge runs as far as the water conducts it, and whoever stands in charged
  water is struck. The answer is to get his feet out. Dry stone and ice carry nothing.
- **Turned on them**: a breath drawn across the water shuts the eel in ice: it cannot move or gather, the ice eats its health,
  and it stands open to a blade. A wight that wades after him is struck by the eel and reels for 2.6 s.
- No guard holds either. Numbers: `encounter_tuning.json` encounters.vault (wight 96 health, 11 a blow; eel 52, 9).
- The eel wears the giant serpent's body at a fifth of its size. **For the creatures lane:** a body of its own, `storm_eel`:
  two metres, low, blue-black, a row of pale lights along the flank that can brighten.

- **The way there** was too narrow for a body: the crack 0.5 m wide at the floor, the gap between the pews and the stair's rail
  0.4 m, and each step a voxel higher than he climbs. `DungeonChapel.ease_ways` opens the crack to 1.1 m, begins the rail past
  the first tread and cuts each riser in two. It works on the volume after it is built or read, so the shipped copy of the
  Vault is the same file.

Proof: `test_vault_crypt_walk` (by keys, from where the Vault sets him down: 37 m to the crypt, the wight's first or third breath shuts the
eel in ice after 7 and 23 s in two runs, out again with 85 and 39 of 100 health, no jump; `-- plant=crack` is red); `test_vault_cold` (both answers, both turnings, the thaw, ice as an insulator; planted: a breath without cold, a charge
on dry stone).

**To photograph** (vault, any seed): the crypt from the stair's foot; the aisle as the eel gathers (1 s in); the ice a second after
the wight's breath, with the eel in it.

Not done: an ooze does not yet split when cut (its data says it does); the clue's sword is a tinted stand-in; it, the straw,
the glow and the flame were never looked at on a GPU; nobody but the tests has fought either of them by keys; what a lodger leaves is told by nobody and goes into no pack, as with the hall's bones.
