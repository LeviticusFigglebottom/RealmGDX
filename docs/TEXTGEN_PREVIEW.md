# textgen-preview

A Linux/stdlib tool that previews how varied the generated **names** and **dialogue** are, straight from the shipped data, without running the game. It serves pillar P4 ("nobody is the same") and the "≥ 8 variants for frequently heard text" rule in `docs/DIALOGUE.md`.

It only reads `data/`. It never writes into the repo; reports go wherever `--out` points.

## Run it

```
python3 -m pip install -r tools/textgen_preview/requirements.txt   # pytest only
python3 -m pytest -q tools/textgen_preview/tests
python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/textgen_report.md
```

This writes `/tmp/textgen_report.md` and `/tmp/textgen_report.json` (the JSON has every finding; the Markdown lists the top ones). The full run on the current data takes about 4 seconds.

Useful flags:

| Flag | Meaning |
|---|---|
| `--seed N` | Seed for every stream. Same data + same seed = byte-identical report. |
| `--names N` | Names drawn per culture and rule (default 1000). |
| `--lines N` | Lines drawn per topic and trait profile (default 200). |
| `--only names` / `--only dialogue` | Run one half. |
| `--topics a,b` | Dialogue topic files to expand (default `greeting,haggle,rumour,request,refusal,threat,barks`). |
| `--profiles file.json` | Your own trait profiles: `[{"id", "traits": [8 ints -100..100], "mood", "opinion", "doc", "role"}]`, axes in SIM_CONTRACT order (Bold, Kind, Honest, Greedy, Pious, Ambitious, Loyal, Hot). `role` is optional (`"role.guard"`); it fixes `speaker.role` for `when` tests and the role multipliers, and without it the sampler draws a role per line. |
| `--theme NAME` | Theme folder under `data/themes` (default `fantasy`). |
| `--context file.json` | Extra stub values for sim-supplied name context variables, `{"key": [["value", weight], ...]}`, merged over the built-in table (`CONTEXT_STUBS` in `tgp/analysis.py`, e.g. `ordinal_f`, `nisba`). |
| `--no-context` | Leave sim-supplied context variables as `{key}` gaps, which is the old behaviour; uniqueness figures for cultures that use them will read low. |
| `--no-transforms` | Skip voice transforms (hedges, oaths, ellipses, stutter, address). |
| `--state-transforms` | Also sample `slur` and `quirk_interject`. Their state is set on about 25% of lines, so the uniqueness figures read high; use it to look at those lines, not to judge variety. |
| `--strict` | Exit 1 when there are error-level findings (unknown symbols, missing rules). Without it the exit code is 0 unless the tool itself fails. |

## What it does

### Names (`data/cultures/*.json` + `data/themes/<theme>/cultures/*.json`)

For each culture with a `theme_text` grammar, it draws `--names` each of `given_m`, `given_f`, `family`, `settlement` and a composed `full_name`, following `docs/CULTURES.md` §5.1: `<symbol>` expansion, `{key}` context with the `default` fallback, finishing (`_`, whitespace, triple letters, capitalisation, `~`), and reject-and-redraw on `forbid` or `min_len`/`max_len` for up to 8 attempts, keeping the last draw. Settlement contexts cycle through every `found` reason and biome family the grammar names.

Static checks: unknown `<refs>`, bad `forbid` regexes, missing core rules, and **dead terminals** (a literal that always matches `forbid`, so every name using it is thrown away).

### Dialogue (`data/dialogue/*.json` + `data/themes/<theme>/dialogue/**`)

It loads every theme file into one shared symbol namespace (as the runtime does) and implements realm-grammar/1 from `docs/DIALOGUE.md` §3: `#sym#`, modifiers (`cap capall a s pos lower ed`), `[key:#sym#]` binding, `(?optional?)` text, `{path|form}` variables, weighted fragments with `tags`, `when` and `once`. Weights follow `voice.json` the way the game picks fragments (see Parity with the game): trait-pole tag multipliers, mood and opinion bands, role and place multipliers, knobs (including `chatty`), the variety exponent and then the `min_weight` floor, plus the time-of-day opener check. Transforms from `voice.json` are applied in list order, with the game's text rules (see Parity with the game). `slur` and `quirk_interject` hang on rare speaker state (`speaker.drunk`, `speaker.quirks`) that the sampler would switch on for about a quarter of all lines, so the sampling run leaves them out unless you pass `--state-transforms`.

Each topic file's core-named symbols (from `topics.json` / `barks.json`) are the roots, plus `greet.open` for `greeting` (the conversation-flow dispatcher called on open, which reaches `greet.first_meeting`, `greet.again`, `greet.long_absence`, and `greet.generic` with its time-of-day openers). It expands `--lines` lines per root set for six built-in trait profiles: `neutral`, `timid_kind_baker`, `cruel_hot_smith`, `greedy_liar_fence`, `pious_calm_priest`, `bold_profane_sellsword`.

`when` predicates need world state the tool does not have. A small **scenario sampler** fills each line's paths: trait/mood/opinion come from the profile, knobs from `voice.json`, and every other path is sampled from the values the data itself compares it against (a categorical value when the data names 4+ values, otherwise the rare state with chance 0.25; numeric thresholds become bands). So rarely-true branches show up, but not as often as the common ones. The `when` of each `place_multipliers` entry and the `role_multipliers` roles are learned too, and the same per-line draw feeds both the `when` tests and the multipliers, so a line sampled "in a tavern" gets the tavern multipliers. A categorical path also has a catch-all "other" value; for the time-of-day check, "other" counts as no known time, so the line is kept, as the game does when `place.time` is unset.

Static checks: duplicate symbols across files, unknown `#refs#` (also with a modifier peeled off), core-named symbols with no grammar, empty symbols, and symbols whose every fragment is gated by `when` (possible empty pick).

### Fragment floor

`voice.json`'s `fragment_floor.min_forms` (8) is checked against counted surface forms, not fragment counts: references are expanded, `when` is ignored, a variable counts as one form, an optional doubles. Targets are the `bark.idle.*`, `rumour.situation`, `request.kind.*`, `request.offer`, `request.deadline_named`, `request.giver_pleads` families, every bark with a `repeat_s` in `barks.json`, plus the raised floors `bark.guard.patrol` 16 and `bark.hawker` 12. A second table lists helpers reachable from those targets that have fewer than 8 forms (a stricter reading).

## Parity with the game

The text shaping is a port of the game's realiser, `game/dialogue/text_grammar.gd`, which is the reference. These parts behave like the GDScript, function by function:

- `realise()` order: expand, `_tidy`, transforms, `_tidy`, `_sentence_case`, `_tidy` again;
- transform ops: `prefix` and `interject` (both through `_join_prefix`, so an interjection goes in front, not after the first comma; sentence-ending `.`/`!`/`?` never lower the following clause), `suffix` (`_append_clause`: `_end_punct(line) + " " + _sentence_case(sfx)`, keeping lowercase continuation when `.` or `...` meets a leading `...`), `stutter_first_word` ("H-Hello"), `end_ellipsis` (`rstrip(".!?") + "..."`), `end_exclaim` (a single final "." only, skipped on trailing "..."), `slur` (`"ss"` -> `"sh"` before `"s "` -> `"sh "`, avoiding `"Pashh"`), `address` (skipped when the address is already in the line; otherwise in front or before the end punctuation, preserving known names) and `quirk_interject` (`_append_clause(line, tic)`, sentence-casing normal tics like `"hm"` / `"*hums*"` while keeping lowercase continuation when `.` or `...` meets a leading `...`); a missing `chance` means 1.0, and `scale_knob` multiplies by `dialogue.quirk_tics`;
- join helpers `_join_prefix`, `_end_punct`, `_lower_first` (preserves `{...}` placeholders, pronoun `"I"` at word boundary, and known proper names from `ctx`), `_sentence_case` (pinned: skips leading spaces, `*`, `"`, `(` and `.` so standalone `"...tell"` becomes `"...Tell"`, and sentence-cases after non-ellipsis `.`/`!`/`?` followed by space while keeping mid-line ellipses like `"That's... kind."` lowercase) and `_tidy` (spacing, `,,`, `,.`, `:,`, `... ...`, `......` before `. ...` -> `... `, `!.` and `?.`);
- modifiers: `cap` is `_sentence_case`, `capall` is Godot's `capitalize()`, `a` and `s` read the theme's `lexicon.json` (`articles`, `plural_irregular`, `plural_rules`).

`tests/test_game_parity.py` holds the input → output table for each of these, worked out by reading the GDScript. When `text_grammar.gd` changes, change `tgp/grammar.py` and the table together.

With Godot 4.x and the game project at hand, the same table can be run through the real GDScript:

```
python3 tools/textgen_preview/godot/export_parity.py /tmp/parity.json
godot --headless --path game --script "$PWD/tools/textgen_preview/godot/parity_check.gd" -- /tmp/parity.json
```

It prints each row where the game and the table disagree and exits 1 if there are any.

Fragment selection follows the game's `expand()`, `fragment_weight()`, `tag_mult()`, `_time_ok()` and `eval_pred()`:

- weight = `w` × every tag's multiplier (stopping at 0), then `^(1 / (0.5 + dialogue.variety))`, then floored at `selection.min_weight`. The floor comes after the exponent, so a fragment at the floor is picked about as rarely as `min_weight` says (before this port the preview flattened the floor too, 0.02 → 0.074). As in the game, an untagged fragment with `w` 0 still gets the floor;
- tag multipliers: trait poles, the first matching mood band, the first matching opinion band in the game's order (hostile, adoring, wary, friendly, so opinion −80 is hostile, not wary), `role_multipliers[speaker.role]`, every `place_multipliers` entry whose `when` holds (all of them, not only the first), `content.whimsy`, `content.gore`, and for the `chatty` tag `knob_multipliers["dialogue.verbosity"][verbosity]["chatty"]` (terse 0.4, normal 1, chatty 1.6);
- time-of-day openers: a fragment with no `when` whose text opens with "Morning", "Good morning", "Afternoon", "Good afternoon", "Evening" or "Good evening" followed by `.`, `!`, `,` or a space is dropped unless `place.time` fits (dawn/morning, noon/afternoon, dusk/evening/night); "Evening star" is not a greeting; with no known time the line is kept;
- candidates are the fragments whose `when` holds and whose weight is above 0. With none, the symbol's first fragment without `when` is used as it is (the game's fallback; it skips the time check). The preview used to retry ignoring tags first, which `voice.json`'s `empty_symbol_fallback` note describes but the game does not do;
- `when`: `""` and `true` hold, `false` does not; the expression is stripped, then split on ` or ` (any part) before ` and ` (every part), so `and` binds tighter. Parts are kept even when empty, and an empty part holds (`"a or  or b"` is true). `"!true"` holds, because the game reads it as "not the path named true". Comparisons, flags, `!flag` and `has:set:value` are evaluated by the sampler as before.

`tests/test_game_parity.py` holds these as predicate, time-of-day and weight rows next to the text-shaping rows, and `parity_check.gd` runs them through `eval_pred`, `_time_ok` and `fragment_weight` too. `tests/test_selection.py` runs each rule through the expander with a control case.

Still not ported: the memory penalties (`recent_penalty`, `town_said_set`) and the game's up-to-6 retries when a fragment needs a missing value; the preview has no memory and leaves variables unfilled.

## Reading the report

| Column | Meaning |
|---|---|
| Unique | Share of distinct strings among the draws. |
| Collisions/1000 | Draws that repeat an earlier draw, per 1,000. |
| Pool | Effective number of equally likely names, 1 / Σp². "Pool 40" means two random people share the name about 1 time in 40. |
| Space | Upper bound of raw forms the grammar can make (before forbid/length). |
| Redraws | Extra attempts per name caused by `forbid`/length. |
| Forced | Names that failed all 8 attempts and shipped anyway. |
| Top fragment | The most frequent terminal and its share of draws. |

Dialogue tables give unique-line ratio per topic and profile, the most repeated lines, and lines that failed to expand. A failed reference is shown in the line as `[[name]]`; variables print as `{path}`.

## Limits

- The RNG is SplitMix64, not ChronicleRng, so the drawn names are not the game's names for the same seed. Golden `samples` are only checked for being producible by the grammar.
- Variables (`{speaker.name}` and so on) are not filled; each counts as one form. Transforms see the `{path}` placeholder where the game sees the rendered value: `slur` leaves placeholders alone, `address` inserts `{listener.address}`, and a line that opens with a placeholder is not stuttered.
- Per-NPC quirks are not applied; profiles set the 8 traits, mood, opinion and optionally a role. Without a role, the role (and its multipliers) is a per-line draw, not a fixed NPC.
- Context variables filled by the sim (for example imperial `{ordinal_f}`, wellfolk `{nisba}`) are filled with stub values from `CONTEXT_STUBS`, so name uniqueness is realistic. A new sim-supplied key needs a stub there (or via `--context`); until then it shows up as a gap, so check it against the generator before treating it as a data bug.
