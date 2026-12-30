# Result 1230_133737_perf-dirparts_gt9 (complete, by GT9)
- branch: claude/prod-perf-dirdiag-1 @ 0c32235a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 13:42 UTC: test_ai_round_three.** What is not named here is free.
A first start had another game beside it and was stopped after 36 seconds, before it measured anything; the run below was alone.
- **Run once, alone (347 s).** All 91 TICKPART lines and the AI_TICK_BENCH line are below, whole. R3-PERF-02 is red, as the note expects: steady p95 11.3 ms of 4, p99 13.7 of 8, on 4 cloud cores: a number of this box, no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ai_round_three | 0c32235a | **FAIL** rc=1 | 347 | 4.4 | 0 |

**test_ai_round_three** @ 0c32235a (rc=1, 347 s)
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 7.332, "p50": 6.901, "p95": 11.317, "p99": 13.671, "max": 37.78 } with_build={ "n": 34, "mean": 23.238, "p50": 21.53, "p95": 30.824, "p99": 55.389, "max": 55.389 } residents={ "n": 21150, "mean": 3.453, "p50": 3.233, "p95": 5.525, "p99": 7.376, "max": 26.883 } traffic={ "n": 21150, "mean": 2.066, "p50": 1.956, "p95": 3.626, "p99": 5.022, "max": 48.223 } wildlife={ "n": 21150, "mean": 1.423, "p50": 1.345, "p95": 1.977, "p9
```

test_ai_round_three @ 0c32235a, lines asked for:
```
AI_TICK_BENCH {"clock":"busy (wall minus run-queue wait)","director":{"max_at":510,"max_ms":55.24,"max_note":"residents{pose 4 pose_us 1.7ms} traffic{build 1 build_us 14.4ms place_us 1.2ms draw_us 32.5ms}","max_parts":{"barks":0.18,"residents":4.97,"residents.places":0.09,"residents.roadside":1.11,"residents.settlements":0.07,"residents.valley":3.66,"traffic":48.22,"voices":0.06,"wildlife":1.81},"over_16ms":60,"over_33ms":2,"over_8ms":5621,"slow":["37.6 ms at tick 1: residents.valley 5.0, residents.settlements 0.1, residents.roadside 0.7, residents.places 0.1, residents 5.7, traffic 1.1, wildlife 30.5, voices 0.1, barks 0.2; residents{path 2 path_us 0.5ms settle_us 1.9ms} traffic{build_us 0.2ms place_us 0.7ms draw_us 0.1ms}","6.4 ms at tick 2: residents.valley 1.6, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.7, traffic 1.5, wildlife 2.0, voices 0.1, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.0ms draw_us 0.1ms}","6.1 ms at tick 3: residents.valley 1.5, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 2.5, traffic 1.5, wildlife 1.8, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.1ms draw_us 0.1ms}","6.8 ms at tick 4: residents.valley 1.4, residents.settlements 0.1, residents.roadside 1.1, residents.places 0.1, residents 2.6, traffic 1.7, wildlife 2.2, voices 0.1, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.2ms draw_us 0.1ms}","6.6 ms at tick 26: residents.valley 1.6, residents.settlements 0.1, residents.roadside 1.2, residents.places 0.1, residents 2.9, traffic 1.8, wildlife 1.5, voices 0.1, barks 0.3; residents{} traffic{build_us 0.3ms place_us 1.2ms draw_us 0.1ms}","7.2 ms at tick 27: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.6, traffic 1.5, wildlife 2.8, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.2ms}","6.9 ms at tick 28: residents.valley 1.4, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 2.5, traffic 1.4, wildlife 1.7, voices 1.2, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","6.6 ms at tick 42: residents.valley 1.2, residents.settlements 0.0, residents.roadside 1.3, residents.places 0.1, residents 2.6, traffic 1.8, wildlife 1.2, voices 0.7, barks 0.1; residents{} traffic{build_us 0.3ms place_us 0.9ms draw_us 0.1ms}","6.0 ms at tick 77: residents.valley 1.1, residents.settlements 0.0, residents.roadside 0.7, residents.places 0.1, residents 1.9, traffic 1.1, wildlife 1.6, voices 1.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 0.7ms draw_us 0.2ms}","8.6 ms at tick 79: residents.valley 1.4, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.6, traffic 1.8, wildlife 3.8, voices 0.2, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.2ms draw_us 0.2ms}","6.7 ms at tick 80: residents.valley 2.3, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 3.5, traffic 1.4, wildlife 1.5, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","7.5 ms at tick 105: residents.valley 1.1, residents.settlements 0.0, residents.roadside 0.5, residents.places 0.1, residents 1.8, traffic 0.8, wildlife 4.0, voices 0.8, barks 0.1; residents{} traffic{build_us 0.1ms place_us 0.6ms draw_us 0.1ms}","7.6 ms at tick 136: residents.valley 3.6, residents.settlements 0.1, residents.roadside 0.6, residents.places 0.1, residents 4.3, traffic 1.1, wildlife 1.9, voices 0.1, barks 0.1; residents{} traffic{build_us 0.1ms place_us 0.7ms draw_us 0.1ms}","7.3 ms at tick 138: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.4, residents.places 0.1, residents 3.2, traffic 2.0, wildlife 1.9, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.5ms draw_us 0.1ms}","6.8 ms at tick 140: residents.valley 1.4, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 2.5, traffic 1.4, wildlife 1.6, voices 1.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","6.7 ms at tick 141: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.7, traffic 1.7, wildlife 2.0, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.2ms draw_us 0.1ms}","6.1 ms at tick 142: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.7, traffic 1.5, wildlife 1.7, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","6.4 ms at tick 143: residents.valley 1.4, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 2.5, traffic 1.5, wildlife 2.2, voices 0.1, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.0ms draw_us 0.1ms}","7.9 ms at tick 144: residents.valley 2.5, residents.settlements 0.1, residents.roadside 1.3, residents.places 0.1, residents 4.0, traffic 1.9, wildlife 1.8, voices 0.1, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.4ms draw_us 0.2ms}","6.2 ms at tick 146: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.8, traffic 1.4, wildlife 1.8, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","8.2 ms at tick 147: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.6, traffic 1.5, wildlife 2.3, voices 1.4, barks 0.4; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","6.4 ms at tick 148: residents.valley 1.9, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 3.0, traffic 1.6, wildlife 1.5, voices 0.1, barks 0.2; residents{} traffic{build_us 0.3ms place_us 1.1ms draw_us 0.1ms}","6.3 ms at tick 149: residents.valley 1.4, residents.settlements 0.1, residents.roadside 0.9, residents.places 0.1, residents 2.5, traffic 1.4, wildlife 2.0, voices 0.1, barks 0.2; residents{} traffic{build_us 0.2ms place_us 1.0ms draw_us 0.1ms}","6.3 ms at tick 150: residents.valley 1.5, residents.settlements 0.1, residents.roadside 1.0, residents.places 0.1, residents 2.6, traffic 1.5, wildlife 1.8, voices 0.1, barks 0.3; residents{} traffic{build_us 0.2ms place_us 1.1ms draw_us 0.1ms}"],"ticks":21150},"dt_ms":16.67,"parts":{"barks":{"max":2.088,"mean":0.165,"n":21150,"p50":0.153,"p95":0.249,"p99":0.319},"residents":{"max":26.883,"mean":3.453,"n":21150,"p50":3.233,"p95":5.525,"p99":7.376},"traffic":{"max":48.223,"mean":2.066,"n":21150,"p50":1.956,"p95":3.626,"p99":5.022},"wildlife":{"max":30.454,"mean":1.423,"n":21150,"p50":1.345,"p95":1.977,"p99":2.488}},"phases":{"dawn_walk_0530_0900":{"barks":{"max":2.088,"mean":0.159,"n":15750,"p50":0.15,"p95":0.23,"p99":0.283},"ends":"08:59","residents":{"max":17.011,"mean":3.31,"n":15750,"p50":3.168,"p95":4.881,"p99":5.938},"rig_builds":10,"steady":{"max":15.69,"mean":7.119,"n":15740,"p50":6.757,"p95":10.506,"p99":11.956},"total":{"max":20.516,"mean":7.126,"n":15750,"p50":6.757,"p95":10.521,"p99":12.013},"traffic":{"max":13.685,"mean":2.024,"n":15750,"p50":1.948,"p95":3.342,"p99":4.204},"wildlife":{"max":7.558,"mean":1.393,"n":15750,"p50":1.331,"p95":1.891,"p99":2.262}},"highroad_1000":{"barks":{"max":0.751,"mean":0.198,"n":1200,"p50":0.198,"p95":0.286,"p99":0.347},"ends":"10:15","residents":{"max":6.739,"mean":3.485,"n":1200,"p50":3.489,"p95":5.095,"p99":5.938},"rig_builds":0,"steady":{"max":15.605,"mean":8.22,"n":1200,"p50":8.518,"p95":11.357,"p99":12.341},"total":{"max":15.605,"mean":8.22,"n":1200,"p50":8.518,"p95":11.357,"p99":12.341},"traffic":{"max":5.221,"mean":2.777,"n":1200,"p50":2.904,"p95":3.967,"p99":4.489},"wildlife":{"max":3.805,"mean":1.436,"n":1200,"p50":1.445,"p95":1.986,"p99":2.551}},"load_square_0700":{"barks":{"max":1.173,"mean":0.161,"n":900,"p50":0.147,"p95":0.247,"p99":0.34},"ends":"07:11","residents":{"max":26.883,"mean":3.155,"n":900,"p50":2.661,"p95":5.357,"p99":14.564},"rig_builds":20,"steady":{"max":37.78,"mean":7.574,"n":880,"p50":6.375,"p95":13.804,"p99":15.11},"total":{"max":55.389,"mean":7.959,"n":900,"p50":6.485,"p95":14.274,"p99":25.662},"traffic":{"max":48.223,"mean":2.846,"n":900,"p50":1.569,"p95":6.444,"p99":14.352},"wildlife":{"max":30.454,"mean":1.544,"n":900,"p50":1.36,"p95":2.243,"p99":3.626}},"market_noon_1200":{"barks":{"max":0.82,"mean":0.184,"n":1200,"p50":0.171,"p95":0.274,"p99":0.33},"ends":"12:15","residents":{"max":23.155,"mean":4.634,"n":1200,"p50":4.201,"p95":7.005,"p99":8.14},"rig_builds":4,"steady":{"max":16.685,"mean":8.986,"n":1196,"p50":8.253,"p95":13.106,"p99":14.498},"total":{"max":28.916,"mean":9.049,"n":1200,"p50":8.26,"p95":13.216,"p99":14.77},"traffic":{"max":6.087,"mean":2.459,"n":1200,"p50":2.252,"p95":3.706,"p99":4.625},"wildlife":{"max":7.202,"mean":1.51,"n":1200,"p50":1.398,"p95":2.102,"p99":2.551}},"midnight_0000":{"barks":{"max":0.26,"mean":0.129,"n":900,"p50":0.124,"p95":0.173,"p99":0.204},"ends":"00:12","residents":{"max":4.039,"mean":2.152,"n":900,"p50":2.045,"p95":3.064,"p99":3.48},"rig_builds":0,"steady":{"max":7.656,"mean":4.577,"n":900,"p50":4.41,"p95":5.803,"p99":6.516},"total":{"max":7.656,"mean":4.577,"n":900,"p50":4.41,"p95":5.803,"p99":6.516},"traffic":{"max":1.625,"mean":0.755,"n":900,"p50":0.723,"p95":1.125,"p99":1.268},"wildlife":{"max":1.784,"mean":1.307,"n":900,"p50":1.289,"p95":1.538,"p99":1.682}},"tavern_1900":{"barks":{"max":1.79,"mean":0.217,"n":1200,"p50":0.201,"p95":0.354,"p99":0.478},"ends":"19:15","residents":{"max":11.194,"mean":5.317,"n":1200,"p50":4.796,"p95":8.516,"p99":9.821},"rig_builds":0,"steady":{"max":19.631,"mean":9.47,"n":1200,"p50":8.556,"p95":14.753,"p99":17.214},"total":{"max":19.631,"mean":9.47,"n":1200,"p50":8.556,"p95":14.753,"p99":17.214},"traffic":{"max":4.701,"mean":1.913,"n":1200,"p50":1.795,"p95":3.091,"p99":3.902},"wildlife":{"max":9.51,"mean":1.715,"n":1200,"p50":1.558,"p95":2.684,"p99":3.446}}},"rigs_built":37,"steady":{"max":37.78,"mean":7.332,"n":21116,"p50":6.901,"p95":11.317,"p99":13.671},"wall_all":{"max":55.416,"mean":7.378,"n":21150,"p50":6.923,"p95":11.408,"p99":13.932},"with_rig_build":{"max":55.389,"mean":23.238,"n":34,"p50":21.53,"p95":30.824,"p99":55.389},"worker_ms_wall":916.0}
TICKPART ticks 21150
TICKPART A.452 2375 us a tick
TICKPART R.678 2228 us a tick
TICKPART A.467 2009 us a tick
TICKPART T.580 1241 us a tick
TICKPART TD.1026 722 us a tick
TICKPART A.486 681 us a tick
TICKPART A.460 674 us a tick
TICKPART T.559 629 us a tick
TICKPART A.470 482 us a tick
TICKPART RP.1272 474 us a tick
TICKPART RP.1304 288 us a tick
TICKPART W.564 232 us a tick
TICKPART RA.856 201 us a tick
TICKPART A.493 154 us a tick
TICKPART W.695 146 us a tick
TICKPART A.490 132 us a tick
TICKPART A.502 121 us a tick
TICKPART RP.1293 105 us a tick
TICKPART RP.1273 91 us a tick
TICKPART TD.1017 89 us a tick
TICKPART RA.857 83 us a tick
TICKPART TP.868 73 us a tick
TICKPART RA.869 72 us a tick
TICKPART A.456 69 us a tick
TICKPART A.469 62 us a tick
TICKPART A.433 57 us a tick
TICKPART A.492 57 us a tick
TICKPART A.463 55 us a tick
TICKPART RP.1262 51 us a tick
TICKPART TP.793 46 us a tick
TICKPART TP.814 40 us a tick
TICKPART TP.782 38 us a tick
TICKPART RP.1303 38 us a tick
TICKPART A.488 36 us a tick
TICKPART A.462 36 us a tick
TICKPART A.457 32 us a tick
TICKPART A.483 32 us a tick
TICKPART R.669 29 us a tick
TICKPART RA.865 29 us a tick
TICKPART A.499 27 us a tick
TICKPART A.507 26 us a tick
TICKPART A.459 24 us a tick
TICKPART T.546 24 us a tick
TICKPART T.667 23 us a tick
TICKPART RP.1299 23 us a tick
TICKPART A.465 23 us a tick
TICKPART RP.1267 21 us a tick
TICKPART RA.830 21 us a tick
TICKPART RA.868 20 us a tick
TICKPART A.466 20 us a tick
TICKPART RA.831 19 us a tick
TICKPART A.417 19 us a tick
TICKPART R.676 18 us a tick
TICKPART A.429 17 us a tick
TICKPART RA.866 17 us a tick
TICKPART TP.778 17 us a tick
TICKPART A.501 17 us a tick
TICKPART RA.841 17 us a tick
TICKPART A.439 16 us a tick
TICKPART T.577 16 us a tick
TICKPART TP.862 15 us a tick
TICKPART RA.874 15 us a tick
TICKPART RA.844 14 us a tick
TICKPART RA.845 14 us a tick
TICKPART R.677 14 us a tick
TICKPART RA.842 14 us a tick
TICKPART TP.783 12 us a tick
TICKPART A.508 12 us a tick
TICKPART RA.843 12 us a tick
TICKPART RA.846 11 us a tick
TICKPART TP.786 11 us a tick
TICKPART RA.862 11 us a tick
TICKPART TP.799 11 us a tick
TICKPART TP.779 10 us a tick
TICKPART R.672 10 us a tick
TICKPART TD.1022 10 us a tick
TICKPART TD.1014 10 us a tick
TICKPART RA.850 10 us a tick
TICKPART A.426 10 us a tick
TICKPART RA.855 10 us a tick
TICKPART TP.797 9 us a tick
TICKPART TP.866 9 us a tick
TICKPART TP.790 9 us a tick
TICKPART RP.1302 8 us a tick
TICKPART RA.873 8 us a tick
TICKPART TP.847 8 us a tick
TICKPART T.549 8 us a tick
TICKPART TP.857 8 us a tick
TICKPART TP.854 8 us a tick
TICKPART TP.845 8 us a tick
```
