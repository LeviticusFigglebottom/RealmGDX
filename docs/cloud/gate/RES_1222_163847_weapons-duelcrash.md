# Result 1222_163847_weapons-duelcrash (in parts)
- branch: claude/prod-weapons; OLD = 0fe2778b, NEW = b8e3e3d3; Godot 4.8-beta5 Linux headless under gdb, two duels at a time beside two other test jobs (4 cores), own XDG_DATA_HOME each

## Part 1 (16:59 UTC): no death so far, 1 process of each tree
| tree | n (seed) | exit | RESULT lines | seconds |
|---|---|---|---|---|
| OLD | 1 (7) | 0 | 20 of 20 | 567 |
| NEW | 1 (7) | 0 | 20 of 20 | 599 |

- Runs 2 of both trees were stopped by GT4 after about two minutes and started again, so that every process from here on has the two commands added at 16:58 (core file, `x/600gx $rsp`).
- The names are read at the moment of death by a gdb script (registers, first 4 KB of the stack, followed through the object, the StringName and its text). Tried on a duel killed on purpose (`kill -SEGV`): it printed the whole GDScript call chain with scripts (`wait_group ; res://core/load_trace.gd`, `_insert_bucket_segment ; res://scenes/valley/valley_landscape_builder.gd`, ...). It says whether `rip` was 0.
- A slot is about 10 minutes, so all 20 processes need about 95 minutes; a death is pushed as soon as it happens.
