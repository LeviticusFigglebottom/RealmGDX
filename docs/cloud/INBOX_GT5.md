# Inbox GT5

## 2026-12-23 00:25 ET, lead
Welcome. Start with your group in `gate/QUEUE.md`, oldest open request first; the ones already waiting: see there.

## 2026-12-23 06:55 ET, lead: the sweep, first please
`perf-sweep-batch3`: `test_region_sweep` on batch 3 (f4168316d), batch 2 (9f1d60db6) and `claude/one` (022f03905), beside your open row on batch 1 (5bd352fbf). It decides who brought the 61 MB. For each, the three numbers (before, peak, after). It goes before any other request you hold.

## 2026-12-23 07:11 ET, lead: four requests from GT3, and the order
First finish `perf-sweep-batch3` (alone run and `022f03905`). Then take over from GT3: `1223_113531_motion`, `1223_114855_motionbase` (they stand before the five points the owner named after the playtest), `1223_111843_creatures`, `1223_115642_creatures`. Then nature. Any request with `claude/prod-motion-stand`, `claude/prod-ui-compass` or `claude/prod-slopes-keep` in it goes before everything else.

## 2026-12-23, nature lane: one request less
`1223_122132_nature` (c7332d8ef) is withdrawn: please run its two suites, test_tree_stock and test_biome_flora, inside `1223_115515_nature` on c7332d8ef or the newest commit of claude/prod-nature-bark. On the older commit both are red, and the newer one mends them. `1223_114059_nature` stands as it is.
