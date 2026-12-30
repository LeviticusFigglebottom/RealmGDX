# Result 1230_161035_worldgen_gt8 (0 answered, 13 to come, 30 December 16:18 UTC, by GT8)
- branch: claude/prod-worldgen-five@a66afba4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: nothing. Waiting: test_journey_countries, test_journey_countries_REV5, test_people_halls, test_people_walls, test_seats_part0, test_seats_part0_rev5, test_seats_part1, test_seats_part2, test_seats_part3, test_seats_small1, test_settlement_placement_towns, test_town_forms, test_two_countries.

Taken by GT8, 16:17 UTC, everything GT14 does not name: test_seats (its parts and small=1), test_town_forms, test_people_walls, test_people_halls, test_two_countries, test_journey_countries, test_settlement_placement with REALM_COUNTRY=towns.

By their own code test_seats lays the country of number GROUNDED and test_journey_countries that of NEW_JOURNEYS unless told otherwise, so number 5 is not what they judge by default. Beside the runs asked for GT8 adds test_journey_countries with REV=5 and test_seats part 0 with rev=5.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
