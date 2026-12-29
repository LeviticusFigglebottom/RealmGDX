# Result 1229_224408_perf-days-new1_gt6 (complete, by GT6)
- branch: claude/prod-perf-days-new @ 67a28068; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

taken by GT6: suites test_days_digest, 22:46 UTC. **What is not named here is free.**

Red on purpose (PERF): it only measures. Its SUMS lines are quoted below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_days_digest [--fixed-fps 60] | 67a28068 | **FAIL** rc=1 | 181 | 4.7 | 3 |

**test_days_digest [--fixed-fps 60]** @ 67a28068 (rc=1, 181 s)
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
FAIL (it always ends so: this run only tells the sums of a save, to be laid beside another code's; please quote the SUMS lines)
```

test_days_digest [--fixed-fps 60] @ 67a28068, lines asked for:
```
SUMS day1 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:932b39 BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:3b8722 SITE:8892:304b68 EVNT:2643363:86ad0e INFO:342844:eae04a RELN:220244:bf276c SITU:609619:1bc01f ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:33dcf3 JRNL:104:a4f2fe KEYF:36:bc8cbe VOXD:2500:5f9880 BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:27290:54a093 QDIR_0:81:856bee QDIR_255:280362:87c293 DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2272:2c8696 LAIR_255:4411:341c0a NOTB_0:856:16d407 NOTB_255:96370:55f455 CRIM_0:28:1d2191 CRIM_255:133570:d25490 PROG_0:8023:4c89a2 PROG_255:52408:12be71 TRVL_0:838:202286 TRVL_255:920365:9d5866 ECON_0:1366:0fb49b ECON_255:27229:3f7bb4 RSCH:2530:0a927f
SUMS day2 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:3c300d BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:81e8a5 SITE:8892:c7afea EVNT:2647723:85e233 INFO:342844:6e4f80 RELN:220244:f7ba81 SITU:609619:f46cf7 ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:f3b997 JRNL:104:a4f2fe KEYF:36:bc8cbe VOXD:2500:52eff1 BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:31873:3d0b08 QDIR_0:81:856bee QDIR_255:280755:15dd69 DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2272:2c8696 LAIR_255:4578:f83c57 NOTB_0:862:5d8c46 NOTB_255:96415:92513c CRIM_0:28:1d2191 CRIM_255:138201:bedce6 PROG_0:8023:4c89a2 PROG_255:52408:89953d TRVL_0:838:97c0e8 TRVL_255:920365:ef16a1 ECON_0:1366:0fb49b ECON_255:27229:536b2c RSCH:2530:0a927f
SUMS day3 KNOB:6900:0d15ec PERS:279491:63aec6 HOUS:1146448:e1b4c8 SETL:17044:b02293 BLDG:1134080:109937 PROV:2025:643fb3 FCTN:2216:45458b PRTY:21058:34209f SITE:8892:c7afea EVNT:2647941:213028 INFO:342844:6e4f80 RELN:220244:096063 SITU:609619:6c0e7f ANML:13076:f74c9a PSLT:36:8ad31b RWTH:15:9b56db SCHD:32:bb816b JRNL:154:85eabe KEYF:36:bc8cbe VOXD:2500:53ce2e BUBL_STLH:20:b5a49a LDGR_0:28883:003521 PLYR_0:35113:4bebd2 QDIR_0:81:856bee QDIR_255:280785:1a666b DUNG_0:32:cf4e06 DUNG_255:5083:f1b074 GATH_0:52:005992 GATH_255:36:ff681b LAIR_0:2291:185f38 LAIR_255:4833:74258e NOTB_0:862:5d8c46 NOTB_255:97042:8b86db CRIM_0:28:1d2191 CRIM_255:145609:5ef761 PROG_0:8023:4c89a2 PROG_255:52408:5d2d08 TRVL_0:838:e1aa50 TRVL_255:920488:ad7459 ECON_0:1634:bc43c3 ECON_255:27229:f24247 RSCH:2530:0a927f
FAIL (it always ends so: this run only tells the sums of a save, to be laid beside another code's; please quote the SUMS lines)
```
