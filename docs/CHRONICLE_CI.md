# Chronicle CI

`.github/workflows/chronicle.yml` runs Chronicle's portable Linux gates on GitHub's Ubuntu runners on every
push and pull request that touches `chronicle/**`, `data/config/**`, `tools/ci/**` or the workflow itself (and
by hand from the Actions tab). The goldens were blessed on the lead's PC (WSL), so a green run on a different
CPU, compiler build and OS image is an independent cross-machine determinism check, which multiplayer lockstep
depends on.

The job is read-only (`permissions: contents: read`), uses no secrets, times out after 30 minutes and uploads
`chronicle/tests/out` as the `chronicle-tests-out` artifact, pass or fail.

## What runs

`tools/ci/chronicle_ci.sh` builds the native Linux CLI with `chronicle/Makefile`, then runs sections (0) to
(4b) of `chronicle/tests/run_m1.sh`, taken from that file at run time so the gates stay the lead's own and
follow it when it changes:

| gate | source |
|---|---|
| build, determinism lint, C++17 syntax check | `make`, `tests/lint.sh`, `make cxx17` |
| (0) knob ids + rule evaluator, C++ vs Python twin | `tests/rules.sh` |
| (1) determinism, threads 1 vs 6 (`--par-min 1`), Old Empire seed 1, 100 y | run_m1.sh inline |
| (2) save/load round trip, journal replay, pending journal entry | run_m1.sh inline |
| (3) goldens (6 presets x seed 1 x 50 y) and goldens-long (6 presets x seeds 1-3 x 100 y) | `tests/goldens.sh`, `tests/goldens_long.sh` |
| (4) divergence (>= 10/20) with its +0 control (0/20) | `tests/divergence.sh` + run_m1.sh thresholds |
| (4b) two players, big-world delta round trip | `tests/two_players.sh` + run_m1.sh inline |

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

## The thread-pool build flag

The CLI's thread pool (`chronicle/cli/pool.h`) spin-waits on a bare `pause` and never yields. When a run asks
for more threads than the machine has cores, a descheduled worker stalls every parallel pass: on a 4-core box,
Old Empire 20 y takes 0.3 s at `--threads 4 --par-min 1` and does not finish in 60 s at `--threads 5` or `6`.
Hosted runners have 2 to 4 vCPUs and run_m1.sh asks for 6 threads.

So on machines with fewer than 6 cores the wrapper builds with
`-include sched.h '-D__builtin_ia32_pause()=sched_yield()'`, which makes those spins yield. The builtin is used
only in `cli/pool.h` (src/ never touches it), so the simulation code is the same; with it, 6 threads on 2 cores
run Old Empire 100 y in about 6 s with the golden hash. Force it either way with `CHRONICLE_CI_YIELD=1` or `0`.

This affects only the CLI's pool (the GDExtension uses Godot's `WorkerThreadPool`), but anyone running the CLI
with more threads than cores, such as a lockstep peer on a small machine, would see the same stall.

## Reproduce locally

On Ubuntu 22.04 or 24.04:

```
sudo apt-get install -y build-essential python3
bash tools/ci/chronicle_ci.sh
```

It rebuilds `chronicle/build/linux` from scratch (`make -B`) and writes to `chronicle/tests/out`, both
gitignored. The script it actually ran is kept as `chronicle/tests/out/ci_gates.sh`. A full run takes about
2 minutes on 4 cores; the first GitHub run (2 vCPUs) took about 11 minutes.
