# Request 0101_111221_interface-survey-p4
- lane: interface-survey-p4
- branch: claude/prod-interface-p4
- commit: a00c5f874130dee2c4ddc835425ca759ab9d3384
- suites: none. One tool, six short headless runs (each starts a New Journey, writes one JSON and quits); up to three side by side are fine.
- for each W of: old_empire shattered_provinces free_cities frontier_colonies daggerfall_classic dark_age

      REALM_REGION=1 godot --headless --path game --script res://scenes/menu/tools/menu_pictures.gd -- world=W survey=1 out=<dir> --saves-root=<dir>/sv_W --prefs-dir=<dir>/pf_W

- clock: 600 s each. The line to look for: "menu_pictures: surveyed W: n settlements".
- please lay the six files survey_W.json beside your RES file on claude/cloud-hub, as docs/cloud/gate/survey_W.json, and in RES the "surveyed" line of each, or the first SCRIPT ERROR lines of one that wrote nothing.
- why: they are the lists from which the pictures of the six world cards are chosen; the owner is waiting for those.
