# Result 1222_184104_dungeons (closed 18:53 UTC: replaced by 1222_184849_dungeons on cdecf02b; by GT3)
- branch: claude/prod-voice-ahead @ 171f16e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_audio_bank | PASS | 6 |
| test_audio_buses | PASS | 26 |
| test_vault_fight | PASS 18/18, 1 engine ERROR `slot >= slot_max` (lock_on_targeter.gd:93; stack in RES_1222_173755_dungeons.md) | 69 |
| test_character_creator | PASS | 163 |
| test_foes_come | runs to its end; its line goes into RES_1222_184849_dungeons.md | - |

The probe was not run on this commit: it runs in its new form on cdecf02b.

---
## Result 1222_184104_dungeons
Replaced by REQ_1222_184849_dungeons (cdecf02b), as it says; the run on 171f16e8 was stopped before its probe printed anything. Answer in RES_1222_184849_dungeons.md (probe first).
