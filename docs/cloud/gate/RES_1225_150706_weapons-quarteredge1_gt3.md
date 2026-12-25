# Result 1225_150706_weapons-quarteredge1_gt3 (final, 15:25 UTC, by GT3)
- branch: claude/prod-slopes-edges @ da9ace185; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_quarter_edge: Q1 to Q8 pass (320 quarters, 0 faults), then it stands still at the row of the open side, and this one is in the game's code, not the test.** `SCRIPT ERROR: Trying to assign an array of type "Array" to a variable of type "Array[int]"`, QuarterEdge._trace (quarter_edge.gd:219, `var side := _open_side(...)`): _open_side promises Array[int], but its last line (180) gives `[lo + 1, hi - 1] if hi - lo > 1 else ([] as Array[int])`, and the first half is a plain Array. Mend: `([lo + 1, hi - 1] as Array[int])`, or fill a typed variable. `plan` then has no result, so every quarter with `open` set gets no edge at all, in the game too. GT3 stopped the run (the "red" by exit -15).
test_quarter_edge_places does not meet it: green.

**test_settlement_dress, one red:** `FAIL planted: a prop on a door path is named`: the prop laid 0.8 m and its half before the door is not called a fault ("door path"). All real rows pass.

There is no suite test_square_ground in this commit.

**test_settlement_doors: the 4733 SCRIPT ERRORs are GT3's fault, not the branch's.** GT3 moved this tree to another commit at 15:18 UTC while the suite was still running, and data/world/place_ground.json, which it reads late, was gone. All of seed 1 was judged before that and stands; there one row is red: `FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street`. Seed 2 of this run says nothing; GT8 has the suite on the newer d780be361 (1225_152208).

3 pass, 3 not; SCRIPT ERROR lines 4736; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 115 | 3.0 | 2 |
| test_post_rail | PASS | 87 | 3.9 | 2 |
| test_quarter_edge | **red** | 409 | 3.0 | 2 |
| test_quarter_edge_places | PASS | 289 | 3.1 | 1 |
| test_settlement_doors | **red** | 248 | 5.8 | 2 |
| test_settlement_dress | **red** | 115 | 3.0 | 2 |

test_quarter_edge:
```
SCRIPT ERROR: Trying to assign an array of type "Array" to a variable of type "Array[int]".
SCRIPT ERROR: Invalid access to property or key 'along' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
```

test_settlement_doors:
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
SCRIPT ERROR: Trying to return a value of type "Nil" from a function whose return type is "Dictionary".
```

test_settlement_dress:
```
FAIL planted: a prop on a door path is named
SETTLEMENT DRESS: 1 FAILED
```
