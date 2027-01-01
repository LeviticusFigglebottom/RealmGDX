# Result 0101_080729_interface-pc2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ ec367fd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_life_law_country, test_town_services_gate, test_w_trading_days_live, 08:15 UTC. **What is not named here is free.**

**test_w_trading_days_live on ec367fd6: TD1 red (3 beds in 10 evenings), TD2 to TD4 green.** In Belorgard he gets no bed from the fourth evening on: where he stands at the Sunken Flagon the key says "Look into the guest book", the inn's card does not open in three tries, and from then on he stays there with 311 coppers and "nothing pays". It was green on 6cde8006, which has the guest book already. Batch 11 (fab4e31a) runs here now; Z's tip a4116080 runs for 0101_083553_bedstip-p4. They say whose it is.
**CORRECTION, 09:02 UTC: Marta's greeting is not the cause** (RES_0101_083553_bedstip-p4_gt6); the same red stands on Z's tip a4116080.

**test_town_services_gate on ec367fd6: cut by my own clock at 1500 s beside another game, so rc -9 is no verdict of the suite.** What it had told till then: 31 green, 1 red. Seed 5 is whole (healer, watch, gaol, court, stable, homes, river in all three places) but for one row: Evorias, witness, "2 saw it, 1 said so". The same row falls now and then on older commits (Ulilmund, 1 of 2, on people-p4 4904c836; RES_1231_192004_people-menu2-p4_gt10): **older, not yours.** Of seed 6 the first town, Osarwyn, is green. Seeds 6 and 7 run on your newer 2d0ea7b3 at GT8 and GT9 (0101_094049, 0101_094052); the rest here is dropped.

**On batch 11 test_w_trading_days_live has TD1 green and TD2 red (-16.1 a day).** TD1 is red on Z's tip as well and is the test's: it asks for the bed at the Flagon's door, and the tests begin with the new hall now, where it is asked for at the bar (RES_0101_083553_bedstip-p4_gt6). TD2 is older. Your +16.1 is no cure: he sits still in Belorgard from the fourth day.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_law_country | ec367fd6 | pass | 560 | 6.7 | 0 |
| test_town_services_gate | ec367fd6 | **CUT at 1501 s** | 1501 | 6.7 | 0 |
| test_w_trading_days_live | ec367fd6 | **FAIL** rc=1 | 361 | 6.0 | 0 |
| test_w_trading_days_live (batch11) | fab4e31a | **FAIL** rc=1 | 524 | 5.9 | 0 |

**test_town_services_gate** @ ec367fd6 (rc=-9, 1501 s)
```
FAIL Evorias (imperial, village, seed 5, settlement_hamlet_3): witness  [2 saw it, 1 said so ["settlement_hamlet_3_p1: That was thieving, what you did. I saw it from where I stood."]47]
... last lines:
ValleyWorld arrival: a plant stands at (-89.19, 23.35, -545.38); set down beside it at (-88.44, 23.30, -545.38)
ValleyWorld arrival: a plant stands at (-89.24, 23.35, -545.49); set down beside it at (-88.49, 23.30, -545.49)
ValleyWorld arrival: a plant stands at (-89.28, 23.35, -545.59); set down beside it at (-88.53, 23.30, -545.59)
ValleyWorld arrival: a plant stands at (-89.33, 23.35, -545.70); set down beside it at (-88.58, 23.30, -545.70)
ValleyWorld arrival: a plant stands at (-89.37, 23.35, -545.81); set down beside it at (-88.62, 23.30, -545.81)
ValleyWorld arrival: a plant stands at (-89.42, 23.35, -545.92); set down beside it at (-89.04, 23.30, -545.27)
ValleyWorld arrival: a plant stands at (-89.46, 23.35, -546.02); set down beside it at (-89.83, 23.30, -545.38)
ValleyWorld arrival: a plant stands at (-89.50, 23.35, -546.13); set down beside it at (-89.88, 23.30, -545.48)
ValleyWorld arrival: a plant stands at (-89.55, 23.35, -546.24); set down beside it at (-90.20, 23.30, -545.87)
ValleyWorld arrival: a plant stands at (-89.59, 23.35, -546.35); set down beside it at (-90.24, 23.30, -545.97)
ValleyWorld arrival: a plant stands at (-89.64, 23.35, -546.46); set down beside it at (-88.89, 23.30, -546.46)
ValleyWorld arrival: a plant stands at (-89.68, 23.35, -546.56); set down beside it at (-88.93, 23.30, -546.56)
```

**test_w_trading_days_live** @ ec367fd6 (rc=1, 361 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 3 beds, least 150
```

**test_w_trading_days_live (batch11)** @ fab4e31a (rc=1, 524 s)
```
  [FAIL] [TD2] the round feeds a man and his horse -- -16.1 a day after bed, board and feed
```

test_w_trading_days_live (batch11) @ fab4e31a, lines asked for:
```
(none printed)
```
