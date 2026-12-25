# Request
- lane: worldgen
- branch: claude/cloud-z-batch10
- commit: 2671836802eefec8070f6ad9333e04714d6885ed
- URGENT: batch 10 waits for this word alone. No other work of mine comes before it.
- suites: none; a comparison. Both sides on the SAME box, each in its own tree with its own import and its own kernel:
  1. OLD: a tree of 0e1889845881d2f809f28e66b6a87482f2c538eb. NEW: a tree of the commit above.
  2. S = tools/save_audit/released/country_by_setting.gd of the NEW tree (absolute path, the same file for both). W = an empty folder.
  3. in OLD: `godot --headless --path game --script S -- W old save` (it begins twenty journeys, saves them into W and writes W/old.json); when it is through, in NEW: `... --script S -- W new`. If S does not load in OLD because it calls game/tests/saves/country_shown_lib.gd, that is the NEW tree's own file by its absolute path: leave it there.
  4. `python3 tools/save_audit/released/compare_countries.py W/old.json W/new.json`
- Please write its whole output into the result, and any SCRIPT ERROR of either run. Right is: 20 countries, nothing differs. If anything differs, say so at once and do not look for the cause. The NEW run took 25 to 35 minutes on the PC.
