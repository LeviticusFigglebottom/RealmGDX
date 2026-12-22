# Result 1222_110443_look, core + overhaul part (GT2)
Superseded and stopped at 75/194: claude/prod-look asks core + overhaul again on d488a9fb (REQ_1222_122929_look, also INBOX order); GT2 runs that one, see RES_1222_122929_look_core.md.
Partial result on 5f16e72f (75 suites, 3 parallel jobs): 74 PASS, 1 FAIL:
- test_landmarks_dry: FAIL 64 s (also at 3dbbd2ac; PASS 60 s on trial-stage3 d6028e77): `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60`
