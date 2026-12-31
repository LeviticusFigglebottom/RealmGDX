# Request 1231_181045_dungeons-film-p4
- lane: dungeons-film-p4
- branch: claude/prod-dungeons-trial8-p4
- commit: 310fe38c077b4bae709d75725469b014097e383d
- suites: tool: game/world/dungeons/db/tools/king_film.gd

The same command on two commits: 5735526fea4b699ef49ff570ca0002cfb9f817ac (claude/prod-dungeons-trial7-p4) and 310fe38c077b4bae709d75725469b014097e383d (claude/prod-dungeons-trial8-p4): godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/king_film.gd -- --style=dodge . Every line with PASS, FAIL, HURT or SCRIPT ERROR of both, side by side. BE1's first row fails in both (it asks for a journey without the country); I ask about BE2 and BE4.
