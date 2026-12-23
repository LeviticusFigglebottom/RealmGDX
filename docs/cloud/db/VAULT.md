# The Sunken Vault's lodgers (spec ledger P42)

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

Not done: an ooze does not yet split when cut (its data says it does); the clue's sword is a tinted stand-in, not looked
at on a GPU; what a lodger leaves is told by nobody and goes into no pack, as with the hall's bones.
