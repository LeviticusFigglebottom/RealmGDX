# Raw randomness lint

The overhaul's engineering rule (handoff) and the AI spec's 6.3 (PR #31) ask for `RealmRng` streams or
integer hashes, never raw `randf()`/`randi()`. This lint finds the raw uses in `game/` (tests excluded),
holds today's count per file, and fails when a file gains one.

```
python3 -I -B tools/determinism_lint/raw_rng_lint.py check
python3 -I -B tools/determinism_lint/raw_rng_lint.py report --out docs/determinism/RAW_RNG.md
python3 -I -B tools/determinism_lint/raw_rng_lint.py shrink
```

- **global:** `randf()`, `randi()`, `randf_range()`, `randi_range()`, `randfn()`, `randomize()`, `seed()`,
  and `Array.shuffle()` / `pick_random()`, which all use Godot's global generator.
- **unseeded:** `RandomNumberGenerator.new()` whose variable never gets `.seed` or `.state` in the file.
- **seeded:** draws from a generator the same file seeds. Repeatable, so only reported. Generators passed
  in from elsewhere aren't counted.
- `baseline.json` holds the global and unseeded counts per file (95 in 13 files today). R01 fails a file
  that gains one; R02 says one went, and `shrink` locks it in.

Tests: `python3 -B -m pytest -q -p no:cacheprovider tools/determinism_lint/tests` (not in the CI script yet).
