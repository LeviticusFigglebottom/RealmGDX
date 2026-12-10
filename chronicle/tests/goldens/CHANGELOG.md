# Golden hash changelog

Every re-bless of `tests/goldens/*.golden` gets a line here (SIM_CONTRACT §16.1: goldens change only
deliberately, with the reason recorded).

| date | contract | reason |
|---|---|---|
| 2026-12-10 | 0.2 | First M1 bless (Track S): World tier with Map grid, 8 goods, settlements on resources, caravans as Parties, fire, promoted IDs, marriages/rumours/commanders, INFO+RELN chunks. Replaces the M0 3-good prototype goldens (old_empire y0 0x30df4f3842677fc7 / y100 0x78fb6f195283517b, never checked in). |
| 2026-12-10 | 0.2 | Re-bless after balance (food rates, 30-day food security, fire response) and plot recruitment by letter between office holders. RNG cursor prefix caching afterwards: bit-identical, no re-bless. Old Empire y50 `0x876f9ce4050dbc15`. |
| 2026-12-10 | 0.2 | Verifier follow-up. Settlement gains `fire_delay` (saved + hashed, so year 0 moves); fire alarm delay, buckets overwhelmed above intensity 100, drought weakens wells, sacks hold the bucket chains off for 4-10 h (great fires now happen: verifier finding 4); colony founding + fealty of free holds (S10, POL_Colony) and free-folk notable replacement (Frontier only changes beyond the fire terms); rule R05 now applied at create (no preset triggers it). Old Empire y0 `0x2a9e8e9d2578d4fb`, y50 `0x9e05dfed6996e512`. Added `long/` (6 presets x seeds 1-3 x 100 y, contract §16.3 goldens-long); Old Empire seed 1 y100 `0xa50fdb7edef23fce`. |
