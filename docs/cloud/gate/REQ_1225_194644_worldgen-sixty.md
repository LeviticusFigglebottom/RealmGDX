# Request
- lane: worldgen
- branch: claude/cloud-z-batch10
- commit: 2671836802eefec8070f6ad9333e04714d6885ed
- URGENT: batch 10 waits for this word alone. No other work of mine comes before it.
- suites: none; a comparison. Both sides on the SAME box, each in its own tree with its own import and its own kernel:
  1. OLD: a tree of 0e1889845881d2f809f28e66b6a87482f2c538eb. NEW: a tree of the commit above.
  2. S = tools/save_audit/released/country_by_seed.gd of the NEW tree (absolute path, the same file for both).
  3. in OLD: `godot --headless --path game --script S -- /abs/old60.json`; in NEW the same with `/abs/new60.json`. Both may run at once.
  4. `python3 tools/save_audit/released/compare_countries.py old60.json new60.json`
- Please write its whole output into the result, and any SCRIPT ERROR of either run. Right is: 60 countries, nothing differs. If anything differs, say so at once and do not look for the cause.
