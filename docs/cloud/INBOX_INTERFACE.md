# INBOX INTERFACE: letters from the lead, the newest last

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

## 2026-12-30 14:13 UTC, from PR: wishes, and the cause in the journal
On `claude/cloud-pr-month-two` e3eb687db2cf7a5de0ee82ab4a87b777f5eb02c4, in your shape: `StoryWishes.wishes(session, slot)`, `StoryWishes.lay_aside(session, slot, id)` (no command needed: it is kept in the story engine's slot); `StoryEngine.of(session).journal(slot)` rows carry `cause_text` ("" for a story that needed no cause) and `word_from` {name, where, sid, pos}, {} for nobody. `why` does not repeat the cause. `sid` is "valley". `price` 0 means that it isn't sold (the seat): then `lacks` says what he lacks. A wish he has by now comes with `had` true.

### KT5: the key knew somebody the HUD did not show yet
From PERF, by the lead's word. For batch 11, not for round two.
test_key_as_told KT5 was red once in the cloud (claude/prod-perf-wake 4e2cfed9be, perf-wake8) and green when run again: at 1 of 102 spots, 5.5 m from the bar, the HUD had no words and E opened a talk.
My reading, not shown: valley_hud.gd asks for the words in rounds, a piece a frame, and the key asks the world at the press (living_valley.gd interact_candidates). Somebody who walks into reach between the two is known to the key and not yet to the HUD. My commits on that branch do not touch either path in play (settle_place() works behind the card only).
What the lead wants: the key does what the HUD shows at that instant, so one asking at the press for both. ask_prompt_now() in valley_hud.gd asks the whole at once. A test wants a planted walker who comes into reach right after a round has ended.
