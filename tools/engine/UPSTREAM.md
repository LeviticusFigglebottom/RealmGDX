# Race in GDScript's operator cache: null jump or wrong result when threads run an operator for the first time together

Not sent. The owner decides whether and by whom.

**Godot version:** 4.8.beta5.official (a661dfdbc). Windows 10, 24 threads. Seen in the editor build and in the release template.

## What happens
`OPCODE_OPERATOR` (modules/gdscript/gdscript_vm.cpp) keeps an inline cache in the function's bytecode: the operand types
(`_code_ptr[ip + 5]`), the return type (`ip + 6`) and the evaluator's address (`ip + 7`). The first run fills it under a mutex, in that
order. Every other thread reads it without the mutex: it takes a non-zero signature as "filled" and calls the address. Between the first
and the last store a second thread

- calls address 0 (crash), or
- initialises the result with return type 0 and stores into it (a wrong value; seen as `Trying to assign value of type 'Nil' to a variable
  of type 'bool'` on `d[1] == 2`).

## Who is open to it
Every operator that `GDScriptByteCodeGenerator::write_binary_operator` / `write_unary_operator` does not emit as `OPCODE_OPERATOR_VALIDATED`:
an operand of unknown type, an operand that is an object (`object == null`), and **`/` and `%` of integers even when both are typed**. In
debug builds the last are never cached (`op_signature = 0xFFFF`), so projects that test in the editor meet this one only after export.

## How to reproduce
The project in tools/perf/operator_race: each round compiles a new script of 3000 operators and calls it from as many threads as there
are cores at the same moment. Five of five runs crash, nearly always in the first 20 rounds. For a release template pack it with `pack.gd`.

| mode | what it runs | debug | release |
|---|---|---|---|
| `untyped` | `a + b`, untyped | crash | crash |
| `object_null` | `object == null` | crash | crash |
| `in_list` | `variant in [1, 2]` | crash | crash |
| `int_divide`, `int_modulo` | `a / b`, `a % b`, both `int` | no crash | crash |
| `typed` | `a + b`, both `int` | no crash | no crash |
| `warm` | untyped, run once by one thread first | no crash | not run |

## A fix
`gdscript_operator_race.patch`: store the return type and the function first and the signature last with release order; load the signature
with acquire order. The fast path keeps one load (on x86-64 the same instruction as before). The second `if (_code_ptr[ip + 5] == 0)` under
the mutex may stay a plain read.

---

# The mixer dies when a bus's send is set while it mixes

Not sent. The owner decides whether and by whom.

**Godot version:** 4.8.beta5.official (a661dfdbc), Windows and Linux, any audio driver with its own thread (seen with the dummy driver of `--headless`).

`AudioServer::set_bus_send()` (servers/audio/audio_server.cpp) lacks the `lock()` / `unlock()` that `set_bus_name()` and `set_bus_count()` have around the
same data; so do `add_bus()` and `move_bus()`, which change `buses` and `bus_map`. Assigning the StringName leaves it empty for a moment. `_mix_step()` asks
`bus_map.has(bus->send)`, then reads `bus_map[bus->send]`: the second look finds no entry, puts a null there and returns it, and `send->index_cache` reads address 0x40.
**To see it:** call `AudioServer.set_bus_send(1, "Master")` in a loop while the game runs. **A fix:** `lock()` and `unlock()` in the three functions. Our game no longer makes these calls (game/audio/audio_buses.gd).
