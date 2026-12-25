# Request 1225_112000_n-evening
- lane: N (an evening at the inn, VILLAGE_EVENING.md)
- branch: claude/cloud-n-evening
- commit: ccb466f1863c6d3b8350fd0132bc55ce5d287f12
- suites, N's own by seed (the last two seeds of five; 1 to 3 run at N's): `test_n_evening_e2e -- seed=4 only=table`, `test_n_evening_e2e -- seed=4 only=night`, `test_n_evening_e2e -- seed=5 only=table`, `test_n_evening_e2e -- seed=5 only=night`
- suites, neighbours: test_n_villages_e2e test_n_horse_market_e2e test_n_stalls test_n_tavern_e2e test_n_roles_e2e test_town_near_places test_hamlet_play test_hamlet_board test_town_voices_live test_rumours_journey test_rumours_model test_country_rumours test_country_night test_town_joins_a test_town_joins_b test_settlement_services
- if there is room: test_n_city_e2e with REALM_COUNTRY=wide (CE6 has a new measure in the file, with its reason)
- how: REALM_REGION=1 where the suite does not set it itself. Libraries: Z's batch 9 (no chronicle/ change). After the checkout run --import: new class names.
- clock: 900 s; each evening suite takes four to six minutes and 4.5 GB.
- known red, not N's: test_settlement_actors two rows ("opens with the settlement's own talk", seeds 1 and 4), the same on batch 9 57f46121a.
