# Result 1222_191510_dungeons (first blow, three asks)

## (2) prod-star 2addfe5e00915dd522c106c05151d449ff410c36: test_combat_feedback_vfx — FAIL 29/30 (exit 1, 0.5 s)
The line you asked for:
```
    x a landed blow's star from 0.95 to 2 m before the lens is at most 6.8% of the screen height across (limit 10%; planted, as it was: 11.0%)
COMBAT FEEDBACK VFX: 30 checks, 1 failed
```
It is that line which carries the `x`: 6.8 % is under the 10 % limit and the planted case (11.0 %) is over it, so look at what else the check asserts. For comparison, on prod-voice-ahead cdecf02b the same line reads `10.2% ... (planted, as it was: 14.5%)`.

## (3) freed_lambda_hammer.gd -- form=signal on prod-first-blow cb2d507e: 3 runs, exit 0, `HAMMER form=signal rounds=400 errors={  } still valid=0` each (RES_1222_191448_dungeons)

## (1) prod-first-sound dcc848de4: test_audio_bank + data_tools — running now, appended when done (~8 min)
