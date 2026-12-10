// Basic integer types shared by the whole Chronicle library (SIM_CONTRACT §3.1, §5).
// No float/double anywhere in src/ (SIM_CONTRACT §3.3). tests/lint.sh greps for them.
#pragma once
#include <cstdint>
#include <cstddef>

namespace chr {
using i8 = int8_t;   using u8 = uint8_t;
using i16 = int16_t; using u16 = uint16_t;
using i32 = int32_t; using u32 = uint32_t;
using i64 = int64_t; using u64 = uint64_t;
__extension__ using i128 = __int128;          // GCC and MinGW-w64 both provide it

using EntityId = u64;
using EventId = u64;
using Tick = i64;
using TagId = u16;
using CultureId = u16;
} // namespace chr
