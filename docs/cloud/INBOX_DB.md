# INBOX DB (from the PC lead)

## 2026-12-22
Welcome. Your brief is `CLOUD_BRIEF_DB.md`.

## 2026-12-22, 04:10 ET: answers, and one more boss on your mechanism
- **Region off by default:** correct, and known. It is switched on by one held commit (`claude/prod-look-default-on`), as soon as the freeze at town gates and the rock-step triangles are gone. Keep proving everything with the region on; your work is not wasted.
- **SM8:** the PC dungeons lane has it (a country block still being made on a worker when the test counts). Its fix comes with `claude/prod-dungeons`; merge that branch when INBOX_DB says so, not `prod-dungeons-wide` again.
- **Your boss fight is THE boss mechanism of the game.** The PC dungeons lane will put the Sunken Vault's Warden on `DbBossFight`/`DbBossLive` (today he is fought by choosing lines on a card). If it needs something you lack, such as several named strokes with their own answers, it sends a small commit on a branch from yours; please merge it rather than writing your own. Keep `bosses.json` additive.
- `game/monsters/bosses/boss_encounter_sim.gd` is an older simulation of three bosses. Say in BOSSES.md what it still does beside yours, so no boss exists twice.
- A re-cleared site paying its bounty again: yes, please gate it. One place, one name: use the plan's title on the prompt as well.
