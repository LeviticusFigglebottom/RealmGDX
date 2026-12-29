# Result 1229_224410_perf-days-old2_gt5 (final, 22:54 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-29 22:47 UTC
- branch: claude/prod-perf-days-old @ 978b7481; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_days_digest | **red** (exit 1) | 205 | 4.2 | 3 | 1 |

### test_days_digest: 7 lines
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMS day1 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:932b39 BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:3b8722 SITE:8892:304b68 EVNT:2643363:86ad0e INFO:342844:eae04a RELN:220244:bf276c SITU:609619:1bc01f ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:33dcf3 JRNL:104:a4f2fe KEYF:36:bc8cbe VOXD:2500:5f9880 BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:27759:c504a2 QDIR_0:81:856bee QDIR_255:280362:87c293 DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2272:2c8696 LAIR_255:4411:341c0a NOTB_0:856:16d407 NOTB_255:96340:9d6af0 CRIM_0:28:1d2191 CRIM_255:135612:3de3d3 PROG_0:8023:4c89a2 PROG_255:52408:12be71 TRVL_0:838:202286 TRVL_255:920366:eb3c46 ECON_0:1366:0fb49b ECON_255:27229:530d61 RSCH:2530:0a927f
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMS day2 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:3c300d BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:81e8a5 SITE:8892:c7afea EVNT:2647723:85e233 INFO:342844:6e4f80 RELN:220244:f7ba81 SITU:609619:f46cf7 ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:f3b997 JRNL:104:a4f2fe KEYF:36:bc8cbe VOXD:2500:52eff1 BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:32401:0485b8 QDIR_0:81:856bee QDIR_255:280755:15dd69 DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2272:2c8696 LAIR_255:4578:f83c57 NOTB_0:862:5d8c46 NOTB_255:96415:8540ac CRIM_0:28:1d2191 CRIM_255:138087:cc13d6 PROG_0:8023:4c89a2 PROG_255:52408:89953d TRVL_0:838:97c0e8 TRVL_255:920365:83c7dd ECON_0:1366:0fb49b ECON_255:27229:639541 RSCH:2530:0a927f
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMS day3 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:b02293 BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:34209f SITE:8892:c7afea EVNT:2647941:213028 INFO:342844:6e4f80 RELN:220244:096063 SITU:609619:6c0e7f ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:bb816b JRNL:154:85eabe KEYF:36:bc8cbe VOXD:2500:53ce2e BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:35315:f76f4c QDIR_0:81:856bee QDIR_255:280785:1a666b DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2291:185f38 LAIR_255:4833:74258e NOTB_0:862:5d8c46 NOTB_255:97042:8b86db CRIM_0:28:1d2191 CRIM_255:145392:388b20 PROG_0:8023:4c89a2 PROG_255:52408:5d2d08 TRVL_0:838:e1aa50 TRVL_255:920486:d78500 ECON_0:1632:67f89f ECON_255:27229:f24247 RSCH:2530:0a927f
FAIL (it always ends so: this run only tells the sums of a save, to be laid beside another code's; please quote the SUMS lines)
```

### test_days_digest: failing lines
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
FAIL (it always ends so: this run only tells the sums of a save, to be laid beside another code's; please quote the SUMS lines)
```

## Notes
- Red on purpose (PERF's word), not counted as a red suite. The three SUMS lines stand whole above. 3 SCRIPT ERRORs:  at: _tour (res://tests/world/test_days_digest.gd:73), key 'centre' missing on a Dictionary.
