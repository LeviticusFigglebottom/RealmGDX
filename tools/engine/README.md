# The engine the released game runs on

`template.json` says which Windows release template a release is built with: `official`, or `patched`. `tools/release_pkg/build_windows_release.ps1`
follows it and refuses to build when the patched one is asked for and the file is missing or is another one.

**Why a patched one.** In Godot a661dfdbc (our 4.8 beta 5) two threads that run the same script operator for the first time can crash the game or
get a wrong value. `UPSTREAM.md` has the cause and a project that shows it in seconds. Typed code avoids most of it (`tools/op_lint`), but in a
release build whole-number `/` and `%` stay open however they are typed, and no test on the editor build can see that.

**Files**
- `gdscript_operator_race.patch`: the whole change, one file, two places.
- `build_template.sh`: source at that commit, the patch, the options of the official build. The result is not committed; its SHA-256 goes into
  `template.json`.
- `test_template_guard.py`: the release script with a pretend engine: right file, wrong file, no file.

**To switch a release to it** (one commit): `release_template` to `patched` and the hash in `template.json`; in CREDITS.md, in the Godot row,
"(stock binary)" becomes "(built by us from a661dfdbc with one small patch of ours, tools/engine)", the licence text stays as it is; and in the
release notes: "The game runs on Godot 4.8 beta 5 with one small fix of ours for a crash while loading." The test above fails when the
credits and the plan disagree.
