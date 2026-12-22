# Cloud DB: what the player reaches, and how

(Each part of lane DB adds its own section; this branch holds `## Difficulty`.)

## Difficulty

Details: `docs/cloud/db/DIFFICULTY.md`. Proof: `game/world/dungeons/db/tests/test_delve_e2e.gd` (from the title, region
on, player keys only) and `test_delve_settings.gd` (unit, planted faults).

### The player's path

1. **Title -> New Journey.** The New Journey page lists "The places below" among the basic rules (beside "How hard a
   fight is"); its options read Lantern lit, Wayfarer, Old blood, No quarter, with the rule's player words under it.
   Left alone: Wayfarer's road. (Reachable: menu row; e2e NJ sets it on the page's model, `M6SchemaConfig.set_knob`.)
2. **Into the world (REALM_REGION=1).** The setting travels in the journey's overrides (saved, kept by Continue).
3. **Town talk.** Talk to someone in the settlement nearest a dungeon: the opening news line tells of it, in the
   setting, for you ("They say Padruig's Hall, the haunted manor by Draunbrook, is a small place, under the hour, and
   nothing a careful soul need fear."). (Reachable: the interact key on a resident; e2e checks the rumour lands in that
   settlement's news.)
4. **At the mouth.** Walk up to a dungeon entrance: the prompt is two lines, `[E] Go down into the <site> near <town>`
   and the reading: signs at the entrance, size, danger for you (or your party), the setting's name. (Reachable: the
   move keys and the prompt; e2e MOUTH.)
5. **Down.** The interact key: the level's dwellers carry the setting (wits, numbers, damage, tells). On each level
   reached first, the setting's supplies go into your pack with a toast. In Lantern lit a heavy blow is called
   ("Deserter draws back for a heavy blow!"). (Reachable; e2e IN.)
6. **Falling.** Go down in a fight below: after the down you wake a step out of the mouth you went in by, and the story
   is told (dragged out by a companion, found by someone from the town, thrown out robbed, held prisoner and escaped).
   The journal has it, the notice feed has a deed, the town tells it, the save keeps it for you and for the place.
   (Reachable; e2e FALL, SAVE.)

### What is reachable, only a panel, missing

| Thing | State |
|---|---|
| Choosing a setting | Live: New Journey's basic rules |
| Wits, numbers, damage, tells in a site dungeon | Live (region on); the barrow and the wild lairs are unchanged on purpose |
| Party scaling | Live for co-op slots below; companions/war band do not go below (missing: their bodies underground) |
| Reading at the mouth | Live, words in the prompt; the arch is not dressed with the signs (missing: PC dressing) |
| Town rumour | Live through SettlementTalk's news (one news line a talk) |
| Supplies | Live, once a level per player |
| Defeat story | Live, region on, in site levels; the barrow's own defeat path is unchanged |

### Photograph (PC, GPU)

- New Journey page, basic rules, the row "The places below" open on Old blood (its words under it), 16:9 and 21:9.
- Region on, seed of the e2e (`test_delve_e2e`, first mouth with dwellers near the start town): stand 3 m from the
  mouth facing it at dusk; the two-line prompt with the reading; the same with Old blood and No quarter (the danger
  band should climb).
- Below, Lantern lit, the entry room: the supplies toast on arrival; then stand by a pack: the "draws back for a heavy
  blow!" toast with the wind-up ring; compare the wind-up with No quarter (shorter, no call).
- After a fall: the hero a step out of the mouth, the story toast, then the journal page "Fallen in the ..." and the
  town's resident saying it.
- For the dressing lane: what the arch could show per band (0 cold hearth, 1 scattered old bones, 2 fresh claw marks, 3
  a warning post with a skull, 4 a heap of bones) and per faction (banners, chalk signs, webs...): words are in
  `data/themes/fantasy/dungeons/delve_text.json`.
