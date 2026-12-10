// Calendar (SIM_CONTRACT §2.1): tick = 1 game minute, 12 x 30-day months, 6-day weeks.
#pragma once
#include "types.h"

namespace chr {
constexpr Tick TICKS_PER_HOUR = 60;
constexpr Tick TICKS_PER_DAY = 1440;
constexpr Tick TICKS_PER_WEEK = 8640;
constexpr Tick TICKS_PER_MONTH = 43200;
constexpr Tick TICKS_PER_YEAR = 518400;
constexpr Tick TICKS_PER_DECADE = 5184000;

constexpr i64 year_of(Tick t) { return t / TICKS_PER_YEAR; }
constexpr i64 month_of(Tick t) { return (t % TICKS_PER_YEAR) / TICKS_PER_MONTH; }
constexpr i64 day_of_month(Tick t) { return (t % TICKS_PER_MONTH) / TICKS_PER_DAY; }
constexpr i64 day_of_year(Tick t) { return (t % TICKS_PER_YEAR) / TICKS_PER_DAY; }
constexpr i64 dow(Tick t) { return (t % TICKS_PER_WEEK) / TICKS_PER_DAY; }
constexpr i64 minute_of_day(Tick t) { return t % TICKS_PER_DAY; }
constexpr i64 hour_of_day(Tick t) { return minute_of_day(t) / 60; }
} // namespace chr
