# Result 0101_095507_dungeons-rjbase_gt3 (FINAL, 10:12 UTC, by GT3)
- branch: claude/cloud-db-steps @ 069d9e52e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_rumours_journey on the base 069d9e52e9: PASS.** Of the rows red on 7b42c92862 (RJ4, RJ5, RJ6, RJ8, RJ10), red here already: none.
```
PASS RJ1 the rumours provider and the slot subsystems are live
PASS RJ2 walking reveals the fog and the road underfoot  [cells 0 -> 25 roads ["south_watchtower_switchback", "west_bridge_mill"]]
PASS RJ3 E in front of Marta opens a talk with her  [key marta_quillfeather]
PASS RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [Travellers talk of it: there is light in the Lamplit Howe at night, going down and down. Half a mile north-east along the road to Halafell. | mark: they say there is light 
PASS RJ4b the road it lies along is on the map  [road_2]
PASS RJ5 Marta tells at most 3 a day, then retells  [told 3 last Still what I said: there is light in the Lamplit Howe at night, going down and down. Half a mile north-east along the road to Halafell.]
PASS RJ6 walking there resolves the rumour and rewords its mark  [howe -> true: The Lamplit Howe: as told]
PASS RJ7 reading the signpost puts its roads and their places on the map  [[@interact] Read the signpost | posts 14 | roads ["east_caravan_highroad", "north_quarry_road", "south_watchtower_switchback", "west_bridge_mill"] | marks 1]
PASS RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["matters:claim", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:re
PASS RJ9 the map screen's world pins carry the marks  [pins 18 rumour pins 11]
PASS RJ10 quick load brings back the map and the rumour book as saved  [map add49143/add49143 book fcf28c57/fcf28c57]
PASS RJ11 planted fault: a rumour about a place that does not exist resolves false  [false]
```

On 7b42c92862 it is red in all three runs (GT10 two, GT3 one). What the row RJ8 prints there tells where it goes wrong: Marta offers `["scene:row:who", "scene:row:bed", "farewell"]`, the rows of her scene of the first evening, and here `["matters:claim", "errand:ask", "topic:rumours", "topic:people", ...]`, her usual page. So on the newer commit the test never comes to her rumours; RJ4, RJ5, RJ6 and RJ8 follow from that. Neither commit holds PEOPLE's menu. **FINAL.**

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_rumours_journey

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_rumours_journey | PASS | 653 | 5.2 | 1 |
