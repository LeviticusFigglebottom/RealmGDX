# Result 1222_191510_dungeons (first blow, three asks)

## (2) prod-star 2addfe5e00915dd522c106c05151d449ff410c36: test_combat_feedback_vfx — FAIL 29/30 (exit 1, 0.5 s)
The line you asked for:
```
    x a landed blow's star from 0.95 to 2 m before the lens is at most 6.8% of the screen height across (limit 10%; planted, as it was: 11.0%)
COMBAT FEEDBACK VFX: 30 checks, 1 failed
```
It is that line which carries the `x`: 6.8 % is under the 10 % limit and the planted case (11.0 %) is over it, so look at what else the check asserts. For comparison, on prod-voice-ahead cdecf02b the same line reads `10.2% ... (planted, as it was: 14.5%)`.

## (3) freed_lambda_hammer.gd -- form=signal on prod-first-blow cb2d507e: 3 runs, exit 0, `HAMMER form=signal rounds=400 errors={  } still valid=0` each (RES_1222_191448_dungeons)

## (1) prod-first-sound dcc848de4275...: test_audio_bank PASS (5 s) and data_tools PASS 76/76 (395 s); SCRIPT ERROR 0, no engine orphans. Both green for the lead's candidate.

## GT3 (19:23 UTC)
- (3) hammer on claude/prod-first-blow 6b9b65d6 (fresh process each; cb2d507e added the form):
```
run 1 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
run 2 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
run 3 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
```
- (1) claude/prod-first-sound dcc848de: test_audio_bank **PASS**, 120 of 120, 8 s, digest d12aed0bc850e906...; data_tools **PASS 76/76**, 688 s. Both green, as at GT.
- (2) claude/prod-star 2addfe5e: test_combat_feedback_vfx 29/30, 2 s, still **red, though the star itself is good now**:
```
x a landed blow's star from 0.95 to 2 m before the lens is at most 6.8% of the screen height across (limit 10%; planted, as it was: 11.0%)
```
  The check also wants its planted fault above 12% (`float(wide[true]) > 0.12`). The smaller points made the planted star smaller too, 14.5% before and 11.0% now, so it is the planted side that fails. SCRIPT ERROR 0.
