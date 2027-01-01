# Result 0101_002121_quests-uu_gt3 (part, 2 to come, 00:26 UTC, by GT3)
- branch: claude/prod-quests-p4 @ edaa4de8d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_hurt_on_the_way, test_orientation_live.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_to_the_crag | **killed (memory?)** | 218 | 4.8 | 1 |

test_to_the_crag:
```
PASS TC0 Marta has his word -- { "open": true, "pages": [["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:look", "scene:row:bed", "scene:row:go", "scene:row:no", "farewell"]], "most": 5, "scene": "SS", "took": ["who", "go"], "how": "keys", "prompt": "", "called": "Wilkin?", "words": "Wilkin? ... No. I\'m sorry, I took you for somebody else. Come in and sit down. I\'m Marta, this is my h
PASS TC5 no card repeats the talk (wilkin_card) -- 
    HITCH 3116 ms at d1 20:00 ()
  [d1 20:00 +300m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Ask Ser Aldric about the crag.' | prompt '[@interact] Talk to Marta Quillfeather' | panel '' | quests +["Wilkin\'s Wagon"] -["A Bed for the Night"]; markers +["Ser Aldric\'s yard"] -[] | slow 3116 ms
    GOAL [d1 20:00 +300m] 'Ser Aldric is here tonight. Ask him about the crag.'
PASS TC4 Ser Aldric at a table: the aim says he may be asked -- Ser Aldric is here tonight. Ask him about the crag.
  [d2 09:00 +1080m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Ser Aldric is here tonight. Ask him about the crag.' | prompt '[@interact] Ask for a bed for the night' (HUD '[@interact] Talk to Pip Larkspur') | panel '' | rumours 3->4 | slow 63 ms
    TOAST [d2 09:00 +1080m] Hawise Tanner is on the road to Ithenholt with flour from Belorgard.
    GOAL [d2 09:00 +1080m] 'Ask Ser Aldric about the crag.'
    TOAST [d2 09:02 +1082m] A proclamation is nailed to the notice board: The collector of the Empire of Caelenwyn
    TOAST [d2 09:06 +1086m] Two people from Bramilholt are on the road to the pass. They have had trouble there, and are glad of anyone who listens.
  [d2 09:10 +1090m] (-22,-16) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Ask Ser Aldric about the crag.' | prompt '' | panel '' |  | slow 83 ms
```
