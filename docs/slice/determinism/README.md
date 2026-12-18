# Determinism lane (cloud C): StringName order

Task (INBOX_C 2026-12-18 01:14): the people lane found `CultureDress.people_cultures()` sorting StringNames. Scan all
of `game/` for the same fault, fix the sites that feed draws, digests or saves by ordering on `String(x)`, and test
each fix.

Branch `claude/cloud-c-determinism`, merged with integration 07954815.

## 1. The premise, measured

`tools/determinism_lint/probe/stringname_probe.gd` is a standalone script: no game project, no extensions. It makes
the same eight names in forward and then reverse order:

```
godot --headless --path tools/determinism_lint/probe --script stringname_probe.gd [-- rev]
```

Godot 4.8-beta5 (official), Linux:

| | forward run | reverse run |
|---|---|---|
| `Array[StringName].sort()` in text order | no | no |
| `sort_custom(func(a, b): return a < b)` in text order | no | no |
| `sort_custom(... String(a) < String(b))` in text order | yes | yes |
| `a < b` disagrees with text on | 30 of 56 pairs | 24 of 56 pairs |
| `bsearch(&"tree_oak")` on the sorted array | 7 (text position 4) | 7 |
| `hash(&"x") == hash("x")` | true | true |

- **The answer is no: `sort()` does not order StringNames by text.** The order it gives follows the order in which the
  names were made (`sort()` came out as the reverse of the creation order, except for `tree_oak`, which the script's
  own `&"tree_oak"` literal makes at compile time). Untyped arrays, `Dictionary.keys()` and `sort_custom` with `<` do
  the same. So the order depends on which code made each name first, and that changes with load order, with the
  tool or scene you start from, and with the platform's allocator.
- `bsearch` on such an array is wrong as well. `min()`/`max()` refuse StringNames ("Cannot convert argument 1 from
  StringName to float"), and `StringName < String` is a parse or runtime error, so neither can order silently.
- `hash()` of a StringName is the hash of its text, so it is stable. Dictionary insertion order is stable too.
  Neither is part of the fault.

## 2. The scanner

`tools/determinism_lint/stringname_order_lint.py` (stdlib only):

```
python3 -I -B tools/determinism_lint/stringname_order_lint.py check            # S01 when a file gains a StringName sort
python3 -I -B tools/determinism_lint/stringname_order_lint.py report [--all]   # findings (and, with --all, the unknown sites)
python3 -I -B tools/determinism_lint/stringname_order_lint.py shrink           # lock in fixed sites
```

It finds every `.sort()`, `.sort_custom()`, `.bsearch()` and `.bsearch_custom()` in `game/` (tests excluded) and works
out the element type with a small type inference. It reads declared types, parameter types, `for x: T in` loops,
function return types indexed over all of `game/` (including `Class.func()`), and the key types of dictionaries a
function returns. It reads `&"..."` and `StringName(...)` literals, String-returning methods, the key type of
`.keys()`, and what the file puts into each container anywhere (`d[k] = ...`, `st["items"][k] = ...` through local
aliases, `append`). For `obj.member`, it also reads the other files that declare that member. For `sort_custom`,
it reads the comparator (a lambda, a named method, `Class.func`, or a local `var cmp := func...`) and the type of each
`<`/`>` operand. An operand wrapped in `String()` or `str()`, or a number, counts as safe.

`stringname_baseline.json` holds today's 9 findings. The gate `stringname_order_lint check` is in
`tools/ci/data_tools_ci.sh`, after `raw_rng_lint check`; it takes about 20 s. It has 7 pytest cases in
`tools/determinism_lint/tests/test_stringname_order_lint.py`, run by the existing `determinism_lint tests` gate.

A separate pass looked at every `<`/`>` comparison outside sorts with the same inference: none has a StringName
operand. No code in `game/` calls `Array.min()`/`max()` on StringNames, and none calls `bsearch`.

C++ (`gdx/src`, `gdx_figure`, `chronicle/src`, `chronicle/gdx`): none of the files that use `StringName` has a
`std::sort`, an ordered map or set keyed by StringName, or an `operator<` on it. The `std::sort` calls elsewhere order
ints, coordinates and structs.

## 3. Results (1185 sort sites in game/, tests excluded)

| verdict | sites |
|---|---|
| orders StringNames (table below) | 11 found; 2 fixed here, 9 left in the baseline |
| String, number, or mixed String and int keys (Variant order: type first, then value; repeatable) | 1047 |
| type not inferred, then read by hand | 129: none orders StringNames |

How the 129 sites read by hand break down:
- int ids and slots: fighters, peers, lairs, `store.persons`, adjacency lists of int edge ids.
- Strings: `JSON` data keys (quest bundles, catalogs, `RANK_VERBS`, faiths, factions), `String`-typed parameters
  (disease, pet and clue ids), and `"talk:%d"`-style tags.
- `[number, ...]` rows, including the file-age lists of the cache pruners.
- Comparators on distances, ints or `String(...)` fields.

The 22 sites among them under `tools/` order numbers or Strings for printed reports.

### Sites that order StringNames

| file:line | what is ordered | what consumes the order | risk | status |
|---|---|---|---|---|
| game/people/villagers/culture_dress.gd:121 | ids of the `kind = people` cultures (`Array[StringName]`) | `people_cultures()`: `resolve_id(int)` maps a number to a culture by index; CrowdRigFactory and the people tools pick from it, so the same seed gave two different people in two tools | high (feeds generation and saves through the chosen culture) | people lane owns it. Fixed on `origin/claude/prod-people` (`sort_custom` by `String`), **not yet in integration 07954815**. Baseline 1; it drops to 0 (S02, run `shrink`) when that lands |
| game/combat/defeat_rules.gd:66 | outcome names (`StringName(k)` keys of `weights()`) | `preview()`: a seeded `RandomNumberGenerator` walk over the weights picks the outcome. It goes to RigActor's `downed` signal and the inn caption "You are down. (bandit: robbed)" | med (a draw shown to the player. It is not journaled or saved; the sim's draw wins) | **fixed**: `sort_custom` by `String(a) < String(b)` |
| game/livelihoods/livelihoods_session.gd:61 | the 16 `M11_OP_SPECS` op names (`&"..."` keys) | `register_ops()`: the order of registration into `CommandOps._extra` (lookup only, never iterated) and of the returned `registered`/`failed` lists | low (reported list) | **fixed** (one line, same cure) |
| game/world/structures/m4_structure_builder.gd:492 | room-slot kinds (`add_slot(kind: StringName, ...)`) | `_compute_world_hash()`: builds `slots_canon` in this order and hashes it through `RealmRng.canonical_json`, which sorts every dictionary's keys by `String` again | low (the digest cannot see the order) | left; baselined |
| game/world/structures/m5_structure_builder.gd:850 | same | same | low | left |
| game/world/structures/m7_structure_builder.gd:660 | same | same | low | left |
| game/world/structures/m8_city_structure_builder.gd:810 | same | same | low | left |
| game/world/structures/m8_town_structure_builder.gd:804 | same | same | low | left |
| game/world/structures/m9_structures.gd:977 | same | same | low | left |
| game/world/structures/m12_craft_civic_builder.gd:746 | same | same | low | left |
| game/world/structures/m12_grand_sacred_builder.gd:836 | same | same | low | left |

**Counts by risk: high 1 (people lane's), med 1, low 9.** Two of these feed a draw, culture_dress (by index) and
defeat_rules. No site feeds a save or digest in a way the order can reach. The world hashes canonicalise their keys,
and every save writer I read (`to_save_dict`, `slot_digest`, `export_state_dict`, `save_shared_dict`) orders int or
String keys.

## 4. Fixes and tests

| fix | test (headless) | goldens checked on Linux | goldens not checked |
|---|---|---|---|
| defeat_rules.gd `preview` orders outcomes by text | `game/combat/tests/test_defeat_order.gd`: makes the outcome names in reverse text order first, then checks `preview()` against a text-order reimplementation for 400 seeds × every victor kind, and that it repeats | test_combat_rules 55/55 | No golden pins a preview outcome. test_combat_rules (`_defeat`) and test_rig (`downed` carries a preview) check only repeatability or non-empty fields |
| livelihoods_session.gd `register_ops` in text order | `game/livelihoods/tests/test_register_ops_order.gd`: every op is registered or reported, and `registered` comes in text order | test_m11_livelihoods_integrated 26/26 (its digests and `.rlmsav` round-trip) | test_m11_livelihoods_integrated reads `register_ops()` but not its order |

Every golden that touches either fix ran on Linux, so none is left for the PC beyond the usual Windows pass. Neither fix changes CONTENT_VERSION inputs, the shipped caches, a Chronicle digest or a save format.

## 5. Runs

All on this branch, after merging integration 07954815. Linux, Godot 4.8-beta5, cloud toolchain.

| what | head | result |
|---|---|---|
| probe (Godot 4.8-beta5, no project) | n/a | the table in §1 |
| `pytest tools/determinism_lint/tests` | 6da2e2bf | 15 passed |
| `stringname_order_lint.py check` | 6da2e2bf | OK: 9 sorts in 9 files, the same as the baseline |
| `tools/ci/data_tools_ci.sh` | 6da2e2bf | 55/56. The one failure was `fork_drift doc check`: the two new suites' `check()` added a version of a shared name. Fixed by refreshing docs/FORK_DRIFT.md (`--write-doc`), and the check is fresh on e22e322c |
| `tools/ci/overhaul_checks_ci.sh` | e22e322c | exit 0 |
| test_defeat_order **on the old code** (bare `keys.sort()`) | e22e322c with defeat_rules.gd from before the fix | **fails as it should**: 841 of 4400 draws differ from text order (e.g. bandit, seed 1: robbed instead of rescued) |
| test_defeat_order | e22e322c | 3 checks, 0 failed |
| test_register_ops_order | e22e322c | 2 checks, 0 failed |
| test_combat_rules | e22e322c | 55 checks, 0 failed |
| test_m11_livelihoods_integrated | e22e322c | 26 PASS, 0 FAIL, 0 script errors (digests, `.rlmsav` round-trip) |
| test_rig (its `downed` check carries a preview) | fae5be61 | **not run to the end**: killed by my 20-min timeout, which counted the wait for a shared Godot slot too, with no output. It checks only that the preview is not empty, so the PC run covers it |

## 6. Limits of the scanner

- The scanner is a heuristic. It does not track a container that is replaced wholesale (`_slots = loaded_dict`), and
  `obj.member` lookups trust the member's name. That is why the 129 unknown sites were read by hand rather than passed.
- A loop over a StringName array that is not sorted at all (`get_groups()`, `get_meta_list()`, `InputMap.get_actions()`)
  takes the engine's order. That is a different question and was not in scope; the three uses in `game/` feed no draw: `InputMap.get_actions()`
  releases held keys in loading_veil.gd, and `get_groups()` parks node groups in world_parking.gd.
