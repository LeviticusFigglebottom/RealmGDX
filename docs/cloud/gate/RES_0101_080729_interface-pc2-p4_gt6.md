# Result 0101_080729_interface-pc2-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-interface-p4 @ ec367fd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_life_law_country, test_town_services_gate, test_w_trading_days_live, 08:15 UTC. **What is not named here is free.**

**test_w_trading_days_live on ec367fd6: TD1 red (3 beds in 10 evenings), TD2 to TD4 green.** In Belorgard he gets no bed from the fourth evening on: where he stands at the Sunken Flagon the key says "Look into the guest book", the inn's card does not open in three tries, and from then on he stays there with 311 coppers and "nothing pays". It was green on 6cde8006, which has the guest book already. Batch 11 (fab4e31a) runs here now; Z's tip a4116080 runs for 0101_083553_bedstip-p4. They say whose it is.
**The cause, as it looks: not yours.** See RES_0101_083553_bedstip-p4_gt6: no bed before Marta's greeting since eb1142ca43, and the test does not greet her.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_law_country | ec367fd6 | pass | 560 | 6.7 | 0 |
| test_w_trading_days_live | ec367fd6 | **FAIL** rc=1 | 361 | 6.0 | 0 |

**test_w_trading_days_live** @ ec367fd6 (rc=1, 361 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 3 beds, least 150
```
