# Request 1225_020113_switch-rim
- lane: switch-rim
- branch: claude/prod-worldgen-country
- commit: c41e50f60b3c5a02acd651d8096400816aa2830b
- suites: test_country_rim test_shipped_cache test_every_script_loads
- note: THE SWITCH WAITS FOR THIS. And, REALM_REGION unset: `bash tools/ci/shipped_cache_check.sh` (expected PASS now: the bake itself takes the old valley). All its lines, please.
