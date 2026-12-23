# Result 1223_154408_saddlefind (final)
- branch: claude/pc-one-batch5 @ b8ae65db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0

**Yes: on b8ae65db, with slopes-keep in it, FIND passes; test_valley_saddle is green, passed=55 failed=0.** The warnings "no clear ground" (the ferry, three waystones, the kitchen, the minstrel) in its log: 0.

The FIND and GEAR rows:
```
  [PASS] GEAR :: the saddle node is built with the valley
  [PASS] GEAR :: interact at the rail opens Harrow's Stable
  [PASS] GEAR :: the horse is bought
  [PASS] GEAR :: owning a horse, the stable's card offers tack and gear -- ["saddle", "talk", "gear", "leave"]
  [PASS] FIND :: the card says what the war saddle costs and what it is for -- A war saddle (60 copper) lets you fight from her back. Bridles and barding too
  [PASS] FIND :: Maud tells of it when asked -- Not in a riding saddle. Swing at a man from that and you'll be the one on the ground. The war saddle has a high cantle to brace on. Sixty copper, at the rail.
  [PASS] FIND :: the refusal in a riding saddle names it -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] GEAR :: the gear card opens
  [PASS] GEAR :: it offers the war saddle, the curb bridle and barding -- ["fit:riding_saddle", "buy:war_saddle", "fit:snaffle_bridle", "buy:curb_bridle", "fit:no_barding", "buy:quilted_caparison", "buy:mail_barding", "leave"]
  [PASS] GEAR :: the war saddle is bought and fitted -- 350 -> 290
  [PASS] GEAR :: barding slows her and costs her stamina; taken off, she is herself -- mail 0.90/1.25
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_valley_saddle | - | PASS | 262 | 3.6 | 0 | 366 | b8ae65db |
