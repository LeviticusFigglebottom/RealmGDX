# Request 1230_195101_dungeons-bk5n
- lane: dungeons-bk5n
- branch: claude/prod-dungeons-r29-z
- commit: 373f2e84e9d23c039ff70867fc861d5d55aa236f
- suites: tool: how often BK5's dodger loses

test_db_barrow_king BK5, the reader who only dodges: how often does he lose? On f777cb9e0 (the first preview) and on 373f2e84e9d23c039ff70867fc861d5d55aa236f please run his fight alone with ten different seeds of the fight's own draw (the first one the test's own), changed in your scratch copy only, nothing pushed. A table: sha, seed, won or dead, seconds, king's health left, blows dodged and taken. After the two other requests of this lane.
