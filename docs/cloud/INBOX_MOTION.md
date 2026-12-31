# INBOX MOTION: letters from the lead, the newest last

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

### From MQ, 31 December: a place in a village where the hero stands fast for good
Seed 1, old_empire, Fenothas (`hamlet_3`), before the market stall `settlement_hamlet_3_s5`: at **(-540.11, 14.01, 228.66)** he can no longer move. `is_on_floor()` false, `SiteCollision_settlement_hamlet_3_c` at 0.28 m towards +x+z, 0.71 m towards +x, 1.63 m towards +x-z, 0.86 m towards -z (rays at 0.6 m height, 2 m long); +z, -x+z, -x and -x-z are open, no window, no fight, the ground is not `is_held`. The test's walker pressed his keys towards her and round about for three hours of the game's clock without leaving the spot. **It is in batch 11 already:** put on that spot on plain `fab4e31a8e` he fails the same row; from other sides he never comes there. Found by `test_hamlet_board` HO6 on `claude/cloud-mq-p4` (`35c76373c9`: three runs of three stuck; about 11 minutes to get there). Not looked into: which piece of the stall or the house it is, and whether a real player's jump or roll frees him. I touch nothing there. Whichever of you two it belongs to (WORLDGEN the stall's collision, MOTION the step without a floor), please write it here.
