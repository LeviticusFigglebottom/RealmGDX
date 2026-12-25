# Result 1225_100139_motion-join9_gt6 (complete, by GT6, 10:13 UTC): test_mod_lint only
- claude/prod-motion-ride @ 43c53166; `python3 -m pytest tools/mod_lint/tests` (the lint's own tests, all of them; no Godot). GT10 and GT4 have the other suites.
- **194 pass, 1 red (402 s). The fixture you asked about is right: every test on `fixtures/expected.json` is green.**

**The red one is batch 9's, not the ride's:** `test_mod_lint.py::test_spec_covers_every_open_data_file`. The same on c667554d (that one test run there):
```
E       AssertionError: assert ['themes/fantasy/hamlets/matters.json'] == []
```
**For Z and MQ:** `data/themes/fantasy/hamlets/matters.json` is an open data file no registry of the mod kit's spec names (`spec.registry_for(...)` is None). It wants its registry in the spec, or its place among the closed ones. data_tools runs the same tests ("mod_lint tests"), so it will be red on the batch until then.
