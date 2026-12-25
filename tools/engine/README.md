# The engine the released game runs on

`template.json` says which Windows release template a release is built with: `official`, or `patched`. `tools/release_pkg/build_windows_release.ps1`
follows it and refuses to build when the patched one is asked for and the file is missing or is another one.

**Why a patched one.** In Godot a661dfdbc (our 4.8 beta 5) two threads that run the same script operator for the first time can crash the game or
get a wrong value. `UPSTREAM.md` has the cause and a project that shows it in seconds. Typed code avoids most of it (`tools/op_lint`), but in a
release build whole-number `/` and `%` stay open however they are typed, and no test on the editor build can see that. A `match` on a named constant is
open in every build. Seen in the game, not only in the project: eight loads of the home valley in the editor build died twice in
`VoxelOverworld._cover_task` (a jump to address 0, plain f9418cd2, 2026-12-22).

**Files**
- `gdscript_operator_race.patch`: the whole change, one file, two places.
- `build_template.sh`: source at that commit, the patch, the options of the official build. The result is not committed; its SHA-256 goes into
  `template.json`.
- `build_as_official.sh`: the same build in the official build's own system, Fedora 44 with MinGW GCC 16.1.1, unpacked into a folder of its own
  inside a Linux; nothing is installed in that Linux itself. `PREPARE=1` does everything but the long compile.
- `starts.sh`: starts a packed game many times without a window and counts how each start ended.
- `test_template_guard.py`: the release script with a pretend engine: right file, wrong file, no file.

**To switch a release to it** (one commit): `release_template` to `patched` and the hash in `template.json`; in CREDITS.md, in the Godot row,
"(stock binary)" becomes "(built by us from a661dfdbc with one small patch of ours, tools/engine)", the licence text stays as it is; and in the
release notes: "The game runs on Godot 4.8 beta 5 with one small fix of ours for a crash while loading." The test above fails when the
credits and the plan disagree.

**The compiler's files and what vouches for them.** The Fedora 44 image is checked against the checksum Fedora publishes for it. The compiler is
another matter. The official template names GCC 16.1.1 (`16.1.1-1.fc44`), which Fedora's repositories no longer carry, so its six files come from
Fedora's build archive, https://kojipkgs.fedoraproject.org/packages/mingw-gcc/16.1.1/1.fc44/x86_64/ . We found no published checksum for them. The
SHA-256 below are of what that address served over HTTPS on 2026-12-22: they show that a later download is the same file, not that Fedora vouches for it.

| File | Bytes | SHA-256 |
|---|---|---|
| `mingw64-cpp-16.1.1-1.fc44.x86_64.rpm` | 14507254 | `df2cc8bbd682abc4319629715eb5fc96b45a4bee2d40ba24691837f4bb65e63e` |
| `mingw64-gcc-16.1.1-1.fc44.x86_64.rpm` | 34622878 | `401aea2a4168105d979e408c978ab3334b17a7584a3e332755f6f1e43a215a61` |
| `mingw64-gcc-c++-16.1.1-1.fc44.x86_64.rpm` | 26267960 | `4097527e9fea4c4da90ec426324c6ea9c2bc2e0ba06195db9d1cc2b1dfc463e8` |
| `mingw64-libgcc-16.1.1-1.fc44.x86_64.rpm` | 348764 | `f621c72d648d58f64c193a2d6d7709303957a84f4be34387fca736c16d99f25b` |
| `mingw64-libgomp-16.1.1-1.fc44.x86_64.rpm` | 880033 | `921c46939a1831d7a5655581a7cbaca227692b2c72b13671d518ff782bb1b914` |
| `mingw64-libstdc++-16.1.1-1.fc44.x86_64.rpm` | 6928096 | `b073d5d1b966e016a13fc989e6a3066d2c177b18866425226d2992d193c1aa93` |

## Building it again: `bash tools/engine/build_as_official.sh <work folder> <out folder> 8`

As root on a Linux with unshare and chroot; 15 minutes for the first build, one minute when only the link is left, about 12 GB of disk. **Have 8 GB of
memory free before it starts.** What cost us a round each, in the order we met it:
1. **ANGLE.** Godot's `misc/scripts/install_angle.py` fetches the plain "gcc" package, which does not link with this compiler (`__imp_mbsrtowcs`). The
   official build takes the "gcc-13" one, and release **7578**, although its script names 8118.1: the official file holds 7578's mark, `aaebda1c5a40`.
2. **The thread library.** Fedora 44's first `mingw64-winpthreads` (13.0.0-3), not the update.
3. **The version text.** The source says "beta"; the official script sets `GODOT_VERSION_STATUS=beta5` from outside. The game's caches of terrain,
   fields and houses have the text in their key: without it every player's caches are made anew.
4. **scons does not see a changed library** and says "up to date": the script removes the old file so that it always links.
5. The build date in the start line stays different from the official one. Nothing of ours reads it.

**Is it the same engine otherwise?** Compare before any long test: `--version`, the compilers named inside both files (`GCC: (...)`), the DLLs they
import, the sizes of their sections. Ours has the same compilers, the same DLLs and all sections but two (`.buildid` and the one for debug links).

**Then prove it,** in this order: `tools/perf/operator_race` in five modes; `tools/release_pkg/test_exported_exe_smoke.ps1 -FlowProbe` on a packed game whose
engine file is exchanged (its line in MANIFEST.sha256 too); the grand audit in both engines with `tools/perf/in_release.py`; frame times with
`game/tools/perf/frame_compare.gd` the same way, in a window, engines in turn, cold and warm; `starts.sh`.


## The switch, 2026-12-22

`template.json` says `patched` since this commit. Proved with exactly that file on a pack of f9418cd2: the race project in five modes; smoke 8 of 8, flow 9 of 9;
the grand audit 43 of 44 in both engines with the same lines (G44 writes into the project folder, which a pack cannot do); its digest differs in one part, the
theme hash, which holds the path of the folder the theme was read from and is equal when both engines run in one folder;
the five min-spec jobs in 11 runs each, in turn, with no difference to see; frame times in a window in four rounds each, median
11.4 ms against 11.2 for the official engine, slowest hundredth 21 against 19, within the scatter of single runs of one engine. Not proved: cold starts of a packed
game, and anything on another PC than ours.
To take it back: `official` and an empty hash here, "(stock binary)" in CREDITS.md.
**For the release notes:** "The game runs on Godot 4.8 beta 5 with one small fix of ours for a crash while loading."
