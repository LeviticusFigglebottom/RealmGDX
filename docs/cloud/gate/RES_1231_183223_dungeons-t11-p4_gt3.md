# Result 1231_183223_dungeons-t11-p4_gt3 (final, 18:42 UTC, by GT3)
- branch: claude/prod-dungeons-trial11-p4 @ b21b8d146; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**c, the film with the dodge (journey 1): he is beaten in 28 s, health 40 of 100; 9 of 11 rows green.** One of his three people fights at a time in the whole film, never two (AT lines).

- **BE3 "the HUD has his name and his words" is red, and it is the game's:** when he rises the only toast is the new "The dead along the walls draw back. He will have you to himself first." (`stand_back` in home_site.json). The words of his rising, which carry his name, ("... rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?"") stood there on trial7 and trial8 and are now nowhere in the log, not later either.
- **BE4 "the hoard is his, and the HUD says what is in it" is red as on trial8:** no toast names the hoard ("You take The Mound-King's Ring ..." is only in `db_loot_last`). On trial7 the row was green by luck; RES_1231_181045_dungeons-film-p4_gt3 says why.
- One object is leaked at exit.

**d, the same with --lock: he is beaten in 30 s, health 46 of 100; the same two rows red, 9 of 11.** Both runs start alike, so the lock is the only difference.
- **Two of his people fight at once for three looks, 32.1 to 32.7 s (AT 106 to 108, phase 2, king at 36), with a limit of one.** It ends only because the king falls. In c it never happens.
- **The lock takes the wrong one first:** from 0.3 s, when none of his people fights yet (AT: 0 of 3), to 11.1 s it holds barrow_skeleton_1, not the king; the king loses nothing until 11.7 s. Then it holds the king to his end at 33.3 s. Without the lock the king was down to 147 by 9.9 s.
- The lens: every fifth LENS line is below, with what is locked.
- One object leaked at exit here too.

**Every line, whole, of the runs that have ended:**

c_king_film_dodge
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
AT 000 0.3 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
LENS 000 view tp profile explore pitch -0.24 back 4.51 up 2.34 locked '' hero at y inf king head at y inf dark false light near 0.0
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
AT 001 0.6 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 002 0.9 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 003 1.2 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 004 1.5 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 005 1.8 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
LENS 005 view tp profile explore pitch -0.24 back 3.39 up 2.63 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 006 2.1 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 007 2.4 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 008 2.7 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 009 3.0 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.6
AT 010 3.3 s king 292 hero 100 people fighting 0 of 3 phase 0 hold 0.3
LENS 010 view tp profile explore pitch -0.24 back 6.86 up 3.11 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 011 3.6 s king 292 hero 100 people fighting 0 of 3 phase 0 hold 0.1
HURT 3.7 s by site_0/hero_room/draugr#0: 11 (hit), health 89, frame 12
AT 012 3.9 s king 292 hero 89 people fighting 0 of 3 phase 0 hold 0.0
AT 013 4.2 s king 292 hero 89 people fighting 0 of 3 phase 0 hold 0.0
AT 014 4.5 s king 267 hero 89 people fighting 0 of 3 phase 0 hold 0.0
AT 015 4.8 s king 267 hero 89 people fighting 0 of 3 phase 0 hold 0.0
LENS 015 view tp profile explore pitch -0.24 back 6.84 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 016 5.1 s king 267 hero 89 people fighting 0 of 3 phase 0 hold 0.5
AT 017 5.4 s king 220 hero 89 people fighting 0 of 3 phase 0 hold 0.2
HURT 5.6 s by site_0/hero_room/draugr#0: 11 (hit), health 79, frame 18
AT 018 5.7 s king 220 hero 79 people fighting 0 of 3 phase 0 hold 0.0
AT 019 6.0 s king 220 hero 79 people fighting 0 of 3 phase 0 hold 0.0
AT 020 6.3 s king 220 hero 79 people fighting 0 of 3 phase 0 hold 0.0
LENS 020 view tp profile explore pitch -0.24 back 6.82 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 021 6.6 s king 197 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 022 6.9 s king 197 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 023 7.2 s king 192 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 024 7.5 s king 192 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 025 7.8 s king 192 hero 79 people fighting 1 of 3 phase 1 hold 0.0
LENS 025 view tp profile explore pitch -0.24 back 6.83 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 026 8.1 s king 186 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 027 8.4 s king 186 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 028 8.7 s king 181 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 029 9.0 s king 181 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 030 9.3 s king 176 hero 79 people fighting 1 of 3 phase 1 hold 0.0
LENS 030 view tp profile explore pitch -0.24 back 6.86 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 031 9.6 s king 176 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 032 9.9 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 033 10.2 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 1.1
AT 034 10.5 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.8
AT 035 10.8 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.5
LENS 035 view tp profile explore pitch -0.24 back 6.82 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 036 11.1 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.3
AT 037 11.4 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 038 11.7 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 039 12.0 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 040 12.3 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
LENS 040 view tp profile explore pitch -0.24 back 4.62 up 2.39 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 041 12.6 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 042 12.9 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 043 13.2 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 044 13.5 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.0
AT 045 13.8 s king 147 hero 79 people fighting 1 of 3 phase 1 hold 0.5
LENS 045 view tp profile explore pitch -0.24 back 6.83 up 3.12 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 046 14.1 s king 109 hero 79 people fighting 1 of 3 phase 1 hold 0.3
AT 047 14.4 s king 109 hero 79 people fighting 1 of 3 phase 1 hold 0.0
HURT 14.4 s by site_0/hero_room/draugr#0: 12 (hit), health 66, frame 48
AT 048 14.7 s king 109 hero 66 people fighting 1 of 3 phase 1 hold 0.0
AT 049 15.0 s king 109 hero 66 people fighting 1 of 3 phase 1 hold 0.0
AT 050 15.3 s king 84 hero 66 people fighting 1 of 3 phase 2 hold 0.0
LENS 050 view tp profile explore pitch -0.24 back 6.88 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 051 15.6 s king 84 hero 66 people fighting 1 of 3 phase 2 hold 0.0
AT 052 15.9 s king 78 hero 66 people fighting 1 of 3 phase 2 hold 0.0
AT 053 16.2 s king 78 hero 66 people fighting 1 of 3 phase 2 hold 0.0
AT 054 16.5 s king 78 hero 66 people fighting 1 of 3 phase 2 hold 0.0
HURT 16.7 s by barrow_skeleton_1: 6 (hit), health 60, frame 55
AT 055 16.8 s king 78 hero 60 people fighting 1 of 3 phase 2 hold 0.0
LENS 055 view tp profile explore pitch -0.24 back 4.48 up 2.50 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 056 17.1 s king 78 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 057 17.4 s king 78 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 058 17.7 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 059 18.0 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 060 18.3 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
LENS 060 view tp profile explore pitch -0.24 back 4.55 up 2.82 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 061 18.6 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 062 18.9 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 063 19.2 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.6
AT 064 19.5 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.3
AT 065 19.8 s king 73 hero 60 people fighting 1 of 3 phase 2 hold 0.0
LENS 065 view tp profile explore pitch -0.24 back 6.79 up 3.12 locked '' hero at y inf king head at y inf dark true light near 0.0
HURT 19.8 s by site_0/hero_room/draugr#0: 14 (hit), health 46, frame 66
AT 066 20.1 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 067 20.4 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 068 20.7 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 069 21.0 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 070 21.3 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
LENS 070 view tp profile explore pitch -0.24 back 3.84 up 2.75 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 071 21.6 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 072 21.9 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 073 22.2 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.0
AT 074 22.5 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 1.0
AT 075 22.8 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 1.2
LENS 075 view tp profile explore pitch -0.24 back 4.91 up 2.52 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 076 23.1 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.9
AT 077 23.4 s king 73 hero 51 people fighting 1 of 3 phase 2 hold 0.6
HURT 23.4 s by barrow_skeleton_1: 5 (hit), health 45, frame 78
AT 078 23.7 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.4
AT 079 24.0 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.1
AT 080 24.3 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.0
LENS 080 view tp profile explore pitch -0.24 back 6.24 up 3.15 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 081 24.6 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.0
AT 082 24.9 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.0
AT 083 25.2 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.0
AT 084 25.5 s king 73 hero 45 people fighting 1 of 3 phase 2 hold 0.0
HURT 25.8 s by barrow_skeleton_1: 6 (hit), health 40, frame 85
AT 085 25.8 s king 73 hero 40 people fighting 1 of 3 phase 2 hold 0.0
LENS 085 view tp profile explore pitch -0.24 back 4.66 up 2.34 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 086 26.1 s king 73 hero 40 people fighting 1 of 3 phase 2 hold 0.0
AT 087 26.4 s king 73 hero 40 people fighting 1 of 3 phase 2 hold 0.0
AT 088 26.7 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 089 27.0 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.6
AT 090 27.3 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.3
LENS 090 view tp profile explore pitch -0.24 back 6.37 up 3.03 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 091 27.6 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 092 27.9 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 093 28.2 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 094 28.5 s king 73 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 095 28.8 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 0.5
LENS 095 view tp profile explore pitch -0.24 back 6.87 up 3.09 locked '' hero at y inf king head at y inf dark true light near 0.0
AT 096 29.1 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 0.3
AT 097 29.4 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 098 29.7 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 099 30.0 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 100 30.3 s king 35 hero 40 people fighting 0 of 3 phase 2 hold 1.4
LENS 100 view tp profile explore pitch -0.24 back 6.84 up 3.10 locked '' hero at y inf king head at y inf dark false light near 0.0
AT 101 30.6 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 1.1
AT 102 30.9 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.9
AT 103 31.2 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.6
AT 104 31.5 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.3
AT 105 31.8 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
LENS 105 view tp profile explore pitch -0.24 back 5.79 up 2.85 locked '' hero at y inf king head at y inf dark false light near 2.6
AT 106 32.1 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 107 32.4 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 108 32.7 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 109 33.0 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 110 33.3 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
LENS 110 view tp profile explore pitch -0.24 back 4.54 up 2.35 locked '' hero at y inf king head at y inf dark false light near 2.1
AT 111 33.6 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 112 33.9 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 113 34.2 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 114 34.5 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 28 s -- health 40 of 100, his blows { "hit": 4, "dodged": 3, "missed": 1 }, he has 0 left
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
AT 115 34.8 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
LENS 115 view tp profile explore pitch -0.24 back 4.67 up 2.35 locked '' hero at y inf king head at y inf dark false light near 0.4
AT 116 35.1 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
AT 117 35.4 s king 0 hero 40 people fighting 0 of 3 phase 2 hold 0.0
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 9/11 PASS, 2 FAIL
```

d_king_film_dodge_lock
```
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
AT 000 0.3 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
LENS 000 view tp profile locked pitch -0.33 back 4.12 up 2.64 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
AT 001 0.6 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 002 0.9 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 003 1.2 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 004 1.5 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 005 1.8 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
LENS 005 view tp profile locked pitch -0.46 back 4.10 up 2.96 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 006 2.1 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 007 2.4 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 008 2.7 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 009 3.0 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 010 3.3 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
LENS 010 view tp profile locked pitch -0.51 back 4.33 up 3.25 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 011 3.6 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 012 3.9 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 013 4.2 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 014 4.5 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 015 4.8 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.5
LENS 015 view tp profile locked pitch -0.51 back 4.33 up 3.25 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 016 5.1 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.2
AT 017 5.4 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 018 5.7 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 019 6.0 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 020 6.3 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.8
LENS 020 view tp profile locked pitch -0.52 back 4.40 up 3.26 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 021 6.6 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.4
AT 022 6.9 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.1
AT 023 7.2 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 024 7.5 s king 330 hero 100 people fighting 0 of 3 phase 0 hold 0.0
AT 025 7.8 s king 330 hero 100 people fighting 1 of 3 phase 0 hold 0.0
LENS 025 view tp profile locked pitch -0.46 back 4.81 up 3.23 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 026 8.1 s king 330 hero 100 people fighting 1 of 3 phase 0 hold 0.0
AT 027 8.4 s king 330 hero 100 people fighting 1 of 3 phase 0 hold 0.0
AT 028 8.7 s king 330 hero 100 people fighting 1 of 3 phase 0 hold 0.0
HURT 8.9 s by barrow_skeleton_1: 6 (hit), health 94, frame 29
AT 029 9.0 s king 330 hero 94 people fighting 1 of 3 phase 0 hold 0.0
AT 030 9.3 s king 330 hero 94 people fighting 1 of 3 phase 0 hold 0.0
LENS 030 view tp profile locked pitch -0.45 back 4.86 up 3.19 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 031 9.6 s king 330 hero 94 people fighting 1 of 3 phase 0 hold 0.0
AT 032 9.9 s king 330 hero 94 people fighting 1 of 3 phase 0 hold 0.0
AT 033 10.2 s king 330 hero 94 people fighting 1 of 3 phase 0 hold 0.0
AT 034 10.5 s king 330 hero 94 people fighting 0 of 3 phase 0 hold 0.0
AT 035 10.8 s king 330 hero 94 people fighting 0 of 3 phase 0 hold 0.0
LENS 035 view tp profile locked pitch -0.52 back 4.81 up 3.43 locked 'barrow_skeleton_1' hero at y inf king head at y inf dark false light near 0.0
AT 036 11.1 s king 330 hero 94 people fighting 0 of 3 phase 0 hold 0.0
AT 037 11.4 s king 330 hero 94 people fighting 0 of 3 phase 0 hold 1.5
AT 038 11.7 s king 290 hero 94 people fighting 0 of 3 phase 0 hold 1.2
AT 039 12.0 s king 290 hero 94 people fighting 0 of 3 phase 0 hold 0.9
AT 040 12.3 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.7
LENS 040 view tp profile locked pitch -0.17 back 4.23 up 3.25 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 041 12.6 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.4
AT 042 12.9 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.1
AT 043 13.2 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.0
AT 044 13.5 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.0
AT 045 13.8 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.0
LENS 045 view tp profile locked pitch -0.22 back 4.81 up 3.08 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 046 14.1 s king 244 hero 94 people fighting 0 of 3 phase 0 hold 0.7
AT 047 14.4 s king 205 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 048 14.7 s king 205 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 049 15.0 s king 200 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 050 15.3 s king 200 hero 94 people fighting 1 of 3 phase 1 hold 0.0
LENS 050 view tp profile locked pitch -0.14 back 4.74 up 3.11 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 051 15.6 s king 200 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 052 15.9 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 053 16.2 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 054 16.5 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 055 16.8 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
LENS 055 view tp profile locked pitch -0.21 back 4.71 up 3.20 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 056 17.1 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 057 17.4 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 058 17.7 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.4
AT 059 18.0 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.1
AT 060 18.3 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
LENS 060 view tp profile locked pitch -0.22 back 4.62 up 3.18 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 061 18.6 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 062 18.9 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 063 19.2 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
AT 064 19.5 s king 195 hero 94 people fighting 1 of 3 phase 1 hold 0.0
HURT 19.7 s by barrow_skeleton_2: 6 (hit), health 88, frame 65
AT 065 19.8 s king 195 hero 88 people fighting 1 of 3 phase 1 hold 0.0
LENS 065 view tp profile locked pitch -0.21 back 4.70 up 3.13 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 066 20.1 s king 195 hero 88 people fighting 1 of 3 phase 1 hold 0.0
AT 067 20.4 s king 195 hero 88 people fighting 1 of 3 phase 1 hold 0.0
AT 068 20.7 s king 157 hero 88 people fighting 1 of 3 phase 1 hold 1.4
AT 069 21.0 s king 157 hero 88 people fighting 1 of 3 phase 1 hold 1.1
AT 070 21.3 s king 117 hero 88 people fighting 1 of 3 phase 1 hold 0.8
LENS 070 view tp profile locked pitch -0.19 back 4.72 up 3.13 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 071 21.6 s king 117 hero 88 people fighting 1 of 3 phase 1 hold 0.6
AT 072 21.9 s king 117 hero 88 people fighting 1 of 3 phase 1 hold 0.3
HURT 22.2 s by site_0/hero_room/draugr#0: 21 (hit), health 67, frame 73
AT 073 22.2 s king 117 hero 67 people fighting 1 of 3 phase 1 hold 0.0
AT 074 22.5 s king 117 hero 67 people fighting 1 of 3 phase 1 hold 0.0
AT 075 22.8 s king 117 hero 67 people fighting 1 of 3 phase 1 hold 0.0
LENS 075 view tp profile locked pitch -0.19 back 4.77 up 3.09 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 076 23.1 s king 88 hero 67 people fighting 1 of 3 phase 2 hold 0.0
AT 077 23.4 s king 88 hero 67 people fighting 1 of 3 phase 2 hold 0.0
AT 078 23.7 s king 88 hero 67 people fighting 1 of 3 phase 2 hold 0.0
AT 079 24.0 s king 88 hero 67 people fighting 1 of 3 phase 2 hold 0.0
HURT 24.2 s by barrow_skeleton_2: 6 (hit), health 62, frame 80
AT 080 24.3 s king 88 hero 62 people fighting 1 of 3 phase 2 hold 0.0
LENS 080 view tp profile locked pitch -0.16 back 5.00 up 2.96 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark false light near 0.0
AT 081 24.6 s king 88 hero 62 people fighting 1 of 3 phase 2 hold 0.0
AT 082 24.9 s king 88 hero 62 people fighting 1 of 3 phase 2 hold 0.0
AT 083 25.2 s king 83 hero 62 people fighting 1 of 3 phase 2 hold 0.0
AT 084 25.5 s king 83 hero 62 people fighting 1 of 3 phase 2 hold 0.0
AT 085 25.8 s king 83 hero 62 people fighting 1 of 3 phase 2 hold 0.0
LENS 085 view tp profile locked pitch -0.14 back 4.71 up 3.08 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark true light near 0.0
HURT 25.9 s by barrow_skeleton_2: 6 (hit), health 56, frame 86
AT 086 26.1 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 087 26.4 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 088 26.7 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 089 27.0 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.4
AT 090 27.3 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.1
LENS 090 view tp profile locked pitch -0.19 back 5.07 up 3.00 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark true light near 0.0
AT 091 27.6 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 092 27.9 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 093 28.2 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.0
AT 094 28.5 s king 83 hero 60 people fighting 1 of 3 phase 2 hold 0.5
AT 095 28.8 s king 36 hero 60 people fighting 1 of 3 phase 2 hold 0.3
LENS 095 view tp profile locked pitch -0.17 back 5.60 up 3.10 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark true light near 0.0
AT 096 29.1 s king 36 hero 60 people fighting 1 of 3 phase 2 hold 0.0
HURT 29.1 s by site_0/hero_room/draugr#0: 14 (hit), health 46, frame 97
AT 097 29.4 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.0
AT 098 29.7 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.0
AT 099 30.0 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.0
AT 100 30.3 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 1.1
LENS 100 view tp profile locked pitch -0.18 back 5.12 up 3.10 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark true light near 0.0
AT 101 30.6 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 1.1
AT 102 30.9 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.8
AT 103 31.2 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.5
AT 104 31.5 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.2
AT 105 31.8 s king 36 hero 46 people fighting 1 of 3 phase 2 hold 0.0
LENS 105 view tp profile locked pitch -0.24 back 4.97 up 3.18 locked 'site_0/hero_room/draugr#0' hero at y inf king head at y inf dark true light near 0.0
AT 106 32.1 s king 36 hero 46 people fighting 2 of 3 phase 2 hold 0.0
AT 107 32.4 s king 36 hero 46 people fighting 2 of 3 phase 2 hold 0.0
AT 108 32.7 s king 36 hero 46 people fighting 2 of 3 phase 2 hold 0.0
AT 109 33.0 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.5
AT 110 33.3 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.2
LENS 110 view tp profile explore pitch -0.13 back 5.20 up 3.03 locked '' hero at y inf king head at y inf dark true light near 2.0
AT 111 33.6 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 112 33.9 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 113 34.2 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 114 34.5 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 115 34.8 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
LENS 115 view tp profile explore pitch -0.24 back 4.54 up 2.35 locked '' hero at y inf king head at y inf dark true light near 2.6
AT 116 35.1 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 117 35.4 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 118 35.7 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 119 36.0 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 120 36.3 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
LENS 120 view tp profile explore pitch -0.24 back 4.54 up 2.35 locked '' hero at y inf king head at y inf dark true light near 1.2
AT 121 36.6 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 30 s -- health 46 of 100, his blows { "missed": 3, "dodged": 3, "hit": 2 }, he has 0 left
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
AT 122 36.9 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 123 37.2 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 124 37.5 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
AT 125 37.8 s king 0 hero 46 people fighting 0 of 3 phase 2 hold 0.0
LENS 125 view tp profile explore pitch -0.24 back 4.55 up 2.35 locked '' hero at y inf king head at y inf dark true light near 0.0
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 9/11 PASS, 2 FAIL
```

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: c_king_film_dodge, d_king_film_dodge_lock

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| c_king_film_dodge | **red** | 197 | 5.0 | 1 |
| d_king_film_dodge_lock | **red** | 197 | 4.9 | 1 |

c_king_film_dodge:
```
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
SUMMARY: 9/11 PASS, 2 FAIL
```

d_king_film_dodge_lock:
```
  [FAIL] BE3 the HUD has his name and his words -- The dead along the walls draw back. He will have you to himself first.
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
SUMMARY: 9/11 PASS, 2 FAIL
```
