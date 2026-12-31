# Request 1231_204324_ct-insides-p4
- lane: CT
- branch: claude/cloud-ct-insides-p4
- commit: 496603d2900df325fa7447ab111c227410ec0dce
The peoples' own houses are furnished, and three kinds have stairs (page docs/cloud/ct/INSIDES.md); on cloud-z-p4 187a6288f6 with X's cloud-x-homes-p4. Nothing in chronicle/, no save section; new journeys only (rooms number 4). Live tests need 5 to 6 GB each. Red rows please once on 187a6288f6 too.
FIRST (does anybody or anything stand in the new furniture, does he still sit, sleep and get out):
- game/tests/test_every_script_loads.gd
- game/tests/saves/test_two_rooms.gd
- game/scenes/valley/n/tests/test_sit_in_inns.gd
- game/tests/townlife/test_town_tables_live.gd
- game/tests/townlife/test_town_towns_journey.gd
THEN
- game/scenes/valley/n/tests/test_n_evening_e2e.gd
- game/world/settlement/tests/test_house_entries.gd, test_house_room.gd, test_settlement_doors.gd, test_settlement_people.gd
- game/world/structures/tests/test_culture_forms.gd, game/world/region/tests/test_finished_houses.gd
- game/tests/playtest3/test_flagon_own_hall.gd, game/tests/z/test_z_first_hour.gd
- tools/ci/data_tools_ci.sh
(21:12 UTC: a newer sha than first asked; nobody had begun.) Green here on this code before the last merge of cloud-z-p4: test_house_fill (29 kinds), test_homes_enter, test_life_house_inside, test_own_rooms (these three some commits earlier), op_lint, theme_lint, list guard.
**CT runs himself (21:15 UTC): every_script_loads, test_two_rooms, test_town_tables_live.** The rest is free.
