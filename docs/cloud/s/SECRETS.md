# Secrets with fair clues (cloud S, brief item 4)

`game/world/dungeons/blueprint/site_secrets.gd` (`SiteSecrets`) reads a plan and its furnishing and never changes the
plan. Words: `data/themes/fantasy/dungeons/furnish_text.json` `secrets`. Gate: `test_site_secrets.gd`.

| what | where | how the player learns of it |
|---|---|---|
| hidden door (SiteMission secret) | the secret edge | its **tell** beside the door, at the outer room's blueprint clue spot nearest the door: a draught, a newer brick, scrapes, heaped bones (the mission's `tell`) |
| the same door, a second time | away from it | a **torn plan** in an earlier room of the level (smaller depth, reached without any secret door) naming the room and the wall; when the level has no earlier room, a **rumour** told in the nearest settlement |
| hidden cache (tier 2 and up, one per level) | a loot spot of a dead-end room with no reward | **scrapes** swept in an arc on the floor at the spot |
| shortcut back to the entrance | the one-way door, or the lift / rope foot in the entrance room | a **mark** on its barred side: the door is barred from the other side; a lift cage or rope hangs there |
| lore that rewards reading | one note or inscription per level at a clue spot of a reached room | tells who built the place, when and for what (from the programme's `built_for` and the era layers), and **reveals** the level's first secret or its cache |

Fairness (`SiteSecrets.check`): every secret and cache needs a clue the player meets before it: a rumour, or a clue in
a room reached from the level entry without crossing any secret edge and not inside the secret room itself. Planted
faults in the test: a clue moved behind its own secret, a secret stripped of its clues, a cache without its tell.

Measured over 13 kinds x 18 seeds x tiers 1-6 (all kinds' furnishings at the time of writing): 537 secrets, each with
its tell; 470 second clues by torn plan and 67 by rumour; 639 caches; 945 lore notes, 790 of them revealing something;
234 shortcuts, each marked.

Live: the clue, cache, mark and lore points are used with the interact key in a site level (REACH.md, "Hooks").
