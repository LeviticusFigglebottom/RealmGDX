# Request 1225_011609_switch-bake
- lane: switch-bake
- branch: claude/pc-country-on
- commit: f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6
- suites: (none of the list; the four runs below, each in a FRESH user folder, one after the other)
- note: HOLDS THE SWITCH. Is the shipped ground the ground a fresh build makes? Please give the printed lines word for word, also when red.
  A. On f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6: `bash tools/ci/shipped_cache_check.sh` (it bakes anew into a scratch folder and compares every byte with game/shipped_cache). All lines it prints.
  B. On f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6: test_biome_flora.gd with `-- digest_only=1`, first as it is, then once more with REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 in the environment. The digest lines of both.
  C. On 85cb80fd43ec3bf476d43b9a8d7a4aba601814ce (branch claude/prod-worldgen-country): `bash tools/ci/shipped_cache_check.sh`. All lines. Expected RED for the field and the terrain (its shipped files are of 23 December).
  D. On 85cb80fd43ec3bf476d43b9a8d7a4aba601814ce: B's two runs.
  E. A hamlet has no shipped field. If time is left on f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6: test_region_lands' or test_n_land's own digest rows as they are and with REALM_NO_SHIPPED_CACHE=1. Send A to D first, do not wait for E.
