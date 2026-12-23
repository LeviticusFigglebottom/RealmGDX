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

Not done: an ooze does not yet split when cut (its data says it does); the clue's sword is a tinted stand-in; it, the straw,
the glow and the flame were never looked at on a GPU; nobody but the tests has fought either of them by keys; what a lodger leaves is told by nobody and goes into no pack, as with the hall's bones.
