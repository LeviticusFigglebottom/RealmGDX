# Chronicle CI

`.github/workflows/chronicle.yml` runs Chronicle's portable Linux gates on GitHub's Ubuntu runners on pushes to
`main` and on pull requests that touch `chronicle/**`, `data/config/**`, `tools/ci/**`, `tools/config_fuzz/**` or
the workflow itself. Other branches run it by hand: `gh workflow run chronicle --ref <branch>` or the Actions tab.
(Lane branches no longer run it on every push, to keep within the monthly Actions minutes.) The goldens were blessed on the lead's PC (WSL), so a green
run on a different CPU, compiler build and OS image is an independent cross-machine determinism check, which
multiplayer lockstep depends on.

The job is read-only (`permissions: contents: read`), uses no secrets, times out after 30 minutes and uploads
`chronicle/tests/out` plus `/tmp/chronicle_fuzz.json` as the `chronicle-tests-out` artifact, pass or fail.

## What runs

`tools/ci/chronicle_ci.sh` builds the native Linux CLI with `chronicle/Makefile`, runs sections (0) to (4c) of
`chronicle/tests/run_m1.sh` (taken from that file at run time so the gates stay the lead's own and follow it when
it changes), and then runs the `tools/config_fuzz` unit tests and a fast seed-1 config-fuzz pass:

| gate | source |
|---|---|
| build, determinism lint, C++17 syntax check | `make`, `tests/lint.sh`, `make cxx17` |
| (0) knob ids + rule evaluator, C++ vs Python twin | `tests/rules.sh`, `tests/streams_bind.sh` |
| (1) determinism, threads 1 vs 6 (`--par-min 1`), Old Empire seed 1, 100 y | run_m1.sh inline |
| (2) save/load round trip, journal replay, pending journal entry | run_m1.sh inline |
| (3) goldens (6 presets x seed 1 x 50 y) and goldens-long (6 presets x seeds 1-3 x 100 y) | `tests/goldens.sh`, `tests/goldens_long.sh` |
| (4) divergence (>= 10/20) with its +0 control (0/20) | `tests/divergence.sh` + run_m1.sh thresholds |
| (4b) two players, big-world delta round trip | `tests/two_players.sh` + run_m1.sh inline |
| (4c) M3 sites and buildings invariants, history, tokens, pre-M3 save | `tests/sites.sh` |
| (5a) `tools/config_fuzz/tests` pytest suite (including real-CLI small run) | `python3 -B -m pytest -q -p no:cacheprovider tools/config_fuzz/tests` |
| (5b) `tools/config_fuzz/fuzz_configs.py` seed-1 fast pass (`--samples 50 --sim-samples 6 --sim-years 10`, report at `/tmp/chronicle_fuzz.json`) | fails on any valid-lane rule-twin disagreement, `config_lint` failure, crash, or sim invariant/determinism violation; existing negative-lane CLI findings are reported without failing until JOB-026 merges |

If `run_m1.sh` is reorganised so a section marker (`== (0)` ... `== (4b)`, `== (5)`) or its preamble
(`OUT=tests/out`, `fail()`) is gone, the wrapper stops with exit code 2 and says so, rather than silently
running less.

When a golden mismatches, the wrapper prints the first diverging decade with the golden and runner hashes for
each mismatched preset. **A mismatch on the runner is a finding, not something to re-bless**: it means a
platform-dependent bit (float use, hash-map iteration, thread scheduling) reached the sim.

## What is skipped, and why

| skipped | why |
|---|---|
| MinGW cross-build (`make mingw`) and the Windows half (`tests/run_tests.ps1`, the DLL through Godot) | needs MinGW, Windows and Godot |
| (5) fire outcome stats | informational only, no gate |
| (6) perf (`tests/perf_m1.sh`) | timing gates are meaningless on shared runners. Its 400-settlement threads 1 vs 6 hash check is skipped with it |

## The thread pool and oversubscription

`chronicle/cli/pool.h` used to spin-wait on a bare `pause` and never yield. When a run asked for more threads than the machine had cores, a descheduled worker stalled every parallel pass. On a 4-core box, Old Empire 20 y took 0.3 s at `--threads 4 --par-min 1` and did not finish in 60 s at 5 or 6 threads. PR #15 first worked around this in CI with a compile flag.

**This pool is also the game's.** `chronicle/gdx/src/chronicle_gd.cpp` creates the same `ThreadPool`; the "WorkerThreadPool" note in the old header comment was wrong. In the game, Chronicle shares cores with Godot's and MatterSim's threads, so the stall could reach players. So the lead fixed it at the source (2026-12-10): both spin waits pause for 64 iterations, then call `std::this_thread::yield()`. Task order never matters (results are applied sorted), so output cannot change. Measured in WSL on 18 cores:

| | before | after |
|---|---|---|
| 6 threads pinned to 2 cores, 20 y | killed at 120 s | 2.1 s |
| 12 threads pinned to 2 cores, 20 y | killed at 120 s | 4.0 s |
| 1 thread, 100 y (best of 5) | 1.30 s | 1.28 s |
| 6 threads, 100 y (best of 5) | 1.34 s | 1.33 s |
| decade hashes, 1 vs 6 threads, before vs after | — | identical |

CI now builds plainly (`CHRONICLE_CI_YIELD` defaults to 0), so a 2-4 vCPU runner passing the 6-thread gates is the standing regression test. `CHRONICLE_CI_YIELD=1` forces the old flag, for bisecting older commits only.

## Reproduce locally

On Ubuntu 22.04 or 24.04:

```
sudo apt-get install -y build-essential python3 python3-pytest
bash tools/ci/chronicle_ci.sh
```

It rebuilds `chronicle/build/linux` from scratch (`make -B`), writes test logs to `chronicle/tests/out` (both
gitignored), and writes the config-fuzz JSON report to `$CHRONICLE_FUZZ_OUT` (default `/tmp/chronicle_fuzz.json`).
Python bytecode and the pytest cache are disabled so `tools/config_fuzz` leaves no files in the repo. `CHRONICLE_CI_JOBS=4`
caps build and fuzzer concurrency locally. The script it actually ran is kept as `chronicle/tests/out/ci_gates.sh`.
A full run takes about 2 minutes on 4 cores; the first GitHub run (2 vCPUs) took about 11 minutes.
