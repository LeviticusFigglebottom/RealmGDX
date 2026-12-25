# Result 1225_115515_perf-same2_gt5 (final, 13:20 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 12:44 UTC
- branch: claude/prod-perf-plan-cmp @ bd52a9de; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_place_asks | PASS | 236 | 3.1 | 0 | 0 |
| plan_cmp_countries_9_to_14 | exit 0 | 1986 | 3.1 | 0 | 0 |

### plan_cmp_countries_9_to_14: 37 lines
```
RUN new
CMP 9: frontier_colonies cactus_scrub, 30 and 37 places, 1 and 5 dens; made ready 103851 ms, places found 5114 ms
CMP 10: shattered_provinces , 34 and 44 places, 1 and 3 dens; made ready 123786 ms, places found 74109 ms
CMP 11: daggerfall_classic deepwood, 35 and 38 places, 1 and 3 dens; made ready 127634 ms, places found 82703 ms
CMP 12: old_empire highland_moor, 36 and 38 places, 1 and 3 dens; made ready 120888 ms, places found 7656 ms
CMP 13: dark_age steppe, 29 and 37 places, 1 and 5 dens; made ready 106280 ms, places found 11805 ms
CMP 14: free_cities taiga, 29 and 29 places, 0 and 1 dens; made ready 106635 ms, places found 26904 ms
CMP done
RUN old
CMP 9: frontier_colonies cactus_scrub, 30 and 37 places, 1 and 5 dens; made ready 78506 ms, places found 19462 ms
CMP 10: shattered_provinces , 34 and 44 places, 1 and 3 dens; made ready 86429 ms, places found 119876 ms
CMP 11: daggerfall_classic deepwood, 35 and 38 places, 1 and 3 dens; made ready 116088 ms, places found 119098 ms
CMP 12: old_empire highland_moor, 36 and 38 places, 1 and 3 dens; made ready 61021 ms, places found 8225 ms
CMP 13: dark_age steppe, 29 and 37 places, 1 and 5 dens; made ready 65121 ms, places found 26633 ms
CMP 14: free_cities taiga, 29 and 29 places, 0 and 1 dens; made ready 78173 ms, places found 26698 ms
CMP done
DIFF:
DIFF said exit code 0
MD5 ee1234bed68b00f6ec19df3fc793bc17  old/one_10.txt
MD5 7c6b623881913c4e0ba89b994ee360ae  old/one_11.txt
MD5 81610dbc975a375e4ede31dfe48b2d2b  old/one_12.txt
MD5 02fca779cc9465aaf95f624d1d1e9200  old/one_13.txt
MD5 c7029a95d3cee49f961f27f3c0c72e09  old/one_14.txt
MD5 1ffa2104bba4bad0b84b470e79cd5fa5  old/one_9.txt
MD5 ee1234bed68b00f6ec19df3fc793bc17  new/one_10.txt
MD5 7c6b623881913c4e0ba89b994ee360ae  new/one_11.txt
MD5 81610dbc975a375e4ede31dfe48b2d2b  new/one_12.txt
MD5 02fca779cc9465aaf95f624d1d1e9200  new/one_13.txt
MD5 c7029a95d3cee49f961f27f3c0c72e09  new/one_14.txt
MD5 1ffa2104bba4bad0b84b470e79cd5fa5  new/one_9.txt
WC     96 new/one_10.txt
WC     92 new/one_11.txt
WC     91 new/one_12.txt
WC     84 new/one_13.txt
WC     76 new/one_14.txt
WC     87 new/one_9.txt
WC    526 total
```

## Notes
- **Countries 9 to 14: every one is the same byte for byte between the old search and the new; diff said nothing (exit code 0), the six md5 sums are pairs.** Both runs reached 'CMP done' at the first try, no SCRIPT ERROR; all CMP lines, sums and line counts stand whole above. 'Places found', old against new, in ms: 9: 19462 / 5114, 10: 119876 / 74109, 11: 119098 / 82703, 12: 8225 / 7656, 13: 26633 / 11805, 14: 26698 / 26904; together 320 s against 208 s. The box carried other games beside both runs and not the same ones, so the sameness is certain, the times are a hint. test_place_asks green.
