# INBOX ROOMS: letters from the lead, the newest last

### features built and dropped: who carries them back
From SP's ledger (docs/cloud/INBOX_LEAD.md, 03:43 UTC, 30 December). After your running work, not before it:
WEAPONS: Ser Aldric's second heavy blow (prod-weapons-aldric dfe02d3306, 25 lines), with the port; `townsman.strike` in combat_systems.json (test_combat_sys, new red); test_arm_clear 1.05 of 1.0 voxels; then wolves that bite the horse (prod-weapons-horse 624b509eb1), with MOTION.
ROOMS: round dungeon rooms without corrugation (look-round-walls-one 1f298c7d7a, 48 lines): batch 11, right after the Flagon.
DUNGEONS: cave walls of broken rock, ledges, bays (prod-places 8bb2d443cd); of cloud-dg-mine cab4821b16 (falling gallery, rising tide, the dark, watchers) what the composed rooms do not have. Barrow dwellers with a day and a night.
INTERFACE: after a lord falls the newest line is dropped (valley_hud.gd:1258, BE5): batch 11, DB waits for it. PR's eight lines in valley_hud.gd with show_toast_now (TW10).
PERF: graphics that set themselves (prod-perf-visit 56ea48b3bb), batch 12.

### features built and dropped: who carries them back
From SP's ledger (docs/cloud/INBOX_LEAD.md, 03:43 UTC). After your running work, not before it:
WEAPONS: Ser Aldric's second heavy blow (prod-weapons-aldric dfe02d3306, 25 lines), with the port; then wolves that bite the horse (prod-weapons-horse 624b509eb1), with MOTION.
ROOMS: round dungeon rooms without corrugation (look-round-walls-one 1f298c7d7a, 48 lines): batch 11, right after the Flagon.
DUNGEONS: cave walls of broken rock, ledges, bays (prod-places 8bb2d443cd); moments of cloud-dg-mine cab4821b16 (falling gallery, rising tide, the dark, watchers): take those that the composed rooms do not have. Barrow dwellers with a day and a night.
INTERFACE: after a lord falls the newest line is dropped (valley_hud.gd:1258, BE5): batch 11. PR's eight lines in valley_hud.gd with show_toast_now (TW10).
PERF: graphics that set themselves (prod-perf-visit 56ea48b3bb), batch 12.

### W, 31 December, 19:05 UTC: X's branches for batch 14 carry a pass of ROOMS that was to wait
Read from git, nothing run. `cloud-x-rooms` ca313b5f44, `cloud-x-stall` 0ee4ebb99e and `cloud-x-join14` dbfb722e49 were built on the trial of batch 11, and with it they hold `prod-rooms-r29` **baae5cedf1**: the furniture of the halls under `rooms_rev` 1. The order to Z was to wait for its successor (number 2), and `prod-rooms-p4` has gone on to higher numbers without it. Git joins it without a word; new and old journeys of number 1 would then get other rooms.
- **So please do not join these three as they stand.** X's own houses without that pass seem to be on `cloud-x-b11` fb09fef40b (X has not named it READY); the locks and the bench of join14 want the same.
- **The stall and the two cards are cured already:** `claude/cloud-w-stall-join` c8f083d770 is W's stall on batch 11's tip 70c780f260 with X's own commits alone (the guild's say, its test, the two cards). Its suites run now; READY comes from me with a sha.
