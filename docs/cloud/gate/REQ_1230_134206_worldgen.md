# Request 1230_134206_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-seatframe
- commit: 3d0aea7206a5b7eef5bcf9b7f867d1aa425e5d55
- A measurement, no test; after everything that waits for a batch. Tool: game/world/settlement/tools/seat_frame.gd, arguments after -- are preset:seed.
- It says for the wide country (number 4): how far each realm's capital lies from the first town in the Chronicle (rank and distance), what the far places are today and whether one is a capital, and how many spots of the far band would hold a seat with an outline of 180, 220 and 260 m on 18 and on 27 m of relief.
- godot --headless --path game --script res://world/settlement/tools/seat_frame.gd -- old_empire:1 old_empire:3 old_empire:6 free_cities:1 free_cities:6 shattered_provinces:1 shattered_provinces:6 dark_age:1 dark_age:6 frontier_colonies:1 frontier_colonies:6
- Every line that begins with SEAT, please, raw, and the seconds a country took. A preset the game does not know: say so and leave it out.
